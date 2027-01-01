# TrustNet Project AI Assistant Instructions

## Project Overview

TrustNet is a decentralized trust network platform built on blockchain technology. Security is a core pillar alongside decentralization, performance, and user experience.

**Project Repository**: `trustnet-wip/` (WIP development branch)  
**Key Technologies**: Go (backend), Node.js (frontend), Solana blockchain, Docker, Kubernetes

## Security-First Development

Security assessments, threat modeling, and vulnerability analysis are integral to TrustNet development. This project integrates extensive cybersecurity assessment skills to support:

- **Smart Contract Security**: Analyzing Ethereum/Solana smart contracts for vulnerabilities
- **Infrastructure Security**: Docker, Kubernetes, network security assessments
- **Cryptographic Implementation**: TLS, key management, encryption validation
- **API Security**: Testing endpoints for injection, authorization, and data exposure
- **Threat Modeling**: MITRE ATT&CK framework analysis, risk assessment
- **Incident Response**: Security incident detection and containment procedures

## Available Security Skills

The project includes 300+ cybersecurity skills in `.skills/` directory organized by domain. See detailed documentation in `operations/SECURITY_SKILLS_QUICK_START.md` for examples and usage patterns.

### Quick Reference by Domain

**Smart Contract Security**:
- `analyzing-ethereum-smart-contract-vulnerabilities/` - Find contract bugs
- `exploiting-vulnerabilities-with-metasploit-framework/` - Exploitation testing

**Infrastructure & Cloud**:
- `hardening-docker-containers-for-production/` - Container hardening
- `hardening-kubernetes-pod-security-standards/` - K8s security
- `auditing-kubernetes-cluster-rbac/` - RBAC configuration review

**Network & API Security**:
- `analyzing-network-traffic-with-wireshark/` - Network analysis
- `conducting-api-security-testing/` - API penetration testing
- `testing-for-broken-object-level-authorization/` - API authorization testing

**Cryptography & TLS**:
- `configuring-tls-1-3-for-secure-communications/` - TLS hardening
- `ssl-tls-security-assessment/` - Certificate and TLS validation

**Threat Modeling & OSINT**:
- `threat-modeling-with-mitre-attack/` - MITRE framework analysis
- `collecting-open-source-intelligence/` - OSINT gathering

## How to Use Security Skills

### When Working on Security Features

1. **Describe what you're securing**: "I need to audit the smart contract for vulnerabilities"
2. **AI will automatically load relevant skills**: The agent detects security context and suggests applicable skills
3. **Reference specific skills**: Use format: `Use skill: trustnet-security`

For detailed examples and usage patterns, see: **`operations/SECURITY_SKILLS_QUICK_START.md`**

### Example Workflows

**Smart Contract Audit**:
```
"Audit the TrustCoin smart contract for reentrancy vulnerabilities"
→ Agent loads: analyzing-ethereum-smart-contract-vulnerabilities
→ Follows SKILL.md guidance for contract analysis
```

**Docker Security Hardening**:
```
"Harden the docker-entrypoint.sh following production best practices"
→ Agent loads: hardening-docker-containers-for-production
→ Applies container security patterns
```

**API Authorization Testing**:
```
"Test the /api/user/:id endpoint for IDOR vulnerabilities"
→ Agent loads: exploiting-idor-vulnerabilities
→ Provides exploitation methodology and mitigations
```

## Accessing Skills Directly

If automatic skill loading doesn't trigger, you can explicitly reference skills:

1. **List available skills**: "Show me security skills for [domain]"
2. **Use the main gateway skill**: `Use skill: trustnet-security` (routes to all 300+ skills)
3. **Domain-based requests**: "I need help with API security" (agent infers relevant skills)

For complete documentation on settings up and using skills, see: **`operations/SECURITY_SKILLS_INTEGRATION.md`**

## Directory Structure

```
trustnet-wip/
├── .github/
│   ├── instructions/
│   │   └── security-assessment.instructions.md  # Security-focused analysis
│   └── skills/
│       └── trustnet-security/
│           └── SKILL.md  # Gateway to security skills
├── .skills/              # Cybersecurity skills (300+ domains)
├── api/                  # Smart contract & backend APIs
├── core/                 # Core blockchain logic
├── frontend/             # Web UI
└── ...
```

## Security Review Checklist

Before committing security-critical code:

- [ ] API endpoints tested for OWASP Top 10 vulnerabilities
- [ ] Smart contracts analyzed for reentrancy and access control issues
- [ ] Docker images scanned for vulnerabilities
- [ ] Kubernetes manifests audited for RBAC/network policies
- [ ] TLS/cryptography implementation verified
- [ ] Threat model updated for new features
- [ ] Security incident response procedures documented

## When NOT to Use AI for Security

⚠️ **Critical Security Decisions**:
- Do NOT rely solely on AI for production security architecture
- Always have human security review for: key generation, secret storage, threat models
- Conduct independent penetration testing before public deployments
- Follow OWASP and NIST guidelines as authoritative sources

## Referencing Skills in Code Comments

When you add security-critical code, reference the relevant skill:

```go
// Security: TLS 1.3 configuration
// Refer: configuring-tls-1-3-for-secure-communications
func setupSecureServer() { ... }

// Smart contract analysis:
// Refer: analyzing-ethereum-smart-contract-vulnerabilities
// Risk: Reentrancy in token transfer
```

## Additional Resources

**Project Documentation**:
- **Quick Start Guide**: `operations/SECURITY_SKILLS_QUICK_START.md` - Get started with security skills
- **Architecture & Design**: `operations/SECURITY_SKILLS_INTEGRATION.md` - Technical details
- **Setup & Maintenance**: `operations/SECURITY_SKILLS_SETUP_MAINTENANCE.md` - Adding new skills
- **Quick Reference**: `operations/SECURITY_SKILLS_QUICK_REFERENCE.md` - Print/bookmark cheat sheet
- **Documentation Index**: `operations/SECURITY_SKILLS_INDEX.md` - Find the right guide
- **Threat Model**: `SECURITY_ARCHITECTURE.md` - Security threats and risk assessment

**External Security References**:
- **MITRE ATT&CK**: https://attack.mitre.org/ (threat framework)
- **OWASP Top 10**: https://owasp.org/www-project-top-ten/ (web app vulnerabilities)
- **CWE/CVSS**: https://cwe.mitre.org/ (vulnerability database)

---

**Last Updated**: March 16, 2026  
**Maintained By**: Security review team  
**Questions?**: Refer to `.github/instructions/security-assessment.instructions.md`
