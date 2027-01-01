# 🚀 TrustNetID Website AWS Deployment - Action Plan

**Current State**: Ready for Production Deployment  
**Target Completion**: ~30 minutes  
**Status**: ⏳ Awaiting Credentials

---

## 📊 PROJECT STATUS

### ✅ Completed
- Website code complete (Astro 4.16.2)
- All 7 pages built and tested locally
- Terraform infrastructure-as-code ready
- AWS resources configured (S3, CloudFront, ACM, Route53)
- Build artifacts ready (`dist/` folder)
- Domain registered (trustnetid.app)

### ⚠️ Blocking Issue: AWS Credentials Not Configured
```
Error: The security token included in the request is invalid
```

The system has AWS CLI v2.31.18 and Terraform v1.16.1, but AWS credentials are not configured.

---

## 🔐 WHAT'S NEEDED TO PROCEED

You need **ONE** of the following to configure AWS access:

### Option 1: AWS Access Keys (Recommended - 3 minutes)
Get from your AWS account:
- **AWS Access Key ID**: `AKIA...`
- **AWS Secret Access Key**: `...` (long string)
- **Default Region**: `eu-west-2` (pre-configured in terraform.tfvars)

Then run:
```bash
aws configure
# Paste Access Key ID when prompted
# Paste Secret Access Key when prompted
# Region: eu-west-2
# Format: json
```

### Option 2: AWS SSO (If using organization)
```bash
aws sso login --profile default
aws configure sso
# Follow the interactive setup
```

### Option 3: Environment Variables
```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="eu-west-2"
```

### Option 4: AWS IAM Role (If running on EC2/Lambda)
Already configured on your instance - just verify:
```bash
aws sts get-caller-identity
```

---

## 📋 DEPLOYMENT STEPS (Once Credentials Are Set)

### Phase 1: Verify Prerequisites (5 minutes)
```bash
# 1. Confirm AWS access
aws sts get-caller-identity
echo "✅ AWS credentials working"

# 2. Verify S3 access
aws s3 ls
echo "✅ S3 access working"

# 3. Verify website build
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web
ls -lh dist/index.html
echo "✅ Website built"

# 4. Verify Terraform config
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app
cat terraform.tfvars | grep app_domain
echo "✅ Terraform configured for trustnetid.app"
```

### Phase 2: Deploy Infrastructure (10 minutes)
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app

# Initialize Terraform
terraform init

# Review infrastructure plan
terraform plan -out=tfplan

# Apply infrastructure
terraform apply tfplan

# Get CloudFront Distribution ID
terraform output cloudfront_distribution_id
```

### Phase 3: Upload Website (5 minutes)
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web

# Sync all files to S3
aws s3 sync dist/ s3://trustnetid-app --delete

# Verify upload
aws s3 ls s3://trustnetid-app --recursive | wc -l
echo "✅ Files uploaded to S3"
```

### Phase 4: Invalidate Cache (2 minutes)
```bash
# Get distribution ID
DIST_ID=$(aws cloudfront list-distributions \
  --query "Distributions[?DomainName=='d1234.cloudfront.net'].Id" \
  --output text)

# Create cache invalidation
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/*"

echo "✅ CloudFront cache invalidated"
```

### Phase 5: Verify Live Website (5 minutes)
```bash
# Check DNS resolution
nslookup trustnetid.app

# Test HTTPS
curl -I https://trustnetid.app

# Open in browser
# https://trustnetid.app
# Verify all pages load ✅

# Test privacy policy
curl -I https://trustnetid.app/privacy
```

### Phase 6: Update Google Play Console (2 minutes)
1. Go to [Google Play Console](https://play.google.com/console)
2. Select "TrustNetID" app
3. Go to App Settings
4. Find "Privacy Policy" field
5. Enter: `https://trustnetid.app/privacy`
6. Click Save

---

## 📁 KEY FILES LOCATIONS

| File | Purpose | Path |
|------|---------|------|
| Deployment Guide | Step-by-step instructions | `AWS_DEPLOYMENT_GUIDE.md` |
| Website Source | Astro project | `trustnetid-app-web/` |
| Built Website | Static files ready to deploy | `trustnetid-app-web/dist/` |
| Terraform Config | Infrastructure-as-code | `terraform/trustnetid-app/` |
| Terraform Variables | AWS region, domain, etc. | `terraform/trustnetid-app/terraform.tfvars` |
| Terraform Plan | Resource definitions | `terraform/trustnetid-app/main.tf` |
| Build Documentation | Full build guide | `trustnetid-app-web/BUILD_DEPLOYMENT_DOCUMENTATION.md` |

---

## ⏱️ ESTIMATED TIMELINE

| Phase | Task | Time | Status |
|-------|------|------|--------|
| Setup | Configure AWS credentials | 3 min | ⏳ Waiting |
| Verify | Check prerequisites | 5 min | 🔄 Ready |
| Deploy | Run Terraform | 10 min | 🔄 Ready |
| Upload | Sync to S3 | 5 min | 🔄 Ready |
| Cache | Invalidate CloudFront | 2 min | 🔄 Ready |
| Verify | Test live website | 5 min | 🔄 Ready |
| Google Play | Update console | 2 min | 🔄 Ready |
| **TOTAL** | **All phases** | **~30 min** | ⏳ Ready to start |

---

## 🎯 SUCCESS CRITERIA

After deployment, verify:

- [ ] Website accessible at https://trustnetid.app
- [ ] Homepage loads without errors
- [ ] All 7 pages accessible (home, about, contact, download, help, privacy, terms)
- [ ] Privacy policy at https://trustnetid.app/privacy
- [ ] HTTPS certificate valid (green lock icon)
- [ ] No 404 errors
- [ ] CloudFront serving content
- [ ] DNS resolves correctly

---

## ❓ FREQUENTLY ASKED QUESTIONS

**Q: What if DNS doesn't resolve?**  
A: DNS can take 1-5 minutes after Terraform creates the Route53 records. Wait and retry: `nslookup trustnetid.app`

**Q: What if I get 403 Forbidden?**  
A: Verify S3 bucket has the files: `aws s3 ls s3://trustnetid-app/index.html`

**Q: Can I test before going live?**  
A: Yes, use the CloudFront domain name directly (before DNS resolves): `curl -I https://d1234.cloudfront.net/`

**Q: How do I update the website after deployment?**  
A: Edit files → `pnpm build` → `aws s3 sync dist/ s3://trustnetid-app` → Invalidate CloudFront cache

**Q: What if something breaks during deployment?**  
A: Run `terraform destroy` to remove all AWS resources and start over.

---

## ✅ NEXT ACTION ITEM

**You need to provide AWS credentials. Please choose one:**

1. **Paste AWS Access Keys** (if available):
   - Access Key ID
   - Secret Access Key

2. **Use AWS SSO** (if organization account):
   - SSO profile name

3. **Set environment variables** (if already have credentials):
   - Paste the commands to export credentials

4. **Use IAM Role** (if running on AWS):
   - Confirm credentials are already available

Once credentials are configured, I can proceed with full automated deployment!

---

**Status**: ⏳ Awaiting your AWS credentials configuration  
**Next Step**: Provide credentials → I'll execute full deployment  
**Support**: See AWS_DEPLOYMENT_GUIDE.md for troubleshooting

