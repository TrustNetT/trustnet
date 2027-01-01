# TrustNetID.app - AWS Deployment Guide

**Date**: November 2, 2026  
**Status**: Ready for Deployment  
**Target Domain**: https://trustnetid.app  
**Infrastructure**: AWS S3 + CloudFront + Route53 + ACM

---

## 📋 DEPLOYMENT SUMMARY

This guide will take your TrustNetID website from local development to production on AWS in approximately **20-30 minutes**.

### ✅ What's Already Done
- ✅ Website code complete and tested locally
- ✅ Astro build configured (`pnpm build` outputs static files to `dist/`)
- ✅ All 7 pages ready (Home, About, Contact, Download, Help, Privacy, Terms)
- ✅ Terraform infrastructure-as-code prepared
- ✅ AWS resources configuration (S3, CloudFront, ACM, Route53)
- ✅ Domain `trustnetid.app` already registered

### ⚠️ What's Needed Before Deployment
1. **AWS Account Access**: Valid AWS credentials configured
2. **AWS Permissions**: S3, CloudFront, ACM, Route53 access
3. **Route53 Hosted Zone**: Already created with Zone ID `Z03647803DCDYW2KGGD40`
4. **Domain Nameservers**: Updated at registrar to point to Route53

---

## 🚀 QUICK START DEPLOYMENT (20 minutes)

### Step 1: Verify Prerequisites (2 minutes)

```bash
# Check AWS CLI
aws --version
# Expected: aws-cli/2.x or higher

# Check Terraform
terraform version
# Expected: Terraform v1.0 or higher

# Verify website build
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web
ls -lh dist/
# Expected: 7 directories with index.html files
```

### Step 2: Configure AWS Credentials (5 minutes)

**Option A: Using AWS Access Keys (Recommended for automated deployments)**
```bash
aws configure
# You'll be prompted for:
# - AWS Access Key ID: [paste your key]
# - AWS Secret Access Key: [paste your secret]
# - Default region: eu-west-2
# - Default output format: json
```

**Option B: Using AWS SSO (for organization accounts)**
```bash
aws sso login --profile trustnetid
aws configure sso
# Follow prompts to configure SSO
```

**Option C: Using Environment Variables**
```bash
export AWS_ACCESS_KEY_ID="your-key-id"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_REGION="eu-west-2"
export AWS_DEFAULT_REGION="eu-west-2"
```

### Step 3: Verify AWS Access (2 minutes)

```bash
# Test AWS credentials
aws sts get-caller-identity

# Expected output:
# {
#     "UserId": "XXXXX",
#     "Account": "XXXXX",
#     "Arn": "arn:aws:iam::XXXXX:root"
# }

# Verify S3 access
aws s3 ls
# Expected: List of S3 buckets

# Verify CloudFront access
aws cloudfront list-distributions
# Expected: JSON list of distributions
```

### Step 4: Build Website for Production (3 minutes)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web

# Install dependencies (if needed)
pnpm install

# Build for production
pnpm build

# Verify build output
echo "=== Build Output ===" && du -sh dist/ && ls -1 dist/*/index.html
# Expected: ~180KB total, 7 index.html files
```

### Step 5: Deploy Infrastructure with Terraform (5 minutes)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app

# Initialize Terraform (first time only)
terraform init
# Expected: "Terraform has been successfully initialized!"

# Verify the plan
terraform plan

# Expected output shows:
# - 1 S3 bucket creation
# - 1 CloudFront distribution creation
# - 1 ACM certificate creation (if needed)
# - Route53 records creation

# Review the plan carefully, then apply
terraform apply

# When prompted, type: yes
# Wait for completion (~3-5 minutes)
```

### Step 6: Upload Website Files to S3 (3 minutes)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web

# Sync local dist/ folder to S3 bucket
aws s3 sync dist/ s3://trustnetid-app --delete

# Verify upload
aws s3 ls s3://trustnetid-app --recursive | head -20

# Expected: All files listed (HTML, CSS, JS, images)
```

### Step 7: Invalidate CloudFront Cache (2 minutes)

```bash
# Get CloudFront Distribution ID
DIST_ID=$(aws cloudfront list-distributions \
  --query "Distributions[?DefaultRootObject=='index.html'].Id" \
  --output text)

echo "Distribution ID: $DIST_ID"

# Create invalidation to refresh cache
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/*"

# Expected: Invalidation ID returned

# Monitor invalidation status
aws cloudfront get-invalidation \
  --distribution-id $DIST_ID \
  --id $(aws cloudfront list-invalidations \
    --distribution-id $DIST_ID \
    --query "InvalidationList.Items[0].Id" \
    --output text)
```

### Step 8: Verify Website Online (2 minutes)

```bash
# Check DNS resolution (may take 1-5 minutes to propagate)
nslookup trustnetid.app

# Expected: Should return CloudFront IP address

# Test website
curl -I https://trustnetid.app
# Expected: HTTP 200, CloudFront-Powered header

# Open in browser
# Visit: https://trustnetid.app
# Verify: All pages load, no SSL warnings
```

---

## 📊 DEPLOYMENT CHECKLIST

### Pre-Deployment
- [ ] AWS CLI installed (`aws --version`)
- [ ] Terraform installed (`terraform version`)
- [ ] AWS credentials configured (`aws sts get-caller-identity` works)
- [ ] Website built locally (`dist/` folder has 7 pages)
- [ ] Git repository clean (`git status` shows no changes)

### Infrastructure
- [ ] Route53 hosted zone exists (ID: `Z03647803DCDYW2KGGD40`)
- [ ] ACM certificate for `trustnetid.app` (or auto-created by Terraform)
- [ ] S3 bucket policy configured (for CloudFront access)
- [ ] CloudFront distribution created and configured
- [ ] CloudFront function for index.html rewriting deployed

### DNS & Domain
- [ ] Domain nameservers updated at registrar
- [ ] Route53 A record created for `trustnetid.app`
- [ ] Route53 AAAA record created for `trustnetid.app` (IPv6)
- [ ] DNS resolves correctly (`nslookup trustnetid.app`)

### Website Content
- [ ] All 7 pages deployed to S3
- [ ] Static assets (CSS, JS, images) uploaded
- [ ] CloudFront cache invalidated
- [ ] All pages accessible via HTTPS
- [ ] No 404 errors

### Testing
- [ ] Homepage loads: https://trustnetid.app/
- [ ] Privacy policy accessible: https://trustnetid.app/privacy
- [ ] Terms page accessible: https://trustnetid.app/terms
- [ ] Help page loads: https://trustnetid.app/help
- [ ] Download page works: https://trustnetid.app/download
- [ ] Contact page loads: https://trustnetid.app/contact
- [ ] About page loads: https://trustnetid.app/about
- [ ] FAQ toggles work on Help page
- [ ] App Store buttons functional
- [ ] No console errors in browser

---

## 🔍 TROUBLESHOOTING

### Issue: AWS Credentials Invalid
**Solution**:
```bash
# Verify credentials file
cat ~/.aws/credentials

# Try AWS SSO if credentials are old
aws sso login --profile default

# Or reconfigure
aws configure --profile default
```

### Issue: S3 Upload Fails (Access Denied)
**Solution**:
```bash
# Check bucket policy
aws s3api get-bucket-policy --bucket trustnetid-app

# Check IAM permissions
aws iam get-user

# Ensure S3:* permissions are granted for the bucket
```

### Issue: Website Shows 403 Forbidden
**Solution**:
```bash
# Verify files are in S3
aws s3 ls s3://trustnetid-app/index.html

# Check S3 bucket CORS configuration
aws s3api get-bucket-cors --bucket trustnetid-app

# Verify CloudFront has access to S3
aws cloudfront get-distribution-config --id <DIST-ID>
# Check Origin should point to S3 bucket
```

### Issue: CloudFront Returns 404
**Solution**:
```bash
# Verify CloudFront function is deployed
aws lambda list-functions | grep -i cloudfront

# Check CloudFront default root object
aws cloudfront get-distribution-config --id <DIST-ID> | grep -i DefaultRootObject

# Expected: "DefaultRootObject": "index.html"
```

### Issue: DNS Not Resolving
**Solution**:
```bash
# Check Route53 records
aws route53 list-resource-record-sets --hosted-zone-id Z03647803DCDYW2KGGD40

# Verify nameservers at registrar
# Visit: [Your domain registrar] → Nameserver settings
# Should show AWS Route53 nameservers:
# ns-XXXX.awsdns-XX.com (4 nameservers)

# Wait for DNS propagation (up to 48 hours, usually <5 minutes)
watch -n 5 'nslookup trustnetid.app'
```

### Issue: SSL Certificate Errors
**Solution**:
```bash
# Check ACM certificate status
aws acm list-certificates

# Verify certificate is issued
aws acm describe-certificate --certificate-arn <ARN>

# If pending validation, complete DNS validation:
# Visit AWS Console → ACM → Select certificate
# Click "Create records in Route53" to auto-validate
```

---

## 📱 NEXT STEPS AFTER DEPLOYMENT

### 1. Update Google Play Console (Privacy Policy)
The privacy policy is now accessible at: **https://trustnetid.app/privacy**

In Google Play Console:
1. Go to App Settings
2. Scroll to "Privacy policy"
3. Enter: `https://trustnetid.app/privacy`
4. Click Save

### 2. Monitor Website Performance
```bash
# CloudWatch metrics
aws cloudwatch list-metrics --namespace AWS/CloudFront

# CloudFront cache statistics
aws cloudfront list-distributions --query "Distributions[?DomainName=='trustnetid.app']"
```

### 3. Set Up CI/CD Pipeline (Optional)
Create GitHub Actions workflow to auto-deploy on updates:

```yaml
# .github/workflows/deploy-website.yml
name: Deploy Website to AWS

on:
  push:
    branches: [main]
    paths:
      - 'trustnetid-app-web/**'

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: pnpm/action-setup@v2
      - uses: actions/setup-node@v3
        with:
          node-version: '20'
          cache: 'pnpm'
      
      - run: pnpm install
      - run: pnpm build
      - run: aws s3 sync dist/ s3://trustnetid-app --delete
      - run: |
          DIST_ID=$(aws cloudfront list-distributions \
            --query "Distributions[?DefaultRootObject=='index.html'].Id" \
            --output text)
          aws cloudfront create-invalidation --distribution-id $DIST_ID --paths "/*"
```

### 4. Configure Monitoring & Alerts
```bash
# Enable CloudFront access logs
aws cloudfront create-distribution --distribution-config file://config.json

# Set up SNS alerts for errors
aws sns create-topic --name trustnetid-app-alerts
```

### 5. Document Deployment Info
```bash
# Save deployment information
cat > DEPLOYMENT_INFO.txt << 'DEPLOY'
=== TrustNetID.app Deployment Info ===
Date: November 2, 2026
Status: Deployed ✅

Infrastructure:
  - S3 Bucket: trustnetid-app
  - CloudFront Distribution: [ID from terraform output]
  - Domain: trustnetid.app
  - Region: eu-west-2
  - SSL Certificate: [auto-renewed by ACM]

Access URLs:
  - Homepage: https://trustnetid.app
  - Privacy Policy: https://trustnetid.app/privacy
  - Terms: https://trustnetid.app/terms

Maintenance:
  - Website updates: Push to repo → GitHub Actions auto-deploys
  - CloudFront cache: Invalidate via CLI or AWS Console
  - DNS changes: Modify Route53 records via AWS Console

Support:
  - AWS Account: [Your AWS Account ID]
  - Terraform State: ./terraform/trustnetid-app/.terraform/
  - Website Source: ./trustnetid-app-web/
DEPLOY

cat DEPLOYMENT_INFO.txt
```

---

## 📞 SUPPORT CONTACTS

| Issue | Contact | Time |
|-------|---------|------|
| AWS Billing | AWS Support | 24/7 |
| Domain/DNS | Domain Registrar Support | Business Hours |
| SSL Cert | AWS Certificate Manager | Auto-renewal |
| Website Content | Development Team | N/A |

---

## ✅ DEPLOYMENT COMPLETE!

Once all steps are completed:

1. ✅ Website is live at https://trustnetid.app
2. ✅ All pages accessible
3. ✅ Privacy policy available for Google Play
4. ✅ Ready for Google Play publication
5. ✅ Infrastructure managed by Terraform

**Next**: Update Google Play Console with privacy policy URL and proceed with app publication.

---

**Last Updated**: November 2, 2026  
**Status**: Ready for Production Deployment
