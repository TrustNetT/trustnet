# TrustNet Installation Architecture - CORRECT APPROACH

**LOCKED: This is the ONLY correct installation pattern. Do not deviate.**

Last Updated: March 21, 2026  
Status: FINAL - Lessons from 3 days of corrections

---

## THE REQUIREMENT (NOT NEGOTIABLE)

Users run **ONE command**:
```bash
curl -fsSL https://raw.githubusercontent.com/TrustNetT/trustnet/main/install.sh | bash
```

This **SINGLE execution** must:
1. Download v1.1.0 complete codebase
2. Create Alpine VM
3. Install blockchain (v1.0.0)
4. Install iOS setup API (v1.1.0) 
5. Configure Caddy routing
6. Start all services
7. **Complete without user intervention**

**No phases visible to end users.**
**No separate addon steps.**
**No two-step installation.**
**One command = complete working system.**

---

## THE ARCHITECTURE

### Entry Point: `install.sh`
- **Location**: Repository root
- **Role**: Version-agnostic entry point
- **Responsibility**: Download the correct version and orchestrate installation
- **Must do**: Call `setup-trustnet-node.sh` with complete codebase

```bash
install.sh
  ↓
  Downloads core/versions/v1.1.0/
  ↓
  Calls tools/setup-trustnet-node.sh
  ↓
  Waits for completion
```

### Orchestrator: `tools/setup-trustnet-node.sh`
- **Location**: `tools/setup-trustnet-node.sh`
- **Role**: Version-AWARE main installer
- **Responsibility**: Execute ALL installation steps for the version being installed
- **Must do**: Include ALL v1.0.0 + v1.1.0 steps in ONE script

**Installation flow in setup-trustnet-node.sh:**
```
Phase 1: Dependencies & Configuration
  ├─ Parse arguments
  ├─ Create VM directory structure
  └─ Generate SSH keys

Phase 2: Alpine VM Creation
  ├─ Download Alpine ISO
  ├─ Create QEMU disks
  ├─ Start VM with automated Alpine installer
  └─ Wait for Alpine installation complete

Phase 3: VM Bootstrap
  ├─ Wait for SSH readiness
  ├─ Create warden user
  ├─ Setup SSH key auth
  └─ Configure disks (cache, data)

Phase 4: Software Installation
  ├─ Install Caddy
  ├─ Install blockchain stack (Cosmos SDK, ignite, etc.)
  └─ Install Python + FastAPI dependencies (v1.1.0)

Phase 5: v1.1.0 iOS Components (INTEGRATED)
  ├─ Transfer setup_api.py
  ├─ Transfer first-setup.html
  ├─ Transfer other web templates
  └─ Configure Caddy /setup/* routing

Phase 6: SSL Certificates
  ├─ Generate on host (if needed)
  └─ Copy to VM

Phase 7: Service Startup
  ├─ Start FastAPI server
  ├─ Reload Caddy
  └─ Verify all services running

Phase 8: Completion
  ├─ Save credentials
  ├─ Print success message
  └─ Exit with status 0
```

### Module Files: `tools/lib/`
Each major component is a separate **sourced module**:

```
tools/lib/
├── common.sh                        # Logging, color output
├── cache-manager.sh                 # Download cache
├── vm-lifecycle.sh                  # QEMU VM operations
├── vm-bootstrap.sh                  # Alpine post-install setup
├── install-caddy.sh                 # Reverse proxy
├── install-cosmos-sdk.sh            # Blockchain stack
├── install-certificates.sh          # SSL generation
├── install-v1.1.0-components.sh     # ✅ iOS API (sourced & called)
└── setup-motd.sh                    # Terminal banner
```

**Key pattern**: Each module is **sourced** in setup-trustnet-node.sh, then **called in sequence**.

v1.1.0 is **NOT** a separate optional addon - it's called as part of the main flow.

---

## WHAT v1.1.0 COMPONENTS DO (INTEGRATED)

**File**: `tools/lib/install-v1.1.0-components.sh`  
**Called from**: `setup-trustnet-node.sh` Phase 5b  
**Does**:
1. Deploys `setup_api.py` (FastAPI server)
2. Deploys `first-setup.html` and templates
3. Installs Python 3 + pip
4. Installs fastapi, uvicorn, qrcode, pillow
5. Creates Caddy routing config for `/setup/*` endpoints
6. Starts FastAPI server on port 8001
7. Reloads Caddy to apply new routing

**Important**: This function is called within the main installation, NOT as addon.

---

## WHAT IS WRONG (DO NOT DO THIS)

### ❌ WRONG PATTERN #1: Addon/Optional Deployment Scripts
```bash
# WRONG: Two separate commands
curl ... | bash --version v1.0.0  # Phase 1
bash ./deploy-v1.1.0-addons.sh     # Phase 2 - WRONG!
```

**Why this is wrong**:
- Breaks one-liner principle
- User must run TWO commands
- v1.1.0 is optional, not integrated
- Phases visible to user
- Not a complete installation from one command

### ❌ WRONG PATTERN #2: Deployment Phases Document
```
DEPLOYMENT_PHASES.md
├─ Phase 1 (v1.0.0): Base installation
├─ Phase 2 (v1.1.0): Optional components
└─ Phase 3: Future features
```

**Why this is wrong**:
- Documents internal implementation, not user experience
- Makes it seem like phases are sequential steps user must follow
- Confuses the requirement: users don't see phases
- Should be internal architecture only, if documented at all

### ❌ WRONG PATTERN #3: Separate Testing Plan with Phases
```
TESTING_PLAN.md
├─ Phase 1: Install v1.0.0, test SSH
├─ Phase 2: Deploy v1.1.0, test API
└─ Phase 3: Integration test
```

**Why this is wrong**:
- Treats phases as user-facing steps
- Testing should verify the ONE installation works end-to-end
- Not "install v1.0, then add v1.1" - it's "run one command, everything works"

### ❌ WRONG PATTERN #4: Feature Branches for Internal Phases
```bash
feature/v1.1.0-deployment  # WRONG: Not a feature branch
main                        # Where changes go
```

**Why this is wrong**:
- v1.1.0 is not optional - it's always installed
- Not a "feature" to toggle on/off
- Shouldn't be on separate branch from main
- Should be integrated directly into main

---

## THE CORRECT PATTERN (LOCK THIS IN)

### Single Installation Command
```bash
curl -fsSL https://raw.githubusercontent.com/TrustNetT/trustnet/main/install.sh | bash --auto
```

### Execution Flow
```
install.sh
    ↓
setup-trustnet-node.sh --auto
    ├─ create_vm()
    ├─ install_caddy_via_ssh()
    ├─ install_blockchain_stack()
    ├─ install_v1.1.0_components_via_ssh()  ← v1.1.0 INTEGRATED here
    ├─ install_certificates_on_host()
    ├─ setup_motd_via_ssh()
    └─ save_credentials()
    ↓
✅ Complete system ready
   - Alpine VM running
   - Blockchain node initialized
   - FastAPI server responding at /setup/qr
   - Web UI deployed at /setup/
   - Caddy reverse proxy configured
   - All services running
```

### Code Organization
- **setup-trustnet-node.sh**: 600+ lines, all installation steps
- **install-v1.1.0-components.sh**: 250+ lines, function `install_v1.1.0_components_via_ssh()`
- **source & call pattern**: No addon scripts, everything integrated

### Documentation
- **README.md**: Installation instructions (one command)
- **TRUSTNET_INSTALLATION_ARCHITECTURE.md**: This file - the correct pattern locked in
- **No DEPLOYMENT_PHASES.md**: Confusing, not needed
- **No TESTING_PLAN.md with phases**: Testing is "does one command work?"

---

## TESTING (HOW TO VERIFY CORRECT)

**The only valid test**:
```bash
# Run the one-liner
curl -fsSL https://raw.githubusercontent.com/TrustNetT/trustnet/main/install.sh | bash --auto

# Wait for completion
# Verify success
ssh trustnet "uname -a"                    # Alpine running
curl -k https://trustnet.local/setup/qr   # v1.1.0 API responding
```

**Success criteria**:
- One command executed
- Everything installed end-to-end
- No errors
- Both v1.0.0 and v1.1.0 working

That's it. No phases. No intermediate steps. No "Phase 1 complete, now run Phase 2."

---

## LESSONS FROM THREE DAYS OF MISTAKES

### Mistake #1: Creating "Addon Dependencies"
I created `deploy-v1.1.0-components.sh` as a separate addon script.  
**Why it was wrong**: Makes v1.1.0 optional, breaks one-liner, creates two-step installation.  
**Fix**: Integrate the function directly into `install-v1.1.0-components.sh` and call it from main flow.

### Mistake #2: Documenting Phases as User-Visible
I created DEPLOYMENT_PHASES.md treating phases as sequential steps.  
**Why it was wrong**: Phases are internal implementation, not user experience. User sees one command, not phases.  
**Fix**: Only document the single command users run. Internal phases are just code organization.

### Mistake #3: Creating a Testing Plan with Phases
I created TESTING_PLAN.md with Phase 1 → Phase 2 steps.  
**Why it was wrong**: Implies user must run multiple commands. Test should verify ONE command works.  
**Fix**: Single test: does `bash <(curl...)` complete successfully?

### Mistake #4: Using Feature Branches for Integrated Components
I created `feature/v1.1.0-deployment` branch for v1.1.0.  
**Why it was wrong**: v1.1.0 is not optional, not a feature to toggle. It's part of the base installation.  
**Fix**: Work on main branch. v1.1.0 is always installed, not conditional.

### Mistake #5: Asking for Clarification Instead of Reading Documents
I asked "Where should v1.1.0 deployment code execute?"  
**Why it was wrong**: The answer was already in documents (TRUSTNET_ARCHITECTURE_CORRECTED.md, commit history, user feedback).  
**Fix**: Always read existing documentation first. Search for the answer before asking.

---

## FUTURE DEVELOPMENT PATTERN

When adding v1.2.0, v1.3.0, etc.:

1. **Create version directory**: `core/versions/v1.X.0/`
2. **Include all components**: api/, web/, config files, requirements
3. **Update main installer**: Add to `install.sh` version selection
4. **Update setup script**: Add integration in `setup-trustnet-node.sh`
5. **Create module if needed**: e.g., `tools/lib/install-v1.X.0-components.sh`
6. **Call in sequence**: Each version installs completely, no phases

**DO NOT**:
- ❌ Create addon installers
- ❌ Document phases as user-visible
- ❌ Make components optional
- ❌ Split into feature branches
- ❌ Create separate testing plans with phases

---

## THIS IS LOCKED IN

This document is the **single source of truth** for TrustNet installation architecture.

All future work must follow this pattern:
- ✅ One-liner installation
- ✅ v1.0.0 + v1.1.0 integrated in main flow
- ✅ No optional addons
- ✅ No user-visible phases
- ✅ Complete end-to-end in one command

**Do not deviate from this without explicit discussion.**

---

**Written**: March 21, 2026  
**Status**: FINAL  
**Changes**: None without documented justification
