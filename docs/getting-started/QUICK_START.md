# 🚀 TrustNetID Website - Quick Start Guide

**Status**: ✅ **READY FOR DEPLOYMENT** (AWS Credentials Needed)  
**Timeline**: ~30 minutes total  
**Domain**: https://trustnetid.app

---

## ⚡ 5-Minute Quick Start

```bash
# 1. Configure AWS (choose one method)
aws configure
# OR: aws sso login
# OR: export AWS_ACCESS_KEY_ID="..." AWS_SECRET_ACCESS_KEY="..."

# 2. Verify access
aws sts get-caller-identity  # Must show your account!

# 3. Deploy infrastructure
cd ~/GitProjects/TrustNet/trustnet-wip/terraform/trustnetid-app
terraform init
terraform apply
# Type: yes when prompted

# 4. Upload website
cd ~/GitProjects/TrustNet/trustnet-wip/trustnetid-app-web
aws s3 sync dist/ s3://trustnetid-app --delete

# 5. Invalidate cache
DIST_ID=$(aws cloudfront list-distributions \
  --query "Distributions[?DomainName=='d*.cloudfront.net'].Id" \
  --output text | head -1)
aws cloudfront create-invalidation --distribution-id $DIST_ID --paths "/*"

# 6. Test (wait 1-5 minutes for DNS)
curl -I https://trustnetid.app
# Should show: HTTP/1.1 200 OK

# 7. Open in browser
# https://trustnetid.app
```

Done! Your website is live. ✅

---

## 📖 For Detailed Instructions

See: **[AWS_DEPLOYMENT_GUIDE.md](AWS_DEPLOYMENT_GUIDE.md)**

---

## ✅ Verification Checklist

After deployment:
- [ ] Website loads: https://trustnetid.app
- [ ] Privacy policy: https://trustnetid.app/privacy
- [ ] HTTPS works (green lock icon)
- [ ] All 7 pages accessible
- [ ] No 404 errors
- [ ] CloudFront serving content

---

## ❓ Issues?

**AWS Credentials not working?**
```bash
aws configure
# Then: aws sts get-caller-identity
```

**DNS not resolving?**
- Wait 1-5 minutes after Terraform apply
- Then: `nslookup trustnetid.app`

**Website shows 403?**
```bash
# Verify files in S3
aws s3 ls s3://trustnetid-app/index.html
```

See [AWS_DEPLOYMENT_GUIDE.md](AWS_DEPLOYMENT_GUIDE.md) for more troubleshooting.

---

## 📞 Support

- Detailed guide: [AWS_DEPLOYMENT_GUIDE.md](AWS_DEPLOYMENT_GUIDE.md)
- Checklist: [PRE_DEPLOYMENT_CHECKLIST.md](PRE_DEPLOYMENT_CHECKLIST.md)
- Status: [DEPLOYMENT_READY_SUMMARY.md](DEPLOYMENT_READY_SUMMARY.md)
- All docs: [DEPLOYMENT_INDEX.md](DEPLOYMENT_INDEX.md)

---

**Ready? Let's deploy!** 🚀

Start with AWS credentials, then run the commands above.

