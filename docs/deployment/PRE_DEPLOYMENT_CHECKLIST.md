# ✅ Pre-Deployment Checklist - TrustNetID Website

**Status**: Ready to Deploy  
**Target**: https://trustnetid.app  
**Timeline**: ~30 minutes total

---

## 🔐 CREDENTIALS & ACCESS (DO THIS FIRST)

### AWS Access Configuration
- [ ] AWS Access Key ID obtained (from AWS Console → IAM → Users)
- [ ] AWS Secret Access Key obtained (saved securely)
- [ ] Default region confirmed as `eu-west-2`
- [ ] AWS credentials configured locally:
  ```bash
  aws configure
  # OR export as environment variables
  # OR using AWS SSO
  # OR IAM role already active
  ```

### Credential Verification
```bash
# Test AWS access (must show valid user/account)
aws sts get-caller-identity

# Expected output:
# {
#     "UserId": "AIDAI...",
#     "Account": "233245301865",
#     "Arn": "arn:aws:iam::233245301865:user/..."
# }
```

### Permission Verification
- [ ] S3 permissions: `aws s3 ls` returns buckets
- [ ] CloudFront permissions: `aws cloudfront list-distributions` works
- [ ] Route53 permissions: `aws route53 list-hosted-zones` works
- [ ] ACM permissions: `aws acm list-certificates` works

**⚠️ STOP HERE IF CREDENTIALS NOT WORKING** - Don't proceed until this section passes ✅

---

## ✅ DEVELOPMENT ENVIRONMENT

### Tools Installed
- [ ] AWS CLI: `aws --version` shows v2.0+
  ```bash
  aws --version
  # aws-cli/2.31.18 Python/3.13.7
  ```

- [ ] Terraform: `terraform version` shows v1.0+
  ```bash
  terraform version
  # Terraform v1.16.1 on linux_amd64
  ```

- [ ] Node.js: `node --version` shows v20+
  ```bash
  node --version
  # v20.x.x
  ```

- [ ] pnpm: `pnpm --version` shows v10.18+
  ```bash
  pnpm --version
  # 10.18.3+
  ```

### Environment Setup
- [ ] Working directory: `/home/jcgarcia/GitProjects/TrustNet/trustnet-wip/`
- [ ] Git status clean: `git status` shows no uncommitted changes
- [ ] Website built: `ls dist/index.html` shows file exists
- [ ] Terraform initialized: Ready for `terraform init`

---

## ✅ WEBSITE BUILD VERIFICATION

### Build Artifacts Present
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web
```

- [ ] Homepage: `dist/index.html` exists
- [ ] About page: `dist/about/index.html` exists
- [ ] Contact page: `dist/contact/index.html` exists
- [ ] Download page: `dist/download/index.html` exists
- [ ] Help page: `dist/help/index.html` exists
- [ ] Privacy page: `dist/privacy/index.html` exists
- [ ] Terms page: `dist/terms/index.html` exists
- [ ] Assets folder: `dist/_astro/` exists with CSS/JS

### Build Size Verification
```bash
du -sh dist/
# Expected: ~180 KB

ls -1 dist/*/index.html | wc -l
# Expected: 7 (all pages)
```

- [ ] Total size: ~180 KB (acceptable)
- [ ] Page count: 7 pages present

---

## ✅ TERRAFORM CONFIGURATION

### Configuration Files Present
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app
```

- [ ] `main.tf` exists (resource definitions)
- [ ] `variables.tf` exists (variable definitions)
- [ ] `terraform.tfvars` exists (production values)

### Configuration Verification
```bash
# Check domain configuration
grep "app_domain" terraform.tfvars
# Expected: trustnetid.app

# Check AWS region
grep "aws_region" terraform.tfvars
# Expected: eu-west-2

# Check Route53 Zone ID
grep "app_zone_id" terraform.tfvars
# Expected: Z03647803DCDYW2KGGD40

# Check AWS Account
grep "dns_account_id" terraform.tfvars
# Expected: 233245301865
```

- [ ] Domain: `trustnetid.app`
- [ ] Region: `eu-west-2`
- [ ] Zone ID: `Z03647803DCDYW2KGGD40`
- [ ] Account ID: `233245301865`
- [ ] All values match production setup

---

## ✅ AWS PREREQUISITES

### Route53 Hosted Zone
```bash
aws route53 list-hosted-zones
# Should show Zone ID: Z03647803DCDYW2KGGD40
```

- [ ] Hosted zone exists: `Z03647803DCDYW2KGGD40`
- [ ] Zone name: `trustnetid.app`
- [ ] Nameservers configured at domain registrar (if needed)

### Domain Registration
```bash
# Check domain status (varies by registrar)
# Visit: https://your-registrar.com
```

- [ ] Domain purchased: `trustnetid.app`
- [ ] Domain active and registered
- [ ] Nameservers (can be updated during Terraform apply)

### AWS Permissions
```bash
# Verify S3 permissions
aws s3 list-buckets --max-items 1

# Verify CloudFront permissions
aws cloudfront list-distributions --max-items 1

# Verify Route53 permissions
aws route53 list-hosted-zones --max-items 1
```

- [ ] S3 access confirmed
- [ ] CloudFront access confirmed
- [ ] Route53 access confirmed

---

## 📋 DEPLOYMENT PHASES CHECKLIST

### Phase 1: Initialize Terraform
- [ ] Run: `cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app`
- [ ] Run: `terraform init`
- [ ] Status: `.terraform/` directory created
- [ ] Status: No errors reported

### Phase 2: Plan Infrastructure
- [ ] Run: `terraform plan -out=tfplan`
- [ ] Review: Shows S3 bucket, CloudFront, ACM, Route53 resources
- [ ] Status: Plan saved to `tfplan`
- [ ] Status: No errors reported

### Phase 3: Apply Infrastructure
- [ ] Run: `terraform apply tfplan`
- [ ] Status: Resources created successfully
- [ ] Status: Output shows CloudFront Distribution ID
- [ ] Status: No errors reported
- [ ] Wait: 3-5 minutes for CloudFront to become active

### Phase 4: Upload Website
- [ ] Run: `cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web`
- [ ] Run: `aws s3 sync dist/ s3://trustnetid-app --delete`
- [ ] Status: All files uploaded successfully
- [ ] Verify: `aws s3 ls s3://trustnetid-app --recursive`

### Phase 5: Invalidate Cache
- [ ] Get Distribution ID from Terraform output
- [ ] Run: `aws cloudfront create-invalidation --distribution-id [ID] --paths "/*"`
- [ ] Status: Invalidation created
- [ ] Wait: 1-2 minutes for cache to clear

### Phase 6: Verify Website
- [ ] DNS resolves: `nslookup trustnetid.app`
- [ ] Website loads: Open https://trustnetid.app in browser
- [ ] All pages accessible:
  - [ ] Homepage: https://trustnetid.app/
  - [ ] About: https://trustnetid.app/about
  - [ ] Contact: https://trustnetid.app/contact
  - [ ] Download: https://trustnetid.app/download
  - [ ] Help: https://trustnetid.app/help
  - [ ] Privacy: https://trustnetid.app/privacy
  - [ ] Terms: https://trustnetid.app/terms
- [ ] HTTPS working (green lock icon)
- [ ] No 404 errors
- [ ] CloudFront serving content

### Phase 7: Update Google Play
- [ ] Navigate to: https://play.google.com/console
- [ ] Select: TrustNetID app
- [ ] Go to: App Settings
- [ ] Find: Privacy Policy field
- [ ] Enter: `https://trustnetid.app/privacy`
- [ ] Click: Save
- [ ] Status: Saved successfully

---

## 🧪 FINAL VERIFICATION

### Website Content
- [ ] Homepage displays correctly
- [ ] All navigation links work
- [ ] App download buttons present
- [ ] Contact form displayed
- [ ] Privacy policy readable
- [ ] Terms readable
- [ ] FAQ section functional
- [ ] No broken images or assets

### Performance
```bash
# Check page load times
curl -w "Response time: %{time_total}s\n" -o /dev/null -s https://trustnetid.app
# Expected: < 1 second

# Check CloudFront headers
curl -I https://trustnetid.app
# Expected: CloudFront header present
```

- [ ] Homepage loads in < 1 second
- [ ] CloudFront headers present
- [ ] HTTPS certificate valid
- [ ] No security warnings

### Functional Tests
- [ ] Privacy policy link from footer works
- [ ] Terms link from footer works
- [ ] Contact form displays properly
- [ ] Download page shows app links
- [ ] Help page FAQ toggles work
- [ ] About page displays team info

---

## 📊 SUCCESS CRITERIA

**Deployment is successful when:**

- ✅ Website accessible at https://trustnetid.app
- ✅ All 7 pages load without errors
- ✅ Privacy policy accessible at https://trustnetid.app/privacy
- ✅ HTTPS certificate valid (green lock)
- ✅ No 404 or 403 errors
- ✅ CloudFront serving content (check headers)
- ✅ DNS resolves correctly
- ✅ Google Play Console updated with privacy policy URL
- ✅ No console errors in browser developer tools

---

## 🆘 TROUBLESHOOTING QUICK REFERENCE

| Problem | Check | Fix |
|---------|-------|-----|
| AWS credentials error | `aws sts get-caller-identity` | Reconfigure `aws configure` |
| Terraform init fails | Check AWS region in `terraform.tfvars` | Verify `terraform.tfvars` has correct values |
| S3 upload denied | `aws s3 ls` | Verify IAM S3 permissions |
| Website shows 403 | `aws s3 ls s3://trustnetid-app/` | Check S3 bucket policy |
| CloudFront 404 | Check S3 files exist | Re-run `aws s3 sync` |
| DNS not resolving | `nslookup trustnetid.app` | Wait 1-5 minutes for propagation |
| SSL certificate error | Check browser console | Wait for ACM certificate validation |

---

## 📝 NOTES

- DNS changes can take 1-5 minutes to propagate (patience!)
- CloudFront cache invalidation takes 1-2 minutes
- First-time deployment takes 5-10 minutes for full CloudFront setup
- All files are backed up in local Git repository

---

## ✅ DEPLOYMENT READY!

**When all items above are checked:**

1. You are ready to deploy
2. Estimated time: 30 minutes
3. No additional configuration needed
4. Website will be live after completion

**Start deployment by following steps in:**
- `AWS_DEPLOYMENT_GUIDE.md` - Detailed step-by-step
- `DEPLOYMENT_ACTION_PLAN.md` - Phase-by-phase breakdown

---

**Last Updated**: November 2, 2026  
**Status**: Ready to Deploy ✅  
**Next Action**: Provide AWS credentials to proceed

