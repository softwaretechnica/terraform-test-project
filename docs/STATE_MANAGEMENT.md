# ============================================================
# State Management Guide
# ============================================================
# Understanding where and how Terraform stores state

## What is Terraform State?

Terraform state is a file that keeps track of:
- What resources exist in the real world (Cloudflare)
- What resources Terraform manages
- Resource IDs and attributes
- Dependencies between resources

**Important:** State files can contain sensitive data (like API keys)!

---

## State Storage Options

### Option 1: Terraform Cloud (Recommended for Beginners)

**Pros:**
- ✅ Free for small teams (up to 5 users)
- ✅ Built-in state locking
- ✅ Encrypted storage
- ✅ Version history
- ✅ Web UI for state inspection
- ✅ No infrastructure to manage

**Cons:**
- ❌ Requires internet connection
- ❌ Data stored in Terraform Cloud

**Setup:**
```hcl
# In environments/*/main.tf
terraform {
  cloud {
    organization = "your-org-name"
    
    workspaces {
      name = "starbucks-cdn-test"
    }
  }
}
```

**Steps:**
1. Sign up at https://app.terraform.io
2. Create organization
3. Create workspaces (one per environment)
4. Run `terraform login` in terminal
5. Run `terraform init`

---

### Option 2: AWS S3 (Most Common)

**Pros:**
- ✅ Full control of data
- ✅ Low cost (~$0.01/month)
- ✅ Built-in encryption
- ✅ Versioning available
- ✅ Works offline (after init)

**Cons:**
- ❌ Requires AWS account
- ❌ Need to set up S3 + DynamoDB
- ❌ AWS credentials needed

**Setup:**
```hcl
# In environments/*/main.tf
terraform {
  backend "s3" {
    bucket         = "starbucks-terraform-state"
    key            = "cloudflare-cdn/test/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

**Required AWS Resources:**

1. **S3 Bucket** (stores state files)
   ```bash
   aws s3 mb s3://starbucks-terraform-state --region us-east-1
   ```

2. **Bucket Versioning** (recover from mistakes)
   ```bash
   aws s3api put-bucket-versioning \
     --bucket starbucks-terraform-state \
     --versioning-configuration Status=Enabled
   ```

3. **DynamoDB Table** (prevents conflicts)
   ```bash
   aws dynamodb create-table \
     --table-name terraform-state-lock \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST \
     --region us-east-1
   ```

---

### Option 3: Azure Storage

**Pros:**
- ✅ Good if already using Azure
- ✅ Built-in encryption
- ✅ Access control with Azure AD

**Cons:**
- ❌ Requires Azure account
- ❌ More complex setup

**Setup:**
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "starbuckstfstate"
    container_name       = "tfstate"
    key                  = "cloudflare-cdn/test/terraform.tfstate"
  }
}
```

**Required Azure Resources:**
1. Resource Group
2. Storage Account
3. Blob Container

---

### Option 4: Google Cloud Storage

**Pros:**
- ✅ Good if using Google Cloud
- ✅ Simple setup
- ✅ Built-in versioning

**Cons:**
- ❌ Requires GCP account

**Setup:**
```hcl
terraform {
  backend "gcs" {
    bucket = "starbucks-terraform-state"
    prefix = "cloudflare-cdn/test"
  }
}
```

---

### Option 5: Local (NOT Recommended)

**Pros:**
- ✅ No setup needed
- ✅ Works offline

**Cons:**
- ❌ No collaboration (state on your computer only)
- ❌ No locking (conflicts possible)
- ❌ Easy to lose
- ❌ No backups

**Only use for:**
- Learning/testing
- Temporary infrastructure

**Setup:**
```hcl
terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}
```

---

## Our Recommended Setup

For this project, we use **AWS S3** by default because:
1. Most companies already have AWS
2. It's very reliable
3. Low cost
4. Good for teams

**File locations in S3:**
```
s3://starbucks-terraform-state/
├── cloudflare-cdn/
│   ├── test/terraform.tfstate
│   ├── cert/terraform.tfstate
│   └── prod/terraform.tfstate
```

**Each environment has its own state file!** This means:
- ✅ You can deploy environments independently
- ✅ Changes to TEST won't affect PROD
- ✅ You can destroy TEST without affecting PROD

---

## State Locking

**Why?** Prevents two people from running Terraform at the same time!

**Example without locking:**
```
Person A: terraform apply (starts)
Person B: terraform apply (starts)
Person A: Creates DNS record
Person B: Creates DNS record (duplicate!)
Result: Conflict! 💥
```

**Example with locking:**
```
Person A: terraform apply (starts, gets lock)
Person B: terraform apply (waits...)
Person A: Finishes, releases lock
Person B: Continues safely ✅
```

**How we implement it:**
- **S3 Backend:** Uses DynamoDB table for locking
- **Terraform Cloud:** Built-in locking
- **Local:** No locking ❌

---

## State Security

### Sensitive Data in State

State files contain:
- Resource IDs
- Configuration values
- **API tokens** (if you pass them as variables)
- **Passwords** (if any)

### Best Practices

1. **Never commit state files to Git**
   - Already in `.gitignore`
   - Double-check before committing!

2. **Encrypt state at rest**
   - S3: Use `encrypt = true`
   - Terraform Cloud: Encrypted by default

3. **Control access**
   - S3: Use IAM policies
   - Terraform Cloud: Use team permissions

4. **Use environment variables for secrets**
   ```powershell
   # Good ✅
   $env:CLOUDFLARE_API_TOKEN="abc123"
   terraform apply
   
   # Bad ❌
   terraform apply -var="cloudflare_api_token=abc123"
   ```

---

## Common State Operations

### View current state
```powershell
terraform state list
```

### Show resource details
```powershell
terraform state show cloudflare_record.cdn_subdomain
```

### Remove resource from state (doesn't delete real resource)
```powershell
terraform state rm cloudflare_record.cdn_subdomain
```

### Move resource in state
```powershell
terraform state mv cloudflare_record.old cloudflare_record.new
```

### Import existing resource
```powershell
terraform import cloudflare_record.cdn_subdomain <record-id>
```

### Pull remote state locally
```powershell
terraform state pull > state.json
```

### Unlock state (if stuck)
```powershell
terraform force-unlock <lock-id>
```
**⚠️ Warning:** Only use if you're sure no one is running Terraform!

---

## State in GitHub Actions

Our workflows handle state automatically:

1. **Initialize backend:**
   ```yaml
   - name: Terraform Init
     run: terraform init
   ```

2. **AWS credentials provided:**
   ```yaml
   - name: Configure AWS Credentials
     uses: aws-actions/configure-aws-credentials@v4
     with:
       aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
       aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
   ```

3. **State pulled from S3 automatically**
4. **State pushed to S3 after changes**
5. **Locking handled by DynamoDB**

---

## Migrating State

### From Local to S3

1. Start with local state:
   ```hcl
   terraform {
     backend "local" {
       path = "terraform.tfstate"
     }
   }
   ```

2. Change to S3:
   ```hcl
   terraform {
     backend "s3" {
       bucket = "starbucks-terraform-state"
       key    = "cloudflare-cdn/test/terraform.tfstate"
       region = "us-east-1"
       encrypt = true
       dynamodb_table = "terraform-state-lock"
     }
   }
   ```

3. Run migration:
   ```powershell
   terraform init -migrate-state
   ```

4. Confirm: `yes`

5. Verify:
   ```powershell
   aws s3 ls s3://starbucks-terraform-state/cloudflare-cdn/test/
   ```

---

## State Backup Strategy

### S3 Backend
- ✅ **Versioning enabled:** Previous versions kept automatically
- ✅ **Can restore:** `aws s3api get-object-version`

### Recovery
```powershell
# List versions
aws s3api list-object-versions \
  --bucket starbucks-terraform-state \
  --prefix cloudflare-cdn/test/terraform.tfstate

# Restore specific version
aws s3api get-object \
  --bucket starbucks-terraform-state \
  --key cloudflare-cdn/test/terraform.tfstate \
  --version-id <version-id> \
  terraform.tfstate.backup
```

### Manual Backup
```powershell
# Before major changes
terraform state pull > backup-$(Get-Date -Format "yyyy-MM-dd").json
```

---

## Troubleshooting

### "Error acquiring the state lock"
**Cause:** Someone else is running Terraform, or previous run crashed

**Solution:**
1. Wait 2-3 minutes
2. If still locked: `terraform force-unlock <lock-id>`
3. Make sure no one else is running!

### "Backend initialization required"
**Cause:** Haven't run `terraform init` yet

**Solution:**
```powershell
terraform init
```

### "No state file found"
**Cause:** State file deleted or wrong backend config

**Solution:**
1. Check backend configuration
2. Verify S3 bucket/path
3. May need to import existing resources

### "State file is encrypted"
**Cause:** Using encrypted S3 bucket without proper permissions

**Solution:**
Check IAM permissions include `kms:Decrypt`

---

## Summary

| Backend | Best For | Cost | Complexity |
|---------|----------|------|------------|
| **Terraform Cloud** | Beginners, small teams | Free | Low |
| **AWS S3** | Most teams | ~$0.01/mo | Medium |
| **Azure Storage** | Azure users | ~$0.01/mo | Medium |
| **GCS** | GCP users | ~$0.01/mo | Medium |
| **Local** | Learning only | Free | Very Low |

**Our choice:** AWS S3 + DynamoDB for reliability and team collaboration.

---

## Additional Resources

- [Terraform State Documentation](https://www.terraform.io/docs/language/state/)
- [S3 Backend Documentation](https://www.terraform.io/docs/language/settings/backends/s3.html)
- [Terraform Cloud](https://www.terraform.io/cloud-docs)
