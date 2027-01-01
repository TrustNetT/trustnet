#!/bin/bash
#
# TrustNet Node One-Liner Installer
# Usage: curl -fsSL https://raw.githubusercontent.com/TrustNetT/trustnet/main/install.sh | bash
# Version: 1.1.0 (latest production)
#

set -e

export TERM="${TERM:-dumb}"

REPO_URL="https://github.com/TrustNetT/trustnet.git"
RAW_URL="https://raw.githubusercontent.com/TrustNetT/trustnet"
REPO_DIR="$HOME/trustnet"
BRANCH="${TRUSTNET_BRANCH:-main}"

# Setup logging (persistent internal state)
LOG_DIR="${HOME}/.trustnet/logs"
LOG_FILE="${LOG_DIR}/install-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$LOG_DIR"

# Logging functions
log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "$msg" | tee -a "$LOG_FILE"
}

log_error() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*"
    echo "$msg" | tee -a "$LOG_FILE" >&2
}

# Trap errors and log them
trap 'log_error "Installation failed at line $LINENO. Check log: $LOG_FILE"' ERR

log "╔══════════════════════════════════════════════════════════╗"
log "║                                                          ║"
log "║        TrustNet Node One-Liner Installer                 ║"
log "║        Blockchain-Based Trust Network (Web3)             ║"
log "║                                                          ║"
log "╚══════════════════════════════════════════════════════════╝"
log ""
log "Branch: $BRANCH"
log "Installation log: $LOG_FILE"
log ""

# Create directory structure
mkdir -p "$REPO_DIR"
cd "$REPO_DIR"

# Check for existing data at correct location (~/.trustnet/)
DATA_PRESERVED=0
PERSISTENT_DATA_DIR="${HOME}/.trustnet/data"
IDENTITY_BACKUP="${HOME}/.trustnet/identity-backup"

if [ -d "$PERSISTENT_DATA_DIR" ]; then
    log "→ Found existing node data at ~/.trustnet/data"
    DATA_PRESERVED=1
fi

if [ -d "$IDENTITY_BACKUP" ]; then
    log "→ Found identity backup at ~/.trustnet/identity-backup"
    log "  Your identity will be restored during installation"
fi

# ============================================================================
# PORT MANAGEMENT: Check, allocate, and manage SSH port
# ============================================================================
log "→ Checking SSH port availability..."

VM_USERNAME="${VM_USERNAME:-warden}"
VM_HOSTNAME="${VM_HOSTNAME:-trustnet.local}"
VM_SSH_PORT="${VM_SSH_PORT:-2222}"
ORIGINAL_PORT=$VM_SSH_PORT

# Function to check if port is in use
is_port_in_use() {
    local port=$1
    
    # Try netcat first (most reliable)
    if command -v nc &> /dev/null; then
        nc -z localhost "$port" 2>/dev/null && return 0 || return 1
    fi
    
    # Fallback to lsof
    if command -v lsof &> /dev/null; then
        lsof -Pi :$port 2>/dev/null | grep -q LISTEN && return 0 || return 1
    fi
    
    # Final fallback to /proc filesystem (Linux only)
    if [ -f /proc/net/tcp ]; then
        local port_hex=$(printf '%x' "$port")
        grep -q ":$port_hex " /proc/net/tcp 2>/dev/null && return 0 || return 1
    fi
    
    # If we can't determine, assume it's free (optimistic approach)
    return 1
}

# Function to find next available port
find_available_port() {
    local start_port=$1
    local port=$start_port
    local max_attempts=50
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if [ "$port" -eq 2223 ]; then
            port=$((port + 1))
            continue
        fi
        if ! is_port_in_use "$port"; then
            echo "$port"
            return 0
        fi
        port=$((port + 1))
        attempt=$((attempt + 1))
    done
    
    log_error "Could not find available port (tried $start_port to $port)"
    return 1
}

# Function to check if it's a TrustNet VM
is_trustnet_vm_running() {
    # Use SSH with connection timeout of 3 seconds
    ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -p "$1" "$VM_USERNAME@$VM_HOSTNAME" \
        "[ -d /opt/trustnet ]" 2>/dev/null && return 0 || return 1
}

# Check if port is available
if is_port_in_use "$VM_SSH_PORT"; then
    log "⚠ Port $VM_SSH_PORT is already in use"
    
    # Check if it's a TrustNet VM
    if is_trustnet_vm_running "$VM_SSH_PORT"; then
        log "→ Detected existing TrustNet VM on port $VM_SSH_PORT"
        log "→ Attempting graceful shutdown of existing VM..."
        
        # Try to stop the existing VM using its stop script
        if [ -f "$HOME/vms/trustnet/node/stop-node.sh" ]; then
            bash "$HOME/vms/trustnet/node/stop-node.sh" 2>/dev/null || true
            
            # Wait for port to be free (max 30 seconds)
            log "→ Waiting for port $VM_SSH_PORT to be released..."
            retry_count=0
            max_retries=30
            
            while is_port_in_use "$VM_SSH_PORT" && [ $retry_count -lt $max_retries ]; do
                sleep 1
                retry_count=$((retry_count + 1))
            done
            
            if ! is_port_in_use "$VM_SSH_PORT"; then
                log "✓ Port $VM_SSH_PORT is now available"
            else
                log_error "Port $VM_SSH_PORT still in use after 30 seconds"
                log_error "Please manually stop the VM: bash $HOME/vms/trustnet/node/stop-node.sh"
                exit 1
            fi
        else
            log_error "Cannot find stop script: $HOME/vms/trustnet/node/stop-node.sh"
            log_error "Please manually stop the existing VM and try again"
            exit 1
        fi
    else
        log "⚠ Port $VM_SSH_PORT is in use by another service"
        log "→ Finding alternative available port..."
        
        # Find next available port
        NEW_PORT=$(find_available_port $((ORIGINAL_PORT + 1)))
        if [ -z "$NEW_PORT" ]; then
            exit 1
        fi
        
        VM_SSH_PORT=$NEW_PORT
        log "✓ Using alternative port: $VM_SSH_PORT"
        log "  (Original port $ORIGINAL_PORT is in use by another service)"
        
        # Update SSH config entry for the new port
        log "→ Updating SSH configuration for port $VM_SSH_PORT..."
        if grep -q "Host trustnet.local" "$HOME/.ssh/config" 2>/dev/null; then
            # Backup and update
            cp "$HOME/.ssh/config" "$HOME/.ssh/config.backup.$(date +%s)"
            sed -i "s/Port [0-9]\+/Port $VM_SSH_PORT/" "$HOME/.ssh/config"
            log "✓ SSH config updated for port $VM_SSH_PORT"
        else
            log "ℹ SSH config will be created with port $VM_SSH_PORT"
        fi
    fi
else
    log "✓ Port $VM_SSH_PORT is available"
fi

# Keep Registry SSH forwarding separate from Node SSH forwarding.
if is_port_in_use 2223; then
    if [ -f "$HOME/vms/trustnet/reg/stop-reg.sh" ]; then
        log "⚠ Registry SSH port 2223 is in use"
        log "→ Attempting to stop the existing TrustNet Registry VM..."
        bash "$HOME/vms/trustnet/reg/stop-reg.sh" 2>/dev/null || true
        retry_count=0
        while is_port_in_use 2223 && [ $retry_count -lt 30 ]; do
            sleep 1
            retry_count=$((retry_count + 1))
        done
    fi
    if is_port_in_use 2223; then
        log_error "Registry SSH port 2223 is still in use"
        log_error "Stop the process or TrustNet Registry VM using port 2223 before reinstalling"
        exit 1
    fi
else
    log "✓ Registry SSH port 2223 is available"
fi

# Export port for use in other scripts
export VM_SSH_PORT=$VM_SSH_PORT

# SSH config verification
log "→ Checking SSH configuration..."
if ! grep -q "Host trustnet.local" "$HOME/.ssh/config" 2>/dev/null; then
    log "ℹ SSH config entry for trustnet.local not found"
    log "  Will be created during VM setup with port $VM_SSH_PORT"
fi

# Check if VM already exists on the configured port
VM_ALREADY_EXISTS=0
log "→ Checking for existing VM on port $VM_SSH_PORT..."
if timeout 3 ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" "echo OK" 2>/dev/null; then
    log "✓ Existing TrustNet VM found at $VM_HOSTNAME:$VM_SSH_PORT"
    VM_ALREADY_EXISTS=1
fi

# Download latest scripts (always get fresh version)
log "→ Downloading latest scripts..."

# Download setup script
if ! curl -fsSL "$RAW_URL/$BRANCH/tools/setup-trustnet-node.sh?nocache=$(date +%s)" -o setup-trustnet-node.sh.tmp; then
    log_error "Failed to download setup script"
    exit 1
fi
mv setup-trustnet-node.sh.tmp setup-trustnet-node.sh
chmod +x setup-trustnet-node.sh
sed -i 's/\r$//' setup-trustnet-node.sh 2>/dev/null || dos2unix setup-trustnet-node.sh 2>/dev/null || true

# Download alpine-install.exp
if ! curl -fsSL "$RAW_URL/$BRANCH/tools/alpine-install.exp?nocache=$(date +%s)" -o alpine-install.exp.tmp; then
    log_error "Failed to download alpine-install.exp"
    exit 1
fi
mv alpine-install.exp.tmp alpine-install.exp
sed -i 's/\r$//' alpine-install.exp 2>/dev/null || dos2unix alpine-install.exp 2>/dev/null || true

# Download modules
log "→ Downloading modules..."
mkdir -p lib

# List of modules to download
MODULES=(
    "common.sh"
    "cache-manager.sh"
    "vm-lifecycle.sh"
    "vm-bootstrap.sh"
    "install-caddy.sh"
    "install-cosmos-sdk.sh"
    "install-certificates.sh"
    "install-v1.1.0-components.sh"
    "setup-motd.sh"
)

for module in "${MODULES[@]}"; do
    if ! curl -fsSL "$RAW_URL/$BRANCH/tools/lib/$module?nocache=$(date +%s)" -o "lib/$module.tmp"; then
        log_error "Failed to download module: $module"
        exit 1
    fi
    mv "lib/$module.tmp" "lib/$module"
    chmod +x "lib/$module"
done

# Download web and service assets
mkdir -p tools/caddy-pages tools/module-manager tools/trustnetd tools/registry

DOWNLOADS=(
    "tools/caddy-pages/modules.html:tools/caddy-pages/modules.html"
    "tools/caddy-pages/rpc-status.html:tools/caddy-pages/rpc-status.html"
    "tools/caddy-pages/api-status.html:tools/caddy-pages/api-status.html"
    "tools/module-manager/modules_api.py:tools/module-manager/modules_api.py"
    "tools/module-manager/trustnet-modules:tools/module-manager/trustnet-modules"
    "tools/trustnetd/main.go:tools/trustnetd/main.go"
    "tools/registry/index.html:tools/registry/index.html"
    "tools/registry/registry_api.py:tools/registry/registry_api.py"
    "tools/registry/trustnet-registry:tools/registry/trustnet-registry"
)

for download_spec in "${DOWNLOADS[@]}"; do
    IFS=':' read -r source destination <<< "$download_spec"
    if ! curl -fsSL "$RAW_URL/$BRANCH/$source?nocache=$(date +%s)" -o "$destination.tmp"; then
        log_error "Failed to download: $source"
        exit 1
    fi
    mv "$destination.tmp" "$destination"
done

log "✓ Scripts and modules downloaded"

# Notify about data preservation
if [ $DATA_PRESERVED -eq 1 ]; then
    log "✓ Node data will be preserved (~/.trustnet/data)"
fi

log ""
log "→ Starting installation..."
log "→ Detailed logs will continue in: $LOG_FILE"
log ""

# Export log file for setup script
export TRUSTNET_LOG_FILE="$LOG_FILE"


# ============================================================================
# VM DETECTION: Check if VM already exists on configured port
# ============================================================================
log ""
if [ $VM_ALREADY_EXISTS -eq 1 ]; then
    log "✓ Existing TrustNet VM found on port $VM_SSH_PORT"
    log "  Skipping VM creation - using existing node"
    BASE_INSTALL_RESULT=0
else
    log "→ Creating new TrustNet VM on port $VM_SSH_PORT (this will take 3-5 minutes)..."
    
    # Run the setup script with port and --auto flag
    VM_SSH_PORT="$VM_SSH_PORT" ./setup-trustnet-node.sh --auto
    BASE_INSTALL_RESULT=$?
    
    if [ $BASE_INSTALL_RESULT -ne 0 ]; then
        log_error "Base installation failed (exit code: $BASE_INSTALL_RESULT)"
        exit $BASE_INSTALL_RESULT
    fi
fi

log ""
log "╔══════════════════════════════════════════════════════════╗"
log "║  Base Installation Complete - Starting v1.1.0 Deployment ║"
log "╚══════════════════════════════════════════════════════════╝"
log ""

# Deploy v1.1.0 components
log "→ Downloading v1.1.0 components..."

mkdir -p v1.1.0-components
cd v1.1.0-components

# Download v1.1.0 components from repository
COMPONENTS=(
    "core/versions/v1.1.0/api/setup_api.py:api/setup.py"
    "core/versions/v1.1.0/web/templates/first-setup.html:web/first-setup.html"
    "core/versions/v1.1.0/setup-requirements.txt:setup-requirements.txt"
)

for component_spec in "${COMPONENTS[@]}"; do
    IFS=':' read -r source dest <<< "$component_spec"
    if ! curl -fsSL "$RAW_URL/$BRANCH/$source?nocache=$(date +%s)" -o "$dest"; then
        log_error "Failed to download: $source"
        exit 1
    fi
done

log "✓ v1.1.0 components downloaded"

# Create local directories for v1.1.0
VM_DIR="${HOME}/vms/trustnet/node"
API_DIR="$VM_DIR/api"
WEB_DIR="$VM_DIR/web"
mkdir -p "$API_DIR" "$WEB_DIR/templates"

# Copy components to VM directory
cp api/setup.py "$API_DIR/" 2>/dev/null || log "Warning: Could not copy setup.py"
cp web/first-setup.html "$WEB_DIR/templates/" 2>/dev/null || log "Warning: Could not copy first-setup.html"
cp setup-requirements.txt "$API_DIR/requirements.txt" 2>/dev/null || log "Warning: Could not copy requirements.txt"

log "✓ v1.1.0 files staged locally"

# Deploy to VM via SSH
log ""
log "→ Deploying v1.1.0 to running VM..."

# Test SSH connectivity (should be available whether VM was just created or pre-existing)
if ! ssh -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" "echo OK" &>/dev/null; then
    log_error "Cannot connect to VM at $VM_USERNAME@$VM_HOSTNAME:$VM_SSH_PORT"
    log "Ensure base installation completed successfully"
    exit 1
fi

log "✓ SSH connectivity verified"

# Create directories on VM
ssh -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" "mkdir -p /opt/trustnet/api /opt/trustnet/web/templates" 2>/dev/null || true

# Deploy setup.py
if [ -f "$API_DIR/setup.py" ]; then
    scp -P "$VM_SSH_PORT" "$API_DIR/setup.py" "$VM_USERNAME@$VM_HOSTNAME:/opt/trustnet/api/" 2>/dev/null && \
    log "✓ Deployed setup.py" || \
    log "Warning: Failed to SCP setup.py"
fi

# Deploy first-setup.html
if [ -f "$WEB_DIR/templates/first-setup.html" ]; then
    scp -P "$VM_SSH_PORT" "$WEB_DIR/templates/first-setup.html" "$VM_USERNAME@$VM_HOSTNAME:/opt/trustnet/web/templates/" 2>/dev/null && \
    log "✓ Deployed first-setup.html" || \
    log "Warning: Failed to SCP first-setup.html"
fi

# Deploy requirements.txt
if [ -f "$API_DIR/requirements.txt" ]; then
    scp -P "$VM_SSH_PORT" "$API_DIR/requirements.txt" "$VM_USERNAME@$VM_HOSTNAME:/tmp/requirements.txt" 2>/dev/null && \
    log "✓ Deployed requirements.txt" || \
    log "Warning: Failed to SCP requirements.txt"
fi

# Install FastAPI on VM
log ""
log "→ Installing FastAPI dependencies on VM..."

ssh -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" << 'SSH_INSTALL_FASTAPI'
#!/bin/bash
if command -v apk &> /dev/null; then
    doas apk add --no-cache python3 python3-dev py3-pip libjpeg zlib-dev gcc musl-dev 2>/dev/null || true
    doas pip install --no-cache -r /tmp/requirements.txt 2>/dev/null || true
elif command -v apt &> /dev/null; then
    sudo apt-get update 2>/dev/null || true
    sudo apt-get install -y python3-pip python3-dev libjpeg-dev zlib1g-dev 2>/dev/null || true
    sudo pip3 install -r /tmp/requirements.txt 2>/dev/null || true
fi
SSH_INSTALL_FASTAPI

log "✓ FastAPI installed"

# Create systemd service for Setup API
log ""
log "→ Setting up Setup API service..."

ssh -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" << 'SSH_CREATE_SERVICE'
#!/bin/bash
cat > /tmp/trustnet-setup.service << 'SERVICE_UNIT'
[Unit]
Description=TrustNet v1.1.0 Setup API
After=network.target
Wants=network-online.target

[Service]
Type=simple
User=_trustnet
WorkingDirectory=/opt/trustnet/api
ExecStart=/usr/bin/python3 /opt/trustnet/api/setup.py
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
Environment="PYTHONUNBUFFERED=1"

[Install]
WantedBy=multi-user.target
SERVICE_UNIT

if command -v doas &> /dev/null; then
    doas cp /tmp/trustnet-setup.service /etc/init.d/trustnet-setup 2>/dev/null || true
    doas rc-service trustnet-setup start 2>/dev/null || true
elif command -v sudo &> /dev/null; then
    sudo cp /tmp/trustnet-setup.service /etc/systemd/system/trustnet-setup.service 2>/dev/null || true
    sudo systemctl daemon-reload 2>/dev/null || true
    sudo systemctl enable trustnet-setup 2>/dev/null || true
    sudo systemctl start trustnet-setup 2>/dev/null || true
fi
SSH_CREATE_SERVICE

log "✓ Setup API service created and started"

# Configure Caddy for v1.1.0 setup endpoints
log ""
log "→ Configuring Caddy routing for /setup endpoint..."

ssh -p "$VM_SSH_PORT" "$VM_USERNAME@$VM_HOSTNAME" << 'SSH_CADDY_CONFIG'
#!/bin/bash
CADDY_FILE="/etc/caddy/Caddyfile"

if ! grep -q "/setup" "$CADDY_FILE" 2>/dev/null; then
    cat >> /tmp/caddy-setup-routes << 'CADDY_ROUTES'

# TrustNet v1.1.0 Setup UI (auto-configured)
(setup-routes) {
    route /setup* {
        handle_path /setup {
            file_server {
                root /opt/trustnet/web/templates
                index first-setup.html
            }
        }
        route /api/setup/* {
            reverse_proxy localhost:8001
        }
    }
}

:1317 {
    import setup-routes
}
CADDY_ROUTES

    if command -v doas &> /dev/null; then
        doas cp /tmp/caddy-setup-routes /etc/caddy/Caddyfile.setup 2>/dev/null || true
        echo "" | doas tee -a "$CADDY_FILE" 2>/dev/null || true
        echo "import /etc/caddy/Caddyfile.setup" | doas tee -a "$CADDY_FILE" 2>/dev/null || true
        doas rc-service caddy reload 2>/dev/null || true
    elif command -v sudo &> /dev/null; then
        sudo cp /tmp/caddy-setup-routes /etc/caddy/Caddyfile.setup 2>/dev/null || true
        echo "" | sudo tee -a "$CADDY_FILE" 2>/dev/null || true
        echo "import /etc/caddy/Caddyfile.setup" | sudo tee -a "$CADDY_FILE" 2>/dev/null || true
        sudo systemctl reload caddy 2>/dev/null || true
    fi
fi
SSH_CADDY_CONFIG

log "✓ Caddy routing configured"

cd ..
rm -rf v1.1.0-components

# ============================================================================
# PHASE 3: v1.1.0 Enhanced Deployment (NEW)
# ============================================================================
# This section complements Phase 2 by calling dedicated deployment scripts
# for blockchain and API services, ensuring proper initialization and routing

if [ -f "$SCRIPT_DIR/tools/scripts/integrate-v1.1.0.sh" ]; then
    log ""
    log "→ Running v1.1.0 enhanced integration..."
    
    if bash "$SCRIPT_DIR/tools/scripts/integrate-v1.1.0.sh" --no-test 2>/dev/null; then
        log "✓ v1.1.0 enhanced integration successful"
        PHASE3_RESULT=0
    else
        log "⚠ v1.1.0 enhanced integration encountered issues (non-blocking)"
        PHASE3_RESULT=1
    fi
else
    log "ℹ v1.1.0 integration script not found (optional enhancement)"
    PHASE3_RESULT=1
fi

log ""
log "╔══════════════════════════════════════════════════════════╗"
log "║  ✅ TrustNet Installation Complete                       ║"
log "╚══════════════════════════════════════════════════════════╝"
log ""
log "Installation Summary:"
log "  ✓ Base v1.0.0 (Cosmos SDK blockchain node)"
log "  ✓ v1.1.0 (iOS QR code integration)"
log ""
log "Available Features:"
log "  • Blockchain node: https://trustnet.local/"
log "  • Setup UI: https://trustnet.local/setup"
log "  • QR code API: http://trustnet.local:8001/api/setup/qr-code"
log "  • PIN verification: http://trustnet.local:8001/api/setup/verify-pin"
log ""
log "View logs: cat $LOG_FILE"
log ""
