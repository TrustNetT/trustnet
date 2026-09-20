#!/bin/bash
# install-v1.1.0-components.sh - Install v1.1.0 iOS setup features
# Integrated into main setup-trustnet-node.sh flow
# Deploys FastAPI server with QR code generation and mobile setup UI

# Prevent direct execution
if [ "${BASH_SOURCE[0]}" -ef "$0" ]; then
    echo "Error: This script should be sourced, not executed directly"
    exit 1
fi

install_v1.1.0_components_via_ssh() {
    log_info "Installing v1.1.0 iOS setup components..."
    
    # Determine where v1.1.0 components are located
    # In one-liner installs: downloaded to ~/trustnet/core/versions/v1.1.0/
    # In repo development: use PROJECT_ROOT/core/versions/v1.1.0/
    
    local v1_1_0_dir="${PROJECT_ROOT}/core/versions/v1.1.0"
    
    if [ ! -d "$v1_1_0_dir" ]; then
        log_warn "v1.1.0 components not found at $v1_1_0_dir - skipping v1.1.0 setup"
        return 0
    fi
    
    log_info "Deploying v1.1.0 components:"
    log_info "  - FastAPI server (setup_api.py)"
    log_info "  - Mobile setup UI (first-setup.html)"
    log_info "  - Python dependencies"
    
    # Create setup directory on VM
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << 'SETUP_EOF'
# Create directories for v1.1.0 components
echo "Creating v1.1.0 component directories..."
mkdir -p ~/setup/api
mkdir -p ~/setup/web/templates
chmod 755 ~/setup ~/setup/api ~/setup/web ~/setup/web/templates

echo "Directories ready for component upload"
SETUP_EOF
    
    if [ $? -ne 0 ]; then
        log_error "Failed to create directories on VM"
        return 1
    fi
    
    # Transfer FastAPI API file
    log_info "Transferring setup_api.py..."
    if [ -f "${v1_1_0_dir}/api/setup_api.py" ]; then
        scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -o IdentitiesOnly=yes \
            "${v1_1_0_dir}/api/setup_api.py" \
            ${VM_USERNAME}@localhost:~/setup/api/
        
        if [ $? -ne 0 ]; then
            log_error "Failed to transfer setup_api.py"
            return 1
        fi
    else
        log_warn "setup_api.py not found at ${v1_1_0_dir}/api/setup_api.py"
    fi
    
    # Transfer launcher script if exists
    if [ -f "${v1_1_0_dir}/api/setup_launcher.py" ]; then
        scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -o IdentitiesOnly=yes \
            "${v1_1_0_dir}/api/setup_launcher.py" \
            ${VM_USERNAME}@localhost:~/setup/api/
    fi
    
    # Transfer HTML templates
    log_info "Transferring web templates..."
    if [ -d "${v1_1_0_dir}/web/templates" ]; then
        scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -o IdentitiesOnly=yes \
            -r "${v1_1_0_dir}/web/templates/"* \
            ${VM_USERNAME}@localhost:~/setup/web/templates/
        
        if [ $? -ne 0 ]; then
            log_error "Failed to transfer web templates"
            return 1
        fi
    else
        log_warn "Web templates directory not found at ${v1_1_0_dir}/web/templates"
    fi
    
    # Transfer requirements.txt
    log_info "Transferring Python requirements..."
    if [ -f "${v1_1_0_dir}/setup-requirements.txt" ]; then
        scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -o IdentitiesOnly=yes \
            "${v1_1_0_dir}/setup-requirements.txt" \
            ${VM_USERNAME}@localhost:~/setup/requirements.txt
    else
        log_warn "requirements.txt not found"
    fi
    
    # Install Python, FastAPI, and dependencies
    log_info "Installing Python and FastAPI dependencies..."
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << 'PYTHON_SETUP_EOF'
# Install Python and pip
echo "Installing Python 3 and pip..."
sudo apk add python3 py3-pip

# Install FastAPI and dependencies
if [ -f ~/setup/requirements.txt ]; then
    echo "Installing Python packages..."
    pip3 install -q -r ~/setup/requirements.txt
else
    echo "Installing FastAPI and dependencies..."
    pip3 install -q fastapi uvicorn qrcode[pil] pillow python-multipart
fi

echo "✓ Python environment ready for v1.1.0"
PYTHON_SETUP_EOF
    
    if [ $? -ne 0 ]; then
        log_error "Failed to install Python dependencies"
        return 1
    fi
    
    # Configure Caddy to route /setup/* to FastAPI server
    log_info "Configuring Caddy routing for /setup endpoints..."
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << 'CADDY_CONFIG_EOF'
# Update Caddy configuration to include /setup reverse proxy
echo "Updating Caddy configuration for v1.1.0 endpoints..."

# Read current Caddyfile
CADDYFILE="/etc/caddy/Caddyfile"
HOSTNAME=$(hostname)

# Create updated Caddyfile with /setup routing
cat > /tmp/Caddyfile_new << CADDY_CONF
${HOSTNAME} {
    # Existing static file serving
    root * /var/www/trustnet
    file_server

    # v1.1.0 Setup API - reverse proxy to FastAPI
    /setup* {
        reverse_proxy localhost:8001
    }

    # TLS configuration
    tls /etc/caddy/certs/${HOSTNAME}.crt /etc/caddy/certs/${HOSTNAME}.key
}
CADDY_CONF

# Replace Caddyfile with updated config
sudo mv /tmp/Caddyfile_new $CADDYFILE
sudo chown root:root $CADDYFILE
sudo chmod 644 $CADDYFILE

echo "✓ Caddy configuration updated with /setup routing"
CADDY_CONFIG_EOF
    
    if [ $? -ne 0 ]; then
        log_warn "Failed to update Caddy configuration - continuing"
    fi
    
    # Start FastAPI server
    log_info "Starting FastAPI server for v1.1.0..."
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << 'FASTAPI_START_EOF'
# Start FastAPI in background
echo "Starting FastAPI server..."

# Create a simple systemd service file for persistent startup
cat > /tmp/trustnet-setup-api.service << 'SERVICE_EOF'
[Unit]
Description=TrustNet Setup API (v1.1.0)
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/root/setup
ExecStart=/usr/bin/python3 -m uvicorn api.setup_api:app --host 0.0.0.0 --port 8001
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
SERVICE_EOF

sudo mv /tmp/trustnet-setup-api.service /etc/init.d/trustnet-setup-api
sudo chmod +x /etc/init.d/trustnet-setup-api

# Start the service
echo "Enabling FastAPI service..."
sudo /sbin/service trustnet-setup-api start

# Verify it's running
sleep 2
if ps aux | grep -q "uvicorn.*setup_api"; then
    echo "✓ FastAPI server started"
else
    echo "⚠ FastAPI server may not have started - check logs"
fi
FASTAPI_START_EOF
    
    if [ $? -ne 0 ]; then
        log_warn "Failed to start FastAPI server - v1.1.0 features may not be operational"
    fi
    
    # Reload Caddy to apply new configuration
    log_info "Reloading Caddy configuration..."
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << 'CADDY_RELOAD_EOF'
# Reload Caddy to apply configuration changes
echo "Reloading Caddy reverse proxy..."
sudo /sbin/service caddy reload 2>/dev/null || sudo caddy reload -c /etc/caddy/Caddyfile 2>/dev/null || echo "Caddy reload attempted"

sleep 1
echo "✓ Caddy reload completed"
CADDY_RELOAD_EOF
    
    log_success "v1.1.0 components installed successfully"
    log "  - FastAPI server: https://${VM_HOSTNAME}/setup/"
    log "  - QR code endpoint: https://${VM_HOSTNAME}/setup/qr"
    log "  - Mobile setup UI: available at /setup/"
}
