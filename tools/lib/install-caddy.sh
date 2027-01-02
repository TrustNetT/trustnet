#!/bin/bash
# install-caddy.sh - Install Caddy reverse proxy on Factory VM
# Part of Phase 3.5 modular architecture

# Prevent direct execution
if [ "${BASH_SOURCE[0]}" -ef "$0" ]; then
    echo "Error: This script should be sourced, not executed directly"
    exit 1
fi

install_caddy_via_ssh() {
    log_info "Installing Caddy reverse proxy via SSH..."
    
    # Create Caddyfile content - Explicit TLS binding for each domain
    # - trustnet.local → Web UI (file server)
    # - rpc.trustnet.local → RPC endpoint (reverse proxy to :26657)
    # - p2p.trustnet.local → P2P endpoint (reverse proxy to :26656)
    # - api.trustnet.local → REST API endpoint (reverse proxy to :1317)
    # Each domain has explicit TLS binding to avoid certificate warnings
    cat > /tmp/Caddyfile << CADDY_EOF
# Web UI - base domain with explicit certificate binding
${VM_HOSTNAME}:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    root * /var/www/trustnet
    file_server
}

# RPC endpoint - reverse proxy with explicit certificate binding
rpc.${VM_HOSTNAME}:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    @rpc path /status /block* /abci_info /validators
    reverse_proxy @rpc http://127.0.0.1:26657
    handle {
        root * /var/www/trustnet
        try_files /rpc.html
        file_server
    }
}

# P2P endpoint - reverse proxy with explicit certificate binding
p2p.${VM_HOSTNAME}:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    reverse_proxy http://127.0.0.1:26656
}

# REST API endpoint - reverse proxy with explicit certificate binding
api.${VM_HOSTNAME}:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    @api path /cosmos/*
    reverse_proxy @api http://127.0.0.1:1317
    handle {
        root * /var/www/trustnet
        try_files /api.html
        file_server
    }
}

# Module Manager - module catalog and lifecycle API
modules.${VM_HOSTNAME}:443 {
    tls /etc/caddy/certs/wildcard.crt /etc/caddy/certs/wildcard.key
    handle /api/v1/modules* {
        reverse_proxy http://127.0.0.1:8090
    }

    handle {
        root * /var/www/trustnet-modules
        file_server
    }
}

# HTTP redirects to HTTPS
http://${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}

http://rpc.${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}

http://p2p.${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}

http://api.${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}

http://modules.${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}

http://reg.${VM_HOSTNAME} {
    redir https://{host}{uri} permanent
}
CADDY_EOF
    
    # Install Caddy
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << EOF
echo "Enabling Alpine community repository..."
echo "http://dl-cdn.alpinelinux.org/alpine/v3.22/community" | sudo tee -a /etc/apk/repositories
sudo apk update

echo "Installing Caddy..."
sudo apk add caddy python3

echo "Creating Caddy configuration and certificate directories..."
sudo mkdir -p /etc/caddy
sudo mkdir -p /etc/caddy/certs

echo "Generating 365-day wildcard self-signed certificate for *.${VM_HOSTNAME}..."
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/caddy/certs/wildcard.key \
    -out /etc/caddy/certs/wildcard.crt \
    -subj '/CN=*.${VM_HOSTNAME}' \
    -addext 'subjectAltName=DNS:*.${VM_HOSTNAME},DNS:${VM_HOSTNAME}'

# Set ownership to caddy user for permission access
sudo chown -R caddy:caddy /etc/caddy/certs
sudo chmod 644 /etc/caddy/certs/wildcard.crt
sudo chmod 640 /etc/caddy/certs/wildcard.key
EOF
    
    # Copy Caddyfile
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        /tmp/Caddyfile ${VM_USERNAME}@localhost:/tmp/

    # Install TrustNet Node web interfaces
    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        "$PROJECT_ROOT/tools/caddy-pages/node.html" \
        "$PROJECT_ROOT/tools/caddy-pages/rpc-status.html" \
        "$PROJECT_ROOT/tools/caddy-pages/api-status.html" \
        "$PROJECT_ROOT/tools/caddy-pages/modules.html" \
        ${VM_USERNAME}@localhost:/tmp/

    scp -i "$VM_SSH_PRIVATE_KEY" -P "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        "$PROJECT_ROOT/tools/module-manager/modules_api.py" \
        "$PROJECT_ROOT/tools/module-manager/trustnet-modules" \
        ${VM_USERNAME}@localhost:/tmp/
    
    # Configure and start Caddy
    ssh -i "$VM_SSH_PRIVATE_KEY" -p "$VM_SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o IdentitiesOnly=yes \
        -o ConnectTimeout=60 -o ServerAliveInterval=30 \
        ${VM_USERNAME}@localhost << EOF
# Configure VM's /etc/hosts with subdomains
echo "Configuring VM hostname resolution..."
if ! grep -q "rpc.${VM_HOSTNAME}" /etc/hosts; then
    echo "::1 ${VM_HOSTNAME} rpc.${VM_HOSTNAME} p2p.${VM_HOSTNAME} api.${VM_HOSTNAME} modules.${VM_HOSTNAME}" | sudo tee -a /etc/hosts > /dev/null
fi

# Also add IPv4 loopback for compatibility
if ! grep -q "127.0.0.1.*${VM_HOSTNAME}" /etc/hosts; then
    echo "127.0.0.1 ${VM_HOSTNAME} rpc.${VM_HOSTNAME} p2p.${VM_HOSTNAME} api.${VM_HOSTNAME} modules.${VM_HOSTNAME}" | sudo tee -a /etc/hosts > /dev/null
fi

sudo mv /tmp/Caddyfile /etc/caddy/Caddyfile
sudo chown root:root /etc/caddy/Caddyfile
sudo chmod 644 /etc/caddy/Caddyfile

sudo mkdir -p /var/www/trustnet /var/www/trustnet-modules /opt/trustnet/modules /var/lib/trustnet/modules
sudo cp /tmp/node.html /var/www/trustnet/index.html
sudo cp /tmp/rpc-status.html /var/www/trustnet/rpc.html
sudo cp /tmp/api-status.html /var/www/trustnet/api.html
sudo cp /tmp/modules.html /var/www/trustnet-modules/index.html
sudo cp /tmp/modules_api.py /opt/trustnet/modules/modules_api.py
sudo cp /tmp/trustnet-modules /etc/init.d/trustnet-modules
sudo chmod 755 /opt/trustnet/modules/modules_api.py /etc/init.d/trustnet-modules

# Start Module Manager
sudo rc-update add trustnet-modules default
sudo rc-service trustnet-modules start

# Enable Caddy to start on boot
sudo rc-update add caddy default

# Start Caddy service
sudo rc-service caddy start

echo "✓ Caddy installed, configured, and started"
EOF
    
    rm -f /tmp/Caddyfile
    
    if [ $? -eq 0 ]; then
        log_success "✓ Caddy installed, configured, and started"
    else
        log_error "Caddy installation failed"
        return 1
    fi
}

# Export functions
export -f install_caddy_via_ssh
