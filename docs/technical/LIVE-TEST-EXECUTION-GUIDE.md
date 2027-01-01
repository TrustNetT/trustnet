# TrustNet v1.1.0 Live Installation Test - Execution Guide

**Date**: March 20, 2026  
**Purpose**: Verify one-liner installer works on production system  
**Status**: Ready for execution

---

## 🚀 Quick Start

Run the live test:

```bash
cd /home/jcgarcia/GitProjects/TrustNet/trustnet-wip
chmod +x live-test-v1.1.0-installation.sh
bash live-test-v1.1.0-installation.sh
```

---

## ✅ Pre-Flight Checklist

Before starting the live test, verify:

### System Requirements
- [ ] **Network**: GitHub accessible (try: `ping github.com`)
- [ ] **KVM/Virtualization**: Available for VM creation
- [ ] **Memory**: At least 4GB free RAM
- [ ] **Disk**: At least 10GB free space
- [ ] **SSH**: SSH keys configured for VM access
- [ ] **Privileges**: Can run `virsh` commands (may need sudo)

### Development Environment
- [ ] Git repository clean (no critical uncommitted changes)
- [ ] Latest TrustNet code pulled
- [ ] Current directory: `/home/jcgarcia/GitProjects/TrustNet/trustnet-wip`
- [ ] No existing TrustNet VMs running (or backup first)

### GitHub Access
- [ ] Can access raw.githubusercontent.com
- [ ] TrustNetT/trustnet repository accessible
- [ ] Main branch has latest code

---

## 📋 Test Phases

### Phase 1: Pre-Flight Checks (Automated)
✅ Network connectivity to GitHub  
✅ System resources (memory, disk)  
✅ Required commands available (curl, bash, ssh, virsh)

### Phase 2: Download Installer (Automated)
✅ Fetch install.sh from GitHub  
✅ Verify script syntax  
✅ Check file integrity

### Phase 3: Execute Installation (Live)
⚠️ **INTERACTIVE** - Requires your approval to proceed  
✅ Run one-liner installer  
✅ Monitor progress with real-time output

### Phase 4: Post-Installation Verification (Automated)
✅ Check installation logs  
✅ Verify v1.0.0 components  
✅ Verify v1.1.0 components  
✅ Check VM status

### Phase 5: API Testing (Automated)
✅ Test Setup API health endpoint  
✅ Test QR code generation endpoint  
✅ Test PIN verification endpoint

### Phase 6: Report Generation (Automated)
✅ Create detailed test report  
✅ Summary of all verifications  
✅ Logs saved to test directory

---

## 🎯 Expected Results

### Successful Installation Should Show:
```
✅ Pre-flight checks PASS
✅ install.sh downloaded successfully
✅ Installation executed (you'll see real-time output)
✅ v1.0.0 components deployed
✅ v1.1.0 components deployed
✅ Setup API responding
✅ Test report generated
```

### Installation Duration
- **Expected**: 10-15 minutes
- **VM creation**: ~5 min
- **Base installation**: ~3 min
- **v1.1.0 deployment**: ~2 min
- **Service startup**: ~1 min

---

## 🧪 What Gets Tested

### Command Execution
```bash
bash live-test-v1.1.0-installation.sh
```

### Script does:
1. **Pre-flight checks**
   - Network connectivity (ping github.com)
   - Memory and disk availability
   - Required commands installed
   - KVM/virsh availability

2. **Download installer**
   - Fetch install.sh from GitHub
   - Verify syntax with `bash -n`
   - Confirm file not empty

3. **Execute installation**
   - Downloads all installation scripts
   - Runs setup-trustnet-node.sh
   - Deploys v1.1.0 components
   - Configures services
   - Starts Setup API

4. **Verify installation**
   - Check installation logs
   - Verify v1.0.0 VM created
   - Verify v1.1.0 files deployed
   - Check services running
   - Test API endpoints

5. **Generate report**
   - Create test results log
   - Summary of all checks
   - Performance metrics

---

## 📊 Output Locations

After test completes, check:

| Item | Location |
|------|----------|
| **Test Directory** | `/tmp/trustnet-live-test-YYYYMMDD-HHMMSS/` |
| **Installation Log** | `/tmp/trustnet-live-test-.../install.log` |
| **Test Results** | `/tmp/trustnet-live-test-.../test-results.log` |
| **Installation Logs** | `~/.trustnet/logs/install-*.log` |
| **VM Disk** | `~/vms/trustnet/disk/` |
| **v1.1.0 Files** | `~/.vms/trustnet/api/`, `~/.vms/trustnet/web/` |

---

## 🔍 Monitoring During Installation

The test script shows real-time output. Watch for:

### Good Signs (Installation Progressing)
```
[TEST] Starting installation...
[PASS] Scripts downloaded
[PASS] Base setup completed
[PASS] v1.1.0 components deployed
[INFO] Services starting
✅ Installation completed
```

### Warning Signs (Investigation Needed)
```
❌ GitHub unreachable
❌ Insufficient disk space
❌ Installation script syntax error
⚠️ Setup API not responding
```

---

## ✅ Post-Test Verification

After successful installation, manually verify:

### 1. SSH into VM
```bash
ssh -p 2223 warden@trustnet.local
```

### 2. Check services
```bash
systemctl status trustnet           # v1.0.0 node
systemctl status trustnet-setup     # v1.1.0 setup API
```

### 3. Check logs
```bash
journalctl -u trustnet-setup -n 20
```

### 4. Test endpoints
```bash
curl http://localhost:8001/api/health          # Health check
curl http://localhost:8001/api/setup/qr-code   # QR code generation
```

### 5. Access setup UI
```bash
curl https://trustnet.local/setup  # Setup UI
```

---

## 🚨 Troubleshooting

### Installation Fails with Network Error
**Problem**: GitHub unreachable  
**Solution**: Check internet connection, verify GitHub accessible

### Installation Fails with Disk Error
**Problem**: Insufficient space  
**Solution**: Free up disk space (at least 10GB needed) or use different drive

### Setup API Not Responding
**Problem**: Port 8001 not accessible  
**Solution**: Wait 30 seconds for VM to boot, check firewall rules

### VM Creation Fails
**Problem**: virsh commands fail  
**Solution**: Check KVM installed, may need to run with sudo

---

## 📈 Success Criteria

Installation is **PRODUCTION READY** when:

- ✅ All pre-flight checks pass
- ✅ Script downloads successfully
- ✅ Installation completes with exit code 0
- ✅ v1.0.0 components deployed to ~/vms/trustnet/
- ✅ v1.1.0 files deployed to ~/.vms/trustnet/
- ✅ Services running and responding
- ✅ API endpoints accessible
- ✅ Test report generated

---

## 🎊 Next Steps After Successful Test

1. **Commit Changes**
   ```bash
   git add -A
   git commit -m "v1.1.0: One-liner installer tested and verified - production ready"
   git push
   ```

2. **Publish to Public Repo**
   ```bash
   ./publish-TrustNet
   ```

3. **Document Release**
   - Update README with installation command
   - Create release notes
   - Notify users

4. **Monitor Production**
   - Track installation success rate
   - Collect user feedback
   - Monitor for issues

---

## ⏱️ Test Schedule

**Estimate**: 20-30 minutes total
- Pre-flight checks: 1-2 min
- Download: 1-2 min  
- Installation: 10-15 min
- Verification: 2-3 min
- Reporting: 1 min

---

## 📞 Support

If test fails:
1. Check the test log: `/tmp/trustnet-live-test-*/install.log`
2. Review installation logs: `~/.trustnet/logs/`
3. Check test results: `/tmp/trustnet-live-test-*/test-results.log`
4. Look for specific error messages
5. Consult troubleshooting guide above

---

**Ready to run?** Execute:
```bash
chmod +x live-test-v1.1.0-installation.sh && bash live-test-v1.1.0-installation.sh
```

**Status**: ✅ Ready for live testing
