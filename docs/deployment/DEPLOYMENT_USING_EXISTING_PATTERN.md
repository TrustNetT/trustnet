# 🚀 TrustNetID Website Deployment - Using Existing Pattern

**Based on:** trustnet-ltd.com, trustnet-services.com, trustnet-technology.com deployments  
**Status:** Ready for Command-Line Deployment  
**Timeline:** ~15 minutes  

---

## 📋 Architecture Pattern (Explained)

The TrustNet account uses a **cross-account DNS pattern**:

```
┌─────────────────────────────────────────────────────────────────┐
│ TrustNet Account (424858914547)                                 │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │ S3 Bucket (trustnetid-app)                              │  │
│  │ - Stores static website files                           │  │
│  │ - Private access (no public ACL)                        │  │
│  └──────────────────────────────────────────────────────────┘  │
│                    ↓                                             │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │ CloudFront Distribution                                 │  │
│  │ - Global CDN                                            │  │
│  │ - Serves S3 content via CloudFront Function            │  │
│  │ - Manages HTTPS/SSL                                     │  │
│  │ - Caches content worldwide                              │  │
│  └──────────────────────────────────────────────────────────┘  │
│                    ↓                                             │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │ ACM Certificate (us-east-1)                             │  │
│  │ - trustnetid.app                                        │  │
│  │ - *.trustnetid.app (wildcard)                           │  │
│  │ - Auto-renewed by AWS                                   │  │
│  └──────────────────────────────────────────────────────────┘  │
│                    ↓                                             │
│  Route53 DNS Records (A + AAAA)  ← Points to CloudFront        │
│                    ↓                                             │
└─────────────────────────────────────────────────────────────────┘
         ↓
┌──────────────────────────────────────────────────────────────────┐
│ Name Servers Account (233245301865) - Cross-Account             │
│                                                                   │
│ Route53 Hosted Zone: trustnetid.app                             │
│ Zone ID: Z03647803DCDYW2KGGD40                                  │
│                                                                   │
│ Terraform assumes role: Route53ManagementRole                   │
└──────────────────────────────────────────────────────────────────┘
```

**Key Point**: DNS is managed in Name Servers account, but resources are deployed in TrustNet account.

---

## ⚡ Pre-Deployment Verification

Before you deploy, verify:

```bash
# 1. Check AWS CLI access (you should be logged in to TrustNet account)
aws sts get-caller-identity
# Output should show: Account ID 424858914547

# 2. Check Terraform state for other sites (they're deployed)
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnet-ltd
terraform state list
# Should show: aws_s3_bucket.ltd, aws_cloudfront_distribution.ltd, etc.

# 3. Check S3 buckets
aws s3 ls
# Should show: trustnet-tld, trustnet-services, trustnet-technology

# 4. Check CloudFront distributions
aws cloudfront list-distributions --query 'DistributionList.Items[*].[DomainName,Enabled]' --output table
```

---

## 🚀 Deployment Steps

### Step 1: Initialize Terraform

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app

# Initialize Terraform (downloads AWS provider, sets up .terraform/)
terraform init

# Expected output:
# Terraform has been successfully configured!
# - Provider: aws >= 5.0
# - Backend: local (tfstate in current directory)
```

### Step 2: Verify Terraform Configuration

```bash
# Review what will be created
terraform plan -out=tfplan

# Expected output shows:
# + aws_s3_bucket.app
# + aws_cloudfront_origin_access_control.app
# + aws_cloudfront_distribution.app
# + aws_acm_certificate.app
# + aws_acm_certificate_validation.app
# + aws_route53_record.cert_validation
# + aws_route53_record.app_a
# + aws_route53_record.app_aaaa
# Total: ~8 resources
```

### Step 3: Deploy Infrastructure

```bash
# Apply the Terraform plan
terraform apply tfplan

# When prompted: Review output, verify it matches the plan
# The deployment will:
# 1. Create S3 bucket: trustnetid-app
# 2. Create CloudFront distribution
# 3. Request ACM certificate
# 4. Create Route53 DNS records
# 5. Validate certificate (may take 1-5 minutes)

# Expected output:
# Outputs:
# bucket_name = "trustnetid-app"
# cloudfront_distribution_id = "XXXXXXXXXXXXXX"
# cloudfront_domain_name = "d123456.cloudfront.net"
# certificate_arn = "arn:aws:acm:us-east-1:424858914547:certificate/..."
# app_domain = "trustnetid.app"
```

### Step 4: Upload Website Files

```bash
# Navigate to website build directory
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web

# Sync built website to S3
aws s3 sync dist/ s3://trustnetid-app --delete

# Verify upload
aws s3 ls s3://trustnetid-app --recursive
# Should show: index.html, _astro/, pages/, etc.

# Expected output:
# 2026-11-02 13:00:00  1024 index.html
# 2026-11-02 13:00:00  2048 _astro/index-xxxxx.js
# ...and more files...
```

### Step 5: Invalidate CloudFront Cache

```bash
# Get the CloudFront distribution ID from previous output
# OR: Get it from Terraform state
DIST_ID=$(cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app && \
  terraform output -raw cloudfront_distribution_id)

# Invalidate cache (force refresh of all files)
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/*"

# Verify cache invalidation
aws cloudfront list-invalidations --distribution-id $DIST_ID
# Should show: Status = "Completed"
```

### Step 6: Verify Live Website

```bash
# Wait 1-5 minutes for DNS propagation
sleep 30

# Check DNS resolution
nslookup trustnetid.app
# Should show: Address: (CloudFront IP)

# Test website access
curl -I https://trustnetid.app
# Expected: HTTP/1.1 200 OK
# Server: CloudFront

# Open in browser
# https://trustnetid.app
# Should show: Website loads, HTTPS works, green lock icon
```

### Step 7: Verify All Pages

```bash
# Test each page
curl -I https://trustnetid.app/
curl -I https://trustnetid.app/privacy
curl -I https://trustnetid.app/about
curl -I https://trustnetid.app/download
curl -I https://trustnetid.app/help
curl -I https://trustnetid.app/contact
curl -I https://trustnetid.app/terms

# All should return: 200 OK (or 301/302 redirect if URL rewrite)
```

---

## 📊 Comparison with Existing Deployments

All TrustNet websites follow the **exact same pattern**:

| Aspect | trustnet-ltd.com | trustnet-services | trustnetid.app |
|--------|------------------|------------------|-----------------|
| S3 Bucket | trustnet-ltd | trustnet-services | trustnetid-app |
| CloudFront | ✅ (global CDN) | ✅ (global CDN) | ✅ (global CDN) |
| ACM Cert | ✅ (us-east-1) | ✅ (us-east-1) | ✅ (us-east-1) |
| Route53 | ✅ (DNS account) | ✅ (DNS account) | ✅ (DNS account) |
| Terraform | ✅ Yes | ✅ Yes | ✅ Yes |
| Infrastructure as Code | ✅ Yes | ✅ Yes | ✅ Yes |
| Reusable Pattern | ✅ Yes | ✅ Yes | ✅ Yes |

**Key Difference**: None! trustnetid.app uses the exact same pattern as other sites.

---

## 🔄 Post-Deployment: Update Website

When you update the website in the future:

```bash
# 1. Build updated website
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web
pnpm build

# 2. Sync to S3
aws s3 sync dist/ s3://trustnetid-app --delete

# 3. Invalidate CloudFront cache
DIST_ID=$(cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app && \
  terraform output -raw cloudfront_distribution_id)
aws cloudfront create-invalidation --distribution-id $DIST_ID --paths "/*"

# Done! Changes live in ~5 minutes (after CloudFront cache clears)
```

---

## 📁 File Structure After Deployment

```
S3 Bucket: trustnetid-app
├── index.html                 (root page)
├── privacy/index.html         (privacy policy)
├── about/index.html
├── contact/index.html
├── download/index.html
├── help/index.html
├── terms/index.html
└── _astro/
    ├── index-xxxxx.js        (compiled components)
    └── index-xxxxx.css       (compiled styles)

CloudFront Distribution: d123456.cloudfront.net
├── Aliases: trustnetid.app, *.trustnetid.app
├── Certificate: trustnetid.app (ACM)
├── Index Rewrite Function: index_rewrite
└── Cache Policy: Managed-CachingOptimized

Route53 Records (in Name Servers account):
├── A record: trustnetid.app → CloudFront
└── AAAA record: trustnetid.app → CloudFront
```

---

## 🆘 Troubleshooting

### "terraform plan" fails with provider error

**Error**: `Error: error configuring Terraform AWS Provider`

**Solution**:
```bash
# Ensure you're logged in to the TrustNet account
aws sts get-caller-identity
# Must show: Account ID 424858914547

# If not logged in, configure AWS:
aws configure
# Enter credentials for TrustNet account
```

### "terraform apply" fails with cross-account role error

**Error**: `Error: error assuming role: AccessDenied`

**Solution**: The cross-account role `Route53ManagementRole` must exist in the Name Servers account (233245301865).

Verify:
```bash
aws iam list-roles \
  --query 'Roles[?RoleName==`Route53ManagementRole`].Arn' \
  --output text
# If empty, contact account admin to create the role
```

### Website returns 403 Forbidden

**Cause**: S3 bucket policy or CloudFront OAC not configured correctly.

**Solution**:
```bash
# Verify S3 bucket policy
aws s3api get-bucket-policy --bucket trustnetid-app

# Verify CloudFront OAC
aws cloudfront list-origin-access-controls \
  --query 'OriginAccessControlList.Items[*].Name'

# Verify files in S3
aws s3 ls s3://trustnetid-app/ --recursive | head -10
```

### DNS not resolving

**Cause**: Route53 records not yet created or DNS cache.

**Solution**:
```bash
# Check Route53 records in Name Servers account
aws route53 list-resource-record-sets \
  --hosted-zone-id Z03647803DCDYW2KGGD40 \
  --query 'ResourceRecordSets[?Name==`trustnetid.app.`]'

# Clear local DNS cache (macOS)
sudo dscacheutil -flushcache

# Test DNS resolution
nslookup trustnetid.app
dig trustnetid.app

# Wait if records show creation time < 5 minutes ago
```

### CloudFront certificate validation stuck

**Error**: Certificate validation pending for > 10 minutes

**Solution**:
```bash
# Check certificate status
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:us-east-1:424858914547:certificate/xxxxx \
  --region us-east-1 \
  --query 'Certificate.{Status:Status,ValidationOptions:DomainValidationOptions}'

# Check Route53 validation records
aws route53 list-resource-record-sets \
  --hosted-zone-id Z03647803DCDYW2KGGD40 \
  --query 'ResourceRecordSets[?Type==`CNAME`]'

# If validation records missing, manually verify by running:
terraform apply tfplan  # Re-apply to create validation records
```

---

## 📞 Command Quick Reference

```bash
# Navigate to deployment directory
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app

# Initialize Terraform
terraform init

# Preview changes
terraform plan -out=tfplan

# Deploy infrastructure
terraform apply tfplan

# Get CloudFront distribution ID
terraform output -raw cloudfront_distribution_id

# Upload website
aws s3 sync ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web/dist/ s3://trustnetid-app --delete

# Invalidate cache
aws cloudfront create-invalidation --distribution-id [DIST_ID] --paths "/*"

# Test website
curl -I https://trustnetid.app

# View Terraform state
terraform state list

# Destroy infrastructure (if needed)
terraform destroy
# WARNING: This will delete S3 bucket, CloudFront, ACM certificate, and Route53 records!
```

---

## ✅ Success Criteria

After deployment:

- [ ] Terraform initialization succeeds
- [ ] Terraform plan shows ~8 resources
- [ ] Terraform apply completes successfully
- [ ] S3 bucket `trustnetid-app` created
- [ ] CloudFront distribution created
- [ ] ACM certificate issued
- [ ] Route53 records created
- [ ] Website files uploaded to S3
- [ ] DNS resolves: `nslookup trustnetid.app`
- [ ] Website loads: `curl -I https://trustnetid.app` → 200 OK
- [ ] HTTPS works: Green lock icon in browser
- [ ] All 7 pages accessible
- [ ] Privacy policy at: https://trustnetid.app/privacy

---

## 📚 Compare with Existing

See existing deployments for reference:

- **trustnet-ltd.com**: `terraform/trustnet-ltd/` (deployed ✅)
- **trustnet-services**: `terraform/trustnet-services/` (deployed ✅)
- **trustnet-technology**: `terraform/trustnet-technology/` (deployed ✅)

All use the same Terraform pattern. The `cloudfront-rewrite.js` file is shared by all.

---

## 🎯 Next: Google Play Store

Once website is live at https://trustnetid.app:

1. Update Google Play Console
2. Add Privacy Policy URL: https://trustnetid.app/privacy
3. Publish app to testing group
4. Device testing

See: `GOOGLE_PLAY_UPLOAD_INSTRUCTIONS.md`

---

**Ready to deploy?** Run the commands above in order. ~15 minutes. ✅

