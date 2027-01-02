#!/bin/bash
# Version: 1.0.0 - TrustNet Node Setup

################################################################################
# TrustNet Node - Fully Automated Setup
#
# Creates a complete TrustNet blockchain node with:
#   - Hostname: trustnet.local
#   - User: ${VM_USERNAME} (warden) with sudo
#   - SSH key authentication  
#   - Blockchain tools: Cosmos SDK, Ignite CLI, TrustNet client
#   - SSL/HTTPS with Let's Encrypt
#   - Automated Alpine installation
#   - SSH config on host
#
# Usage:
#   ./setup-trustnet-node.sh [--auto|-y] [--arch=x86_64|aarch64]
#
#   --auto, -y             Use recommended settings without prompts
#   --arch=x86_64          Use x86_64 architecture (default, fast KVM on Intel/AMD)
#   --arch=aarch64         Use ARM64 architecture (for cloud pods, slow on x86_64 hosts)
#
################################################################################

set -euo pipefail

export TERM="${TERM:-dumb}"

# Logging configuration
LOG_DIR="${HOME}/.trustnet/logs"
if [ -n "${TRUSTNET_LOG_FILE:-}" ]; then
    # Use log file from install.sh
    LOG_FILE="$TRUSTNET_LOG_FILE"
else
    # Create new log file
    LOG_FILE="${LOG_DIR}/setup-$(date +%Y%m%d-%H%M%S).log"
    mkdir -p "$LOG_DIR"
fi

# All output goes to both console and log file
exec > >(tee -a "$LOG_FILE")
exec 2>&1

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting TrustNet Node setup..."
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Log file: $LOG_FILE"

# Trap errors and cleanup
trap 'echo "[$(date +\"%Y-%m-%d %H:%M:%S\")] ERROR: Installation failed at line $LINENO. Check log: $LOG_FILE" >&2; exit 1' ERR

# Parse command-line arguments
AUTO_MODE=false
ALPINE_ARCH="x86_64"  # Default to x86_64 for speed (KVM on Intel/AMD hosts)
for arg in "$@"; do
    case $arg in
        --auto|-y)
            AUTO_MODE=true
            shift
            ;;
        --arch=x86_64)
            ALPINE_ARCH="x86_64"
            shift
            ;;
        --arch=aarch64)
            ALPINE_ARCH="aarch64"
            shift
            ;;
        --arch=*)
            echo "Error: Invalid architecture. Use --arch=x86_64 or --arch=aarch64"
            exit 1
            ;;
    esac
done

################################################################################
# Configuration
################################################################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Detect if we're running from one-liner install (~/trustnet/) or from repo
if [ "$(basename "$SCRIPT_DIR")" = "trustnet" ]; then
    # One-liner install: ~/trustnet/setup-trustnet-node.sh
    PROJECT_ROOT="$SCRIPT_DIR"
else
    # Development/repo: ~/GitProjects/TrustNet/trustnet-wip/tools/setup-trustnet-node.sh
    PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
fi

# All TrustNet persistent data goes in ~/.trustnet/
# This ensures cache, backups, and keys are in one place
CACHE_DIR="${HOME}/.trustnet/cache"

VM_DIR="${HOME}/vms/trustnet/core"
VM_NAME="node"
VM_MEMORY="2G"
VM_CPUS="2"
VM_SSH_PORT="${VM_SSH_PORT:-2222}"

# TrustNet Node Configuration
VM_HOSTNAME="trustnet.local"
VM_USERNAME="warden"
SSH_KEY_NAME="trustnet-warden"

# Disk configuration
SYSTEM_DISK_SIZE="20G"
CACHE_DISK_SIZE="5G"
DATA_DISK_SIZE="30G"
SYSTEM_DISK="${VM_DIR}/core.qcow2"
CACHE_DISK="${VM_DIR}/core-cache.qcow2"
DATA_DISK="${VM_DIR}/core-data.qcow2"

# Alpine configuration (will be auto-detected to latest stable)
ALPINE_VERSION="${TRUSTNET_ALPINE_VERSION:-3.19}"  # FactoryVM-proven stable generation
# ALPINE_ARCH set from command-line args (defaults to x86_64)

# Export variables for modules
export SCRIPT_DIR PROJECT_ROOT VM_DIR VM_NAME VM_MEMORY VM_CPUS VM_SSH_PORT
export VM_HOSTNAME VM_USERNAME SSH_KEY_NAME
export SYSTEM_DISK_SIZE CACHE_DISK_SIZE DATA_DISK_SIZE SYSTEM_DISK CACHE_DISK DATA_DISK
export ALPINE_VERSION ALPINE_ARCH CACHE_DIR

################################################################################
# Source Modules
################################################################################

# Determine lib directory location
if [ "$(basename "$SCRIPT_DIR")" = "trustnet" ]; then
    # One-liner install: ~/trustnet/lib/
    LIB_DIR="${SCRIPT_DIR}/lib"
else
    # Development/repo: ~/GitProjects/TrustNet/trustnet-wip/tools/lib/
    LIB_DIR="${SCRIPT_DIR}/lib"
fi

# Verify lib directory exists
if [ ! -d "$LIB_DIR" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: Module directory not found: $LIB_DIR" >&2
    exit 1
fi

# Core utilities
source "${LIB_DIR}/common.sh"

# Cache and download management
source "${LIB_DIR}/cache-manager.sh"

# VM lifecycle
source "${LIB_DIR}/vm-lifecycle.sh"

# VM bootstrap and configuration
source "${LIB_DIR}/vm-bootstrap.sh"

# Tool installers
source "${LIB_DIR}/install-caddy.sh"
source "${LIB_DIR}/install-cosmos-sdk.sh"
source "${LIB_DIR}/install-certificates.sh"

# v1.1.0 iOS setup components
source "${LIB_DIR}/install-v1.1.0-components.sh"

# UI/Documentation
source "${LIB_DIR}/setup-motd.sh"

################################################################################
# Helper Functions
################################################################################

offer_configuration_choice() {
    if [ "$AUTO_MODE" = "true" ]; then
        log_info "Auto mode: Using recommended configuration"
        return 0
    fi
    
    log ""
    log "TrustNet Node Configuration"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log ""
    log "Recommended Settings:"
    log "  Memory: ${VM_MEMORY}"
    log "  CPUs: ${VM_CPUS}"
    log "  System Disk: ${SYSTEM_DISK_SIZE}"
    log "  Cache Disk: ${CACHE_DISK_SIZE}"
    log "  Data Disk: ${DATA_DISK_SIZE}"
    log ""
    
    read -p "Use recommended settings? [Y/n] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        log_success "Using recommended configuration"
    else
        log_info "Custom configuration not yet supported - using recommended"
    fi
}

generate_start_script() {
    log "Generating TrustNet Node start script..."
    
    local uefi_fw=$(find_uefi_firmware)
    
    cat > "${VM_DIR}/start-node.sh" << EOF
#!/bin/bash
# Always use the actual VM directory, not symlink location
VM_DIR="\${HOME}/vms/trustnet/node"
SYSTEM_DISK="\${VM_DIR}/node.qcow2"
CACHE_DISK="\${VM_DIR}/node-cache.qcow2"
DATA_DISK="\${VM_DIR}/node-data.qcow2"
UEFI_FW="${uefi_fw}"
VM_MEMORY="${VM_MEMORY}"
VM_CPUS="${VM_CPUS}"
SSH_PORT="${VM_SSH_PORT}"
PID_FILE="\${VM_DIR}/node.pid"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ -f "\$PID_FILE" ] && sudo kill -0 \$(cat "\$PID_FILE") 2>/dev/null; then
    echo -e "\${YELLOW}TrustNet Node is already running\${NC}"
    echo "  Connect: ssh trustnet"
    exit 0
fi

# Add /etc/hosts entry for trustnet.local
if ! grep -q "trustnet.local" /etc/hosts 2>/dev/null; then
    echo "127.0.0.1 trustnet.local" | sudo tee -a /etc/hosts > /dev/null
fi

echo -e "\${GREEN}Starting TrustNet Node...\${NC}"

# Detect architecture and set QEMU command
HOST_ARCH=\$(uname -m)
if [ "\$HOST_ARCH" = "x86_64" ] && [ -e /dev/kvm ] && [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    # x86_64 with KVM: Native virtualization (fast!)
    QEMU_ACCEL="-accel kvm"
    QEMU_SYSTEM="qemu-system-x86_64"
    QEMU_MACHINE="-M q35"
    QEMU_CPU="-cpu host"
    QEMU_BIOS=""  # Use default BIOS
elif [ "\$HOST_ARCH" = "aarch64" ] && [ -e /dev/kvm ] && [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    # ARM64 with KVM: Native virtualization
    QEMU_ACCEL="-accel kvm"
    QEMU_SYSTEM="qemu-system-aarch64"
    QEMU_MACHINE="-M virt"
    QEMU_CPU="-cpu host"
    QEMU_BIOS="-bios \${UEFI_FW}"
else
    # Fallback: TCG emulation (slow)
    QEMU_ACCEL="-accel tcg"
    if [ "\$HOST_ARCH" = "x86_64" ]; then
        QEMU_SYSTEM="qemu-system-x86_64"
        QEMU_MACHINE="-M q35"
        QEMU_CPU="-cpu qemu64"
        QEMU_BIOS=""
    else
        QEMU_SYSTEM="qemu-system-aarch64"
        QEMU_MACHINE="-M virt"
        QEMU_CPU="-cpu cortex-a72"
        QEMU_BIOS="-bios \${UEFI_FW}"
    fi
fi

touch "\${PID_FILE}"

sudo \${QEMU_SYSTEM} \\
    \${QEMU_MACHINE} \${QEMU_ACCEL} \\
    \${QEMU_CPU} \\
    -smp \${VM_CPUS} \\
    -m \${VM_MEMORY} \\
    \${QEMU_BIOS} \\
    -drive file="\${SYSTEM_DISK}",if=virtio,format=qcow2 \\
    -drive file="\${CACHE_DISK}",if=virtio,format=qcow2 \\
    -drive file="\${DATA_DISK}",if=virtio,format=qcow2 \\
    -device virtio-net-pci,netdev=net0 \\
    -netdev user,id=net0,hostfwd=tcp::\${SSH_PORT}-:22,hostfwd=tcp::443-:443 \\
    -serial file:\${VM_DIR}/console.log -monitor none \\
    -display none \\
    -daemonize \\
    -pidfile "\${PID_FILE}"

sudo chmod 0644 "\${VM_DIR}/console.log" 2>/dev/null || true

echo "✓ TrustNet Node started"
echo "  SSH: ssh trustnet"
echo "  Web UI: https://trustnet.local"
EOF

    chmod +x "${VM_DIR}/start-node.sh"
    
    # Create stop script
    cat > "${VM_DIR}/stop-node.sh" << 'EOF'
#!/bin/bash
VM_DIR="${HOME}/vms/trustnet/node"
PID_FILE="${VM_DIR}/node.pid"

if [ ! -f "$PID_FILE" ]; then
    echo "TrustNet Node is not running"
    exit 0
fi

PID=$(cat "$PID_FILE")
if sudo kill -0 "$PID" 2>/dev/null; then
    echo "Stopping TrustNet Node..."
    sudo kill "$PID"
    rm -f "$PID_FILE"
    echo "✓ TrustNet Node stopped"
else
    echo "TrustNet Node process not found"
    rm -f "$PID_FILE"
fi
EOF

    chmod +x "${VM_DIR}/stop-node.sh"
    
    # Create status script
    cat > "${VM_DIR}/status-node.sh" << 'EOF'
#!/bin/bash
VMDIR="${HOME}/vms/trustnet/node"
VM_PORT=2222
VM_HOSTNAME="trustnet.local"
VM_USER="warden"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  TrustNet VM Status Check${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -n "Checking port $VM_PORT... "
if nc -z localhost $VM_PORT 2>/dev/null; then
    echo -e "${GREEN}✓ Port is OPEN${NC}"
    PORT_OPEN=1
else
    echo -e "${RED}✗ Port is CLOSED${NC}"
    PORT_OPEN=0
fi

if [ $PORT_OPEN -eq 1 ]; then
    echo -n "Testing SSH connectivity... "
    if timeout 3 ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        -p $VM_PORT "$VM_USER@$VM_HOSTNAME" "echo OK" 2>/dev/null > /dev/null; then
        echo -e "${GREEN}✓ SSH RESPONDING${NC}"
        SSH_OK=1
    else
        echo -e "${YELLOW}⚠ SSH NOT RESPONDING${NC}"
        SSH_OK=0
    fi
else
    echo -e "${YELLOW}⚠ Skipping SSH test (port closed)${NC}"
    SSH_OK=0
fi

echo -n "Checking QEMU process... "
PID_FILE="${VMDIR}/node.pid"
if [ -f "$PID_FILE" ] && sudo kill -0 $(cat "$PID_FILE") 2>/dev/null; then
    echo -e "${GREEN}✓ QEMU RUNNING${NC}"
    QEMU_RUNNING=1
else
    echo -e "${RED}✗ QEMU NOT RUNNING${NC}"
    QEMU_RUNNING=0
fi

echo -n "Checking VM disk files... "
DISKS_OK=1
if [ ! -f "$VMDIR/node.qcow2" ]; then
    echo -e "${RED}✗ System disk missing${NC}"
    DISKS_OK=0
elif [ ! -f "$VMDIR/node-cache.qcow2" ]; then
    echo -e "${YELLOW}⚠ Cache disk missing (optional)${NC}"
elif [ ! -f "$VMDIR/node-data.qcow2" ]; then
    echo -e "${YELLOW}⚠ Data disk missing (optional)${NC}"
else
    echo -e "${GREEN}✓ All disk files present${NC}"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo "Status Summary:"
echo -e "${BLUE}─────────────────────────────────────────────────────────${NC}"

if [ $QEMU_RUNNING -eq 1 ] && [ $SSH_OK -eq 1 ]; then
    echo -e "${GREEN}✓ TrustNet VM is RUNNING and ACCESSIBLE${NC}"
    echo "  Command: ssh -p $VM_PORT $VM_USER@$VM_HOSTNAME"
    if ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -p "$VM_PORT" "$VM_USER@$VM_HOSTNAME" "sudo rc-service trustnet status" 2>/dev/null | grep -Eq 'started|running'; then
        echo -e "  ${GREEN}✓ Blockchain Service: RUNNING${NC}"
    else
        echo -e "  ${YELLOW}⚠ Blockchain Service: NOT RUNNING${NC}"
    fi
    if ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -p "$VM_PORT" "$VM_USER@$VM_HOSTNAME" "sudo rc-service caddy status" 2>/dev/null | grep -Eq 'started|running'; then
        echo -e "  ${GREEN}✓ Caddy HTTPS: RUNNING${NC}"
    else
        echo -e "  ${YELLOW}⚠ Caddy HTTPS: NOT RUNNING${NC}"
    fi
    if ssh -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -p "$VM_PORT" "$VM_USER@$VM_HOSTNAME" "sudo rc-service trustnet-modules status" 2>/dev/null | grep -Eq 'started|running'; then
        echo -e "  ${GREEN}✓ Module Manager: RUNNING${NC}"
    else
        echo -e "  ${YELLOW}⚠ Module Manager: NOT RUNNING${NC}"
    fi
    echo ""
    echo "Access your node:"
    echo "  SSH:     ssh trustnet"
    echo "  Web UI:  https://trustnet.local"
    echo "  RPC:     https://rpc.trustnet.local"
    echo "  REST API: https://api.trustnet.local"
    echo "  Modules:  https://modules.trustnet.local"
    echo ""
    echo "Management:"
    echo "  Start:   ~/vms/trustnet/node/start-node.sh"
    echo "  Stop:    ~/vms/trustnet/node/stop-node.sh"
    echo "  Status:  ~/vms/trustnet/node/status-node.sh"
    EXIT_CODE=0
elif [ $QEMU_RUNNING -eq 1 ] && [ $PORT_OPEN -eq 1 ]; then
    echo -e "${YELLOW}⚠ TrustNet VM is RUNNING but SSH is NOT RESPONDING${NC}"
    echo "  (VM may still be booting, try again in 30 seconds)"
    EXIT_CODE=1
elif [ $QEMU_RUNNING -eq 1 ]; then
    echo -e "${YELLOW}⚠ TrustNet VM is RUNNING but PORT is CLOSED${NC}"
    echo "  (Check QEMU configuration)"
    EXIT_CODE=2
else
    echo -e "${RED}✗ TrustNet VM is NOT RUNNING${NC}"
    echo "  To start: bash $VMDIR/start-node.sh"
    EXIT_CODE=3
fi

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""

exit $EXIT_CODE
EOF

    chmod +x "${VM_DIR}/status-node.sh"
    
    log_success "Start/stop/status scripts created"
}

deploy_module_manager_via_ssh() {
    log "Installing TrustNet Module Manager"

    local page="${PROJECT_ROOT}/tools/caddy-pages/modules.html"
    local api="${PROJECT_ROOT}/tools/module-manager/modules_api.py"
    local service="${PROJECT_ROOT}/tools/module-manager/trustnet-modules"

    if [ ! -f "$page" ] || [ ! -f "$api" ] || [ ! -f "$service" ]; then
        log_error "Module Manager source files are missing"
        return 1
    fi

    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        "${VM_USERNAME}@localhost" \
        "sudo apk add --no-cache python3 && sudo mkdir -p /var/www/trustnet-modules /opt/trustnet/modules /var/lib/trustnet/modules"

    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$page" "${VM_USERNAME}@localhost:/tmp/modules.html"
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$api" "${VM_USERNAME}@localhost:/tmp/modules_api.py"
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$service" "${VM_USERNAME}@localhost:/tmp/trustnet-modules"

    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "${VM_USERNAME}@localhost" << 'EOF'
sudo cp /tmp/modules.html /var/www/trustnet-modules/index.html
sudo cp /tmp/modules_api.py /opt/trustnet/modules/modules_api.py
sudo cp /tmp/trustnet-modules /etc/init.d/trustnet-modules
sudo chmod 755 /var/www/trustnet-modules/index.html /opt/trustnet/modules/modules_api.py /etc/init.d/trustnet-modules
sudo rc-update add trustnet-modules default 2>/dev/null || true
sudo rc-service trustnet-modules restart 2>/dev/null || sudo rc-service trustnet-modules start
EOF

    log_success "Module Manager installed at https://modules.${VM_HOSTNAME}"
}

configure_ssh_on_host() {
    log "Configuring SSH on Host"
    
    local ssh_config="${HOME}/.ssh/config"
    
    mkdir -p "${HOME}/.ssh"
    chmod 700 "${HOME}/.ssh"
    
    # Remove old TrustNet entries if they exist
    if [ -f "$ssh_config" ]; then
        awk '/^# TrustNet Node/,/^$/{next} /^Host trustnet$/,/^$/{next} {print}' "$ssh_config" > "${ssh_config}.tmp"
        mv "${ssh_config}.tmp" "$ssh_config"
    else
        touch "$ssh_config"
    fi
    
    chmod 600 "$ssh_config"
    
    # Add fresh SSH config entry
    cat >> "$ssh_config" << EOF

# TrustNet Node
Host trustnet
    HostName localhost
    Port ${VM_SSH_PORT}
    User ${VM_USERNAME}
    IdentityFile ${VM_SSH_PRIVATE_KEY}
    IdentitiesOnly yes
    ForwardAgent yes
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    LogLevel ERROR

EOF

    log_success "SSH config updated (ssh trustnet)"
}

save_credentials() {
    log "Saving Credentials"
    
    cat > "${VM_DIR}/credentials.txt" << EOF
╔══════════════════════════════════════════════════════════════════════╗
║                                                                      ║
║                    TrustNet Node Access Info                         ║
║                                                                      ║
╚══════════════════════════════════════════════════════════════════════╝

Installation Date: $(date)

SSH Access:
  Command: ssh trustnet
  User: ${VM_USERNAME}
  Port: ${VM_SSH_PORT}
  
Web UI:
  URL: https://trustnet.local
  Purpose: Identity management, reputation dashboard, transactions
  
Blockchain Network:
  Network: TrustNet Hub
  RPC: https://rpc.trustnet.network:26657
  API: https://api.trustnet.network:1317
  
Node Configuration:
  Config: ~/trustnet/config/config.toml
  Data: ~/trustnet/data
  Keys: ~/trustnet/keys
  
VM Management:
  Start: ~/vms/trustnet/node/start-node.sh
  Stop: ~/vms/trustnet/node/stop-node.sh
  Directory: ~/vms/trustnet/node

Next Steps:
  1. Access web UI: https://trustnet.local
  2. Register your identity (creates cryptographic keypair)
  3. Get verified by community members
  4. Start building reputation!

Documentation:
  White Paper: https://trustnet.network/whitepaper
  CLI Guide: https://docs.trustnet.network/cli
  API Reference: https://docs.trustnet.network/api

╔══════════════════════════════════════════════════════════════════════╗
║  Your identity keys are stored in ~/trustnet/keys                         ║
║  BACK THEM UP! Loss of keys = loss of identity and reputation       ║
╚══════════════════════════════════════════════════════════════════════╝
EOF

    log_success "Credentials saved to ~/vms/trustnet/node/credentials.txt"
}

clone_clean_core_and_create_registry() {
    local trustnet_root="${HOME}/vms/trustnet"
    local core_dir="${trustnet_root}/core"
    local node_dir="${trustnet_root}/node"
    local registry_dir="${trustnet_root}/reg"

    log "Creating core, node, and registry disk layout..."
    mkdir -p "$core_dir" "$node_dir" "$registry_dir"

    local source_system="${SYSTEM_DISK}"
    local source_cache="${CACHE_DISK}"
    local source_data="${DATA_DISK}"

    if [ "$source_system" != "$core_dir/core.qcow2" ]; then
        cp --reflink=auto -f "$source_system" "$core_dir/core.qcow2"
    fi
    if [ "$source_cache" != "$core_dir/core-cache.qcow2" ] && [ ! -f "$core_dir/core-cache.qcow2" ]; then
        cp --reflink=auto -f "$source_cache" "$core_dir/core-cache.qcow2"
    fi
    if [ "$source_data" != "$core_dir/core-data.qcow2" ] && [ ! -f "$core_dir/core-data.qcow2" ]; then
        cp --reflink=auto -f "$source_data" "$core_dir/core-data.qcow2"
    fi

    cp --reflink=auto -f "$core_dir/core.qcow2" "$node_dir/node.qcow2"
    if [ ! -f "$node_dir/node-cache.qcow2" ]; then
        cp --reflink=auto -f "$core_dir/core-cache.qcow2" "$node_dir/node-cache.qcow2"
    fi
    if [ ! -f "$node_dir/node-data.qcow2" ]; then
        cp --reflink=auto -f "$core_dir/core-data.qcow2" "$node_dir/node-data.qcow2"
    fi

    cp --reflink=auto -f "$core_dir/core.qcow2" "$registry_dir/reg.qcow2"
    if [ ! -f "$registry_dir/reg-cache.qcow2" ]; then
        cp --reflink=auto -f "$core_dir/core-cache.qcow2" "$registry_dir/reg-cache.qcow2"
    fi
    if [ ! -f "$registry_dir/reg-data.qcow2" ]; then
        cp --reflink=auto -f "$core_dir/core-data.qcow2" "$registry_dir/reg-data.qcow2"
    fi

    SYSTEM_DISK="$node_dir/node.qcow2"
    CACHE_DISK="$node_dir/node-cache.qcow2"
    DATA_DISK="$node_dir/node-data.qcow2"
    VM_DIR="$node_dir"

    log_success "Core, node, and registry disks created"
}

generate_registry_start_script() {
    local registry_dir="${HOME}/vms/trustnet/reg"
    cat > "${registry_dir}/start-reg.sh" << 'EOF'
#!/bin/bash
set -euo pipefail

VM_DIR="${HOME}/vms/trustnet/reg"
PID_FILE="${VM_DIR}/reg.pid"

if [ -f "$PID_FILE" ] && sudo kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "TrustNet Registry is already running"
    exit 0
fi

HOST_ARCH=$(uname -m)
if [ "$HOST_ARCH" = "x86_64" ] && [ -e /dev/kvm ] && [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    ACCEL="-accel kvm"
    CPU="-cpu host"
    MACHINE="-M q35"
else
    ACCEL="-accel tcg"
    CPU="-cpu qemu64"
    MACHINE="-M q35"
fi

sudo qemu-system-x86_64 \
    "$MACHINE" $ACCEL $CPU \
    -smp 2 -m 4G \
    -drive file="${VM_DIR}/reg.qcow2",if=virtio,format=qcow2 \
    -drive file="${VM_DIR}/reg-cache.qcow2",if=virtio,format=qcow2 \
    -drive file="${VM_DIR}/reg-data.qcow2",if=virtio,format=qcow2 \
    -device virtio-net-pci,netdev=net0 \
    -netdev user,id=net0,hostfwd=tcp::2223-:22,hostfwd=tcp::8053-:443 \
    -serial file:"${VM_DIR}/console.log" -monitor none \
    -display none -daemonize -pidfile "$PID_FILE"

sudo chmod 0644 "${VM_DIR}/console.log" 2>/dev/null || true

echo "✓ TrustNet Registry started"
echo "  SSH: ssh trustnet-reg"
echo "  Web: https://reg.trustnet.local"
EOF

    cat > "${registry_dir}/stop-reg.sh" << 'EOF'
#!/bin/bash
set -e
VM_DIR="${HOME}/vms/trustnet/reg"
PID_FILE="${VM_DIR}/reg.pid"
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if sudo kill -0 "$PID" 2>/dev/null; then
        sudo kill "$PID"
    fi
    rm -f "$PID_FILE"
fi
echo "✓ TrustNet Registry stopped"
EOF

    cat > "${registry_dir}/status-reg.sh" << 'EOF'
#!/bin/bash
VM_DIR="${HOME}/vms/trustnet/reg"
PID_FILE="${VM_DIR}/reg.pid"
if [ -f "$PID_FILE" ] && sudo kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "Registry: RUNNING"
else
    echo "Registry: STOPPED"
fi
echo "  Web: https://reg.trustnet.local"
echo "  SSH: ssh trustnet-reg"
echo "  Health: https://reg.trustnet.local:8053/health"
EOF

    chmod +x "${registry_dir}/start-reg.sh" "${registry_dir}/stop-reg.sh" "${registry_dir}/status-reg.sh"
}

configure_registry_vm() {
    log "Configuring TrustNet Registry VM..."
    generate_registry_start_script

    local registry_dir="${HOME}/vms/trustnet/reg"
    local registry_key="${HOME}/.ssh/trustnet-registry-keeper"
    mkdir -p "${HOME}/.ssh"
    if [ ! -f "$registry_key" ]; then
        ssh-keygen -t ed25519 -f "$registry_key" -N "" -C "keeper@reg.trustnet.local"
    fi

    export VM_DIR="$registry_dir"
    export VM_NAME="reg"
    export VM_SSH_PORT=2223
    export VM_HOSTNAME="reg.trustnet.local"
    export VM_USERNAME="keeper"
    export SSH_KEY_NAME="trustnet-registry-keeper"
    export VM_SSH_PRIVATE_KEY="$registry_key"
    export VM_SSH_PUBLIC_KEY="${registry_key}.pub"
    export VM_START_SCRIPT="${registry_dir}/start-reg.sh"
    export SYSTEM_DISK="${registry_dir}/reg.qcow2"
    export CACHE_DISK="${registry_dir}/reg-cache.qcow2"
    export DATA_DISK="${registry_dir}/reg-data.qcow2"

    configure_installed_vm

    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$VM_USERNAME@localhost" \
        "sudo apk add --no-cache python3 caddy && sudo mkdir -p /var/www/trustnet-registry /opt/trustnet/registry /var/lib/trustnet-registry/modules"

    local page="${PROJECT_ROOT}/tools/registry/index.html"
    local api="${PROJECT_ROOT}/tools/registry/registry_api.py"
    local service="${PROJECT_ROOT}/tools/registry/trustnet-registry"

    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$page" "${VM_USERNAME}@localhost:/tmp/registry-index.html"
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$api" "${VM_USERNAME}@localhost:/tmp/registry_api.py"
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$service" "${VM_USERNAME}@localhost:/tmp/trustnet-registry"

    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        "$VM_USERNAME@localhost" << 'EOF'
sudo cp /tmp/registry-index.html /var/www/trustnet-registry/index.html
sudo cp /tmp/registry_api.py /opt/trustnet/registry/registry_api.py
sudo cp /tmp/trustnet-registry /etc/init.d/trustnet-registry
sudo chmod 755 /var/www/trustnet-registry/index.html /opt/trustnet/registry/registry_api.py /etc/init.d/trustnet-registry

sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /tmp/reg.key -out /tmp/reg.crt \
    -subj '/CN=*.trustnet.local' \
    -addext 'subjectAltName=DNS:reg.trustnet.local,DNS:*.trustnet.local,DNS:trustnet.local' >/dev/null 2>&1
sudo mkdir -p /etc/caddy/certs
sudo cp /tmp/reg.crt /etc/caddy/certs/wildcard.crt
sudo cp /tmp/reg.key /etc/caddy/certs/wildcard.key
sudo chown caddy:caddy /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
sudo chmod 644 /etc/caddy/certs/wildcard.crt
sudo chmod 640 /etc/caddy/certs/wildcard.key

sudo tee /etc/caddy/Caddyfile >/dev/null << CADDYEOF
reg.trustnet.local:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    handle /api/v1/registry* {
        reverse_proxy http://127.0.0.1:8054
    }
    handle /api/v1/modules/catalog* {
        reverse_proxy http://127.0.0.1:8054
    }
    handle {
        root * /var/www/trustnet-registry
        file_server
    }
}
http://reg.trustnet.local {
    redir https://reg.trustnet.local{uri} permanent
}
CADDYEOF

sudo rc-update add caddy default 2>/dev/null || true
sudo rc-update add trustnet-registry default 2>/dev/null || true
sudo rc-service caddy restart 2>/dev/null || sudo rc-service caddy start
sudo rc-service trustnet-registry restart 2>/dev/null || sudo rc-service trustnet-registry start
EOF

    local host_hosts_file="${HOME}/.ssh/config"
    if [ -f "$host_hosts_file" ]; then
        if ! grep -q '^Host trustnet-reg$' "$host_hosts_file"; then
            cat >> "$host_hosts_file" << EOF

# TrustNet Registry
Host trustnet-reg
    HostName localhost
    Port ${VM_SSH_PORT}
    User keeper
    IdentityFile ${registry_key}
    IdentitiesOnly yes
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
EOF
        fi
    fi

    log_success "Registry VM base, Caddy, UI, and API configured"
}

print_completion_message() {
    log ""
    log "╔══════════════════════════════════════════════════════════════════════╗"
    log "║                                                                      ║"
    log "║               🎉 TrustNet Node Installation Complete! 🎉             ║"
    log "║                                                                      ║"
    log "╚══════════════════════════════════════════════════════════════════════╝"
    log ""
    log "✅ VM created and configured"
    log "✅ Cosmos SDK and Ignite CLI installed"
    log "✅ TrustNet blockchain client configured"
    log "✅ Caddy web server with HTTPS"
    log "✅ SSL certificates installed (wildcard for *.trustnet.local)"
    log ""
    log "Access your node:"
    log "  SSH: ssh trustnet"
    log "  Web UI: https://trustnet.local"
    log "  RPC API: https://rpc.trustnet.local"
    log "  P2P: https://p2p.trustnet.local"
    log "  REST API: https://api.trustnet.local"
    log "  Modules: https://modules.trustnet.local"
    log ""
    log "⚠️  IMPORTANT - Add to your LOCAL machine's /etc/hosts:"
    log "  127.0.0.1  trustnet.local rpc.trustnet.local p2p.trustnet.local api.trustnet.local modules.trustnet.local"
    log ""
    log "  macOS/Linux: /etc/hosts"
    log "  Windows: C:\\Windows\\System32\\drivers\\etc\\hosts"
    log ""
    log "Then flush DNS cache:"
    log "  macOS: sudo dscacheutil -flushcache"
    log "  Linux: sudo systemctl restart nscd"
    log ""
    log "  Credentials saved to:"
    log "  ~/vms/trustnet/node/credentials.txt"
    log ""
    log "Start your node:"
    log "  ~/vms/trustnet/node/start-node.sh"
    log ""
    log "Next steps:"
    log "  1. Add domains to your /etc/hosts (see above ⚠️)"
    log "  2. Visit https://trustnet.local"
    log "  3. Register your identity"
    log "  4. Start building reputation!"
    log ""
}

################################################################################
# Main Installation Flow
################################################################################

main() {
    clear 2>/dev/null || true
    log ""
    log "═══════════════════════════════════════════════════════════════"
    log "    TrustNet Node Installer v1.0.0"
    log "    Blockchain-Based Trust Network (Cosmos SDK)"
    log "═══════════════════════════════════════════════════════════════"
    log ""
    log_info "Architecture: ${ALPINE_ARCH} $([ "$ALPINE_ARCH" = "x86_64" ] && echo "(fast KVM)" || echo "(for cloud pods)")"
    log ""
    
    # Pre-flight checks
    check_dependencies
    offer_configuration_choice
    
    # Generate secure passwords
    log_info "Generating secure passwords..."
    VM_ROOT_PASSWORD=$(generate_secure_password)
    WARDEN_OS_PASSWORD=$(generate_secure_password)
    
    export VM_ROOT_PASSWORD WARDEN_OS_PASSWORD
    
    # Create VM directory
    mkdir -p "$VM_DIR"
    cd "$VM_DIR"
    
    # Setup for VM creation
    ensure_qemu
    setup_ssh_keys
    
    # Phase 1: Download and cache Alpine
    download_alpine
    
    # Phase 2: Create and configure VM
    create_disks
    start_vm_for_install
    
    # (Alpine installer runs automatically here via alpine-install.exp)

    # Preserve and clone the clean Alpine core disk before node-specific configuration
    clone_clean_core_and_create_registry

    # Phase 3: Generate start script (needed before configure_installed_vm)
    generate_start_script
    
    # Phase 4: Bootstrap Alpine OS (after installation completes)
    # (configure_installed_vm handles user creation, disks, and SSH)
    configure_installed_vm
    
    # Phase 5: Install software
    install_caddy_via_ssh
    run_blockchain_installation
    deploy_module_manager_via_ssh
    
    # Phase 5b: Install v1.1.0 iOS setup components
    install_v1.1.0_components_via_ssh

    # Phase 6: Configure SSL certificates
    install_certificates_on_host
    
    # Phase 7: Configure MOTD and final touches
    setup_motd_via_ssh
    
    # Phase 8: Configure host SSH and save credentials
    configure_ssh_on_host
    save_credentials

    # Phase 8b: Configure registry VM from the clean core clone
    configure_registry_vm
    
    # Completion
    print_completion_message
}

# Run main installation
main "$@"
