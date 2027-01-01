# TrustNet One-Liner Installer Guide (v1.1.0)

## Overview

TrustNet provides a fully automated one-liner installer that works across all versions (v1.0.0 and v1.1.0). The installer handles:

- ✅ **Automatic version selection** (v1.0.0 or v1.1.0)
- ✅ **Architecture detection** (x86_64 or ARM64/aarch64)
- ✅ **Fresh installations** (new node setup)
- ✅ **Upgrades** (from v1.0.0 to v1.1.0 while preserving data)
- ✅ **Fully automated** (no prompts when `--auto` flag used)
- ✅ **Comprehensive logging** (all output to `~/.trustnet/logs/`)

## Installation Methods

### Quick Start (Recommended - Defaults to v1.0.0)

```bash
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | bash
```

**What happens**:
- Installs v1.0.0 (production stable)
- Auto-detects system architecture
- Interactive prompts for configuration
- Takes 5-15 minutes

### Install v1.1.0 (With iOS QR Integration) - Fully Automated

```bash
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | bash -s -- --version v1.1.0 --auto
```

**What happens**:
- ✨ New: v1.1.0 with iOS QR code integration
- ✨ New: Automated first-time setup via QR code
- ✨ New: PIN-verified node connection (6 digits)
- ✨ New: Mobile-friendly setup UI
- Fully automated (no questions)
- FastAPI setup server runs during first boot
- Takes 8-20 minutes

### Install v1.0.0 - Fully Automated

```bash
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | bash -s -- --version v1.0.0 --auto
```

**What happens**:
- Same as v1.0.0 but without interactive prompts
- Useful for scripted deployments

### Upgrade from v1.0.0 to v1.1.0

```bash
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | bash -s -- --version v1.1.0 --upgrade --auto
```

**What happens**:
- ✅ Backs up existing v1.0.0 installation
- ✅ Preserves all node data (blockchain, identity, keys)
- ✅ Installs v1.1.0 on top
- ✅ Configures iOS integration
- ✅ Restarts services with new features
- Fully automated
- Takes 5-10 minutes

## Command-Line Arguments

The installer supports the following arguments (pass with `bash -s -- <args>`):

### `--version {v1.0.0|v1.1.0}`

Specify which TrustNet version to install (default: `v1.0.0`)

```bash
# Install v1.1.0 (with iOS features)
curl -fsSL ... | bash -s -- --version v1.1.0

# Install v1.0.0 (stable production)
curl -fsSL ... | bash -s -- --version v1.0.0
```

### `--auto` or `-y`

Run fully automatic (no interactive prompts)

```bash
curl -fsSL ... | bash -s -- --auto
curl -fsSL ... | bash -s -- -y
```

### `--arch {x86_64|aarch64}`

Specify CPU architecture (auto-detected by default)

```bash
# Force x86_64 (Intel/AMD)
curl -fsSL ... | bash -s -- --arch x86_64

# Force ARM64
curl -fsSL ... | bash -s -- --arch aarch64
```

### `--upgrade`

Upgrade existing installation (preserves data)

```bash
curl -fsSL ... | bash -s -- --version v1.1.0 --upgrade --auto
```

### `--fresh`

Start completely fresh (removes all existing data - be careful!)

```bash
curl -fsSL ... | bash -s -- --version v1.1.0 --fresh --auto
```

## Real-World Examples

### Example 1: Production Server with iOS Support

```bash
# Fresh v1.1.0 installation, fully automated, ARM64 server
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
  bash -s -- --version v1.1.0 --arch aarch64 --auto
```

### Example 2: Development Machine with Prompts

```bash
# v1.1.0 with interactive configuration
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
  bash -s -- --version v1.1.0
```

### Example 3: Upgrade Existing Node

```bash
# Upgrade v1.0.0 installation to v1.1.0 (auto-detect arch)
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
  bash -s -- --version v1.1.0 --upgrade --auto
```

### Example 4: Ubuntu/Debian Server Script

```bash
#!/bin/bash
set -e

# For CI/CD systems - completely automated
TRUSTNET_BRANCH=main bash -c \
  'curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
   bash -s -- --version v1.1.0 --arch x86_64 --auto'

echo "✅ TrustNet v1.1.0 installed successfully"
```

## Version Comparison

| Feature | v1.0.0 | v1.1.0 |
|---------|--------|--------|
| **Core Blockchain** | ✅ | ✅ |
| **Node APIs** | ✅ | ✅ |
| **IPv6 Only** | ✅ | ✅ |
| **Caddy Reverse Proxy** | ✅ | ✅ |
| **QR Code Discovery** | ❌ | ✨ **NEW** |
| **iOS Integration** | Manual | ✨ **Automatic** |
| **First-Time Setup UI** | Text-based | ✨ **Mobile-Friendly** |
| **PIN Verification** | ❌ | ✨ **NEW** |
| **Certificate Pinning** | ❌ | ✨ **NEW** |
| **Fully Automated** | Partial | ✅ **Complete** |

## What Gets Installed

### v1.0.0 Components
- Alpine Linux VM (45MB base)
- Cosmos SDK blockchain node
- ABCI application server
- Node-local APIs (REST, gRPC)
- Caddy reverse proxy (HTTPS)
- Identity management (secp256k1)
- Persistence layer (SQLite)

### v1.1.0 Additional Components
- FastAPI setup server (new)
- QR code generation (Python qrcode library)
- Mobile setup UI (HTML + CSS + JS)
- PIN session management
- Certificate fingerprinting
- iOS node discovery endpoints

## Installation Locations

**Main installation**: `$HOME/trustnet/`
- Core node code
- Blockchain data
- Configuration files

**Data persistence**: `$HOME/.trustnet/`
- Node identity & keys (`identity/`)
- Blockchain state (`data/`)
- Certificates (`certs/`)
- Installation logs (`logs/`)

**Versioning**: `core/versions/{version}/`
- v1.0.0: Currently supported production version
- v1.1.0: Current development version
- Each version fully self-contained

## Logging & Troubleshooting

### View Installation Logs

```bash
# Show latest installation log
tail -100f ~/.trustnet/logs/trustnet-install-*.log

# Find all installation logs
ls -lh ~/.trustnet/logs/

# Search for errors in logs
grep -i error ~/.trustnet/logs/*.log
```

### Common Issues

**Issue**: `Failed to download setup script`
- **Cause**: Network connectivity or branch doesn't exist
- **Fix**: Check internet connection, verify `--version` is valid (v1.0.0 or v1.1.0)

**Issue**: `curl: command not found`
- **Cause**: curl not installed on system
- **Fix**: Install curl: `apt-get install curl` (Ubuntu), `brew install curl` (macOS)

**Issue**: Permission denied during installation
- **Cause**: Script not executable
- **Fix**: Ensure bash is in PATH: `which bash`

**Issue**: Upgrade fails with "v1.0.0 not found"
- **Cause**: No existing v1.0.0 installation
- **Fix**: Use `--fresh` instead of `--upgrade` for new installations

## Post-Installation

### Verify Installation

```bash
# Check if node is running
docker ps | grep trustnet

# Check node status
curl -s http://localhost:26657/status | jq .

# View logs
journalctl -u trustnet -f
```

### Configure iOS App (v1.1.0)

1. **Start setup server** (automatic during first boot)
2. **Navigate to setup page**: https://your-node:1317 (or IPv6 address)
3. **Scan QR code** with iOS app
4. **Enter PIN code** (displayed on setup page)
5. **Node connection** is established automatically

### Access node services

- **REST API**: `https://node-ipv6:1317/api/v1/tx`
- **gRPC**: `grpc://node-ipv6:9090`
- **Setup UI** (v1.1.0): `https://node-ipv6:1317/setup`
- **Blockchain Explorer**: Check Caddy configuration for actual endpoint

## Advanced Configuration

### Install Specific Branch

```bash
TRUSTNET_BRANCH=develop \
  curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
  bash -s -- --version v1.1.0 --auto
```

### Preserve Node Data During Upgrade

The `--upgrade` flag automatically preserves:
- Node identity (`~/.trustnet/identity/`)
- Blockchain data (`~/.trustnet/data/`)
- Certificates (`~/.trustnet/certs/`)
- Previous installation backup at `~/.trustnet/v1.0.0.backup/`

### Rollback to Previous Version

```bash
# If upgrade fails, restore from backup
rm -rf ~/trustnet
cp -r ~/.trustnet/v1.0.0.backup/ ~/trustnet

# Or reinstall specific version
curl -fsSL https://raw.githubusercontent.com/jcgarcia/TrustNet/main/install.sh | \
  bash -s -- --version v1.0.0 --auto
```

## FAQ

**Q: Can I upgrade from v1.0.0 to v1.1.0 without losing data?**
A: Yes! Use `--upgrade` flag. All blockchain data, identity, and keys are preserved.

**Q: What if installation hangs or fails?**
A: Check logs: `tail -100 ~/.trustnet/logs/trustnet-install-*.log`. The installation can be safely retried.

**Q: Do I need to answer questions during installation?**
A: Not if you use `--auto` flag. Without it, you'll be prompted for some configuration options.

**Q: Which version should I use?**
A: **v1.0.0** for stable production. **v1.1.0** for new deployments or if you need iOS integration.

**Q: Can I run both v1.0.0 and v1.1.0?**
A: No, only one version can run at a time in `~/trustnet/`. But previous versions are archived.

**Q: How do I uninstall TrustNet?**
A: Remove installation: `rm -rf ~/trustnet ~/.trustnet/logs/`. Data in `~/.trustnet/` is preserved for future restoration.

## Support & Debugging

For detailed information about each version:
- **v1.0.0 docs**: `core/versions/v1.0.0/MANIFEST.md`
- **v1.1.0 docs**: `core/versions/v1.1.0/DEPLOYMENT_GUIDE.md`
- **iOS Integration**: `ios/QRCODE_NODE_DISCOVERY.md`
- **Version Tracker**: `core/docs/VM_VERSIONS.md`

For bug reports or questions:
- Check `~/.trustnet/logs/` for error details
- Review documentation above
- Open issue on GitHub: https://github.com/jcgarcia/TrustNet/issues

---

**Last Updated**: December 2025  
**Installer Version**: 1.1.0  
**Supported Versions**: v1.0.0 (legacy), v1.1.0 (current)
