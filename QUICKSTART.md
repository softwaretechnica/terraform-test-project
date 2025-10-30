# ============================================================
# Quick Start Guide - Terraform Cloudflare CDN
# ============================================================

This guide will help you deploy your first environment in 15 minutes!

## Prerequisites Checklist

- [ ] Terraform installed (download from terraform.io)
- [ ] Cloudflare account with starbucks.com domain added
- [ ] AWS account (or Terraform Cloud account)
- [ ] GitHub repository for this code

---

## Part 1: Set Up State Storage (5 minutes)

### Option A: Use Terraform Cloud (Easiest)

1. Go to https://app.terraform.io/ and sign up
2. Create an organization (e.g., "starbucks")
3. Create workspace: "starbucks-cdn-test"
4. Get your workspace ID from the Settings
5. Edit `environments/test/main.tf`:
   - Uncomment the `cloud` block
   - Comment out the `backend "s3"` block
   - Add your organization name and workspace

### Option B: Use AWS S3

Run these commands in PowerShell:

```powershell
# Create S3 bucket for state
aws s3 mb s3://starbucks-terraform-state --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning `
  --bucket starbucks-terraform-state `
  --versioning-configuration Status=Enabled

# Create DynamoDB table for locking
aws dynamodb create-table `
  --table-name terraform-state-lock `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST `
  --region us-east-1
```

---

## Part 2: Get Cloudflare Credentials (3 minutes)

### Get Zone ID
1. Log in to https://dash.cloudflare.com
2. Click on your domain (starbucks.com)
3. Scroll down the Overview page
4. Copy the **Zone ID** (on the right side)

### Create API Token
1. Go to https://dash.cloudflare.com/profile/api-tokens
2. Click "Create Token"
3. Click "Use template" next to "Edit zone DNS"
4. Add these permissions:
   - Zone → DNS → Edit
   - Zone → Cache Purge → Purge  
   - Zone → Logs → Read
5. Under "Zone Resources", select: Include → Specific zone → starbucks.com
6. Click "Continue to summary"
7. Click "Create Token"
8. **Copy the token immediately** (you won't see it again!)

---

## Part 3: Local Test Deployment (7 minutes)

### Step 1: Prepare variables

```powershell
# Navigate to test environment
cd environments\test

# Copy example file
copy terraform.tfvars.example terraform.tfvars

# Open terraform.tfvars in notepad
notepad terraform.tfvars
```

### Step 2: Fill in your values

Replace the placeholders in `terraform.tfvars`:

```hcl
cloudflare_zone_id    = "paste-your-zone-id-here"
cloudflare_api_token  = "paste-your-api-token-here"

# Optional: Set these to false if you don't have Datadog/Splunk yet
enable_datadog = false
datadog_api_key = ""

enable_splunk = false
splunk_token = ""
splunk_endpoint = ""
```

### Step 3: Set environment variable

```powershell
# Set Cloudflare token as environment variable
$env:CLOUDFLARE_API_TOKEN="your-token-here"
```

### Step 4: Initialize Terraform

```powershell
terraform init
```

You should see: "Terraform has been successfully initialized!"

### Step 5: Preview changes

```powershell
terraform plan
```

Review the output. You should see:
- 1 DNS record to create
- 2 page rules to create
- 0-2 logpush jobs (depending on your settings)

### Step 6: Deploy!

```powershell
terraform apply
```

Type `yes` when prompted.

Wait 30-60 seconds. You should see:
```
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.

Outputs:
cdn_hostname = "test.cdn.starbucks.com"
environment = "test"
```

### Step 7: Verify

1. Go to Cloudflare Dashboard
2. Navigate to your domain → DNS → Records
3. You should see: `test.cdn.starbucks.com` (CNAME, Proxied)
4. Navigate to Rules → Page Rules
5. You should see 2 rules for test.cdn.starbucks.com

---

## Part 4: Set Up GitHub Actions (Optional)

### Step 1: Add GitHub Secrets

1. Go to your GitHub repo
2. Settings → Secrets and variables → Actions
3. Click "New repository secret"
4. Add each of these:

```
CLOUDFLARE_API_TOKEN = your-api-token
CLOUDFLARE_ZONE_ID = your-zone-id
AWS_ACCESS_KEY_ID = your-aws-key (if using S3)
AWS_SECRET_ACCESS_KEY = your-aws-secret (if using S3)
ENABLE_DATADOG = false (or true)
DATADOG_API_KEY = your-key (if enabled)
ENABLE_SPLUNK = false (or true)
SPLUNK_TOKEN = your-token (if enabled)
SPLUNK_ENDPOINT = your-endpoint (if enabled)
```

### Step 2: Push your code

```powershell
git add .
git commit -m "Initial Terraform setup"
git push origin main
```

### Step 3: Run workflow

1. Go to your repo → Actions tab
2. Click "Deploy to TEST"
3. Click "Run workflow"
4. Select action: "apply"
5. Click green "Run workflow" button
6. Watch it run!

---

## Troubleshooting

### "Error: Invalid credentials"
→ Check your API token is correct and has proper permissions

### "Error: zone could not be found"
→ Verify your Zone ID is correct

### "Error initializing backend"
→ If using S3, check AWS credentials
→ If using Terraform Cloud, check organization/workspace names

### "Error: resource already exists"
→ The resource exists in Cloudflare but not in Terraform state
→ You can import it: `terraform import cloudflare_record.cdn_subdomain <record-id>`

---

## Next Steps

1. ✅ **Test environment works!**
2. Deploy CERT environment:
   ```powershell
   cd ..\cert
   copy terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars
   terraform init
   terraform apply
   ```
3. Deploy PROD environment (be careful!)
4. Set up Datadog/Splunk logging
5. Customize caching rules for your needs

---

## Need Help?

- Read the main README.md
- Check Terraform docs: https://www.terraform.io/docs
- Check Cloudflare docs: https://developers.cloudflare.com/
- Ask your team!

---

**Congratulations! 🎉 You've deployed your first Cloudflare CDN environment with Terraform!**
