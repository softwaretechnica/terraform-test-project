# Cloudflare CDN Infrastructure - Terraform

This repository manages Cloudflare CDN infrastructure for **starbucks.com** across three environments using Terraform and GitHub Actions.

## 📋 Overview

**Environments:**
- `test.cdn.starbucks.com` - Test environment
- `cert.cdn.starbucks.com` - Certification environment  
- `prod.cdn.starbucks.com` - Production environment

**Features:**
- ✅ Cloudflare DNS management
- ✅ CDN caching rules (aggressive, custom TTLs)
- ✅ Log exports to Datadog
- ✅ Log exports to Splunk
- ✅ Separate deployments per environment via GitHub Actions
- ✅ State management with AWS S3 backend
- ✅ Well-documented code for beginners

---

## 🏗️ Project Structure

```
TerraForm/
├── .github/
│   └── workflows/              # GitHub Actions CI/CD pipelines
│       ├── deploy-test.yml     # Deploy to TEST environment
│       ├── deploy-cert.yml     # Deploy to CERT environment
│       └── deploy-prod.yml     # Deploy to PRODUCTION environment
│
├── modules/
│   └── cloudflare-cdn/         # Reusable Terraform module
│       ├── main.tf             # Main resources (DNS, caching, logs)
│       ├── variables.tf        # Input variables
│       └── outputs.tf          # Output values
│
├── environments/
│   ├── test/                   # TEST environment config
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars.example
│   ├── cert/                   # CERT environment config
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars.example
│   └── prod/                   # PRODUCTION environment config
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars.example
│
└── .gitignore
```

---

## 🚀 Getting Started (For Beginners)

### Prerequisites

1. **Terraform** - [Download here](https://www.terraform.io/downloads)
2. **Azure CLI** - [Download here](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
3. **Cloudflare Account** - [Sign up](https://dash.cloudflare.com/sign-up)
4. **Azure Account** (for state storage) - [Sign up](https://azure.microsoft.com/free/)
5. **GitHub Account** - [Sign up](https://github.com/join)
6. **Datadog Account** (optional) - [Sign up](https://www.datadoghq.com/)
7. **Splunk Account** (optional) - [Sign up](https://www.splunk.com/)

---

## 📝 Step-by-Step Setup

### Step 1: Set Up State Storage (Azure Blob Storage)

Terraform needs a place to store its "state file" - a file that tracks what infrastructure exists.

#### Option A: Azure Blob Storage (Recommended)

1. **Create a Resource Group:**
   ```bash
   az group create --name terraform-state-rg --location eastus
   ```

2. **Create a Storage Account:**
   ```bash
   az storage account create \
     --name starbuckstfstate \
     --resource-group terraform-state-rg \
     --location eastus \
     --sku Standard_LRS \
     --encryption-services blob \
     --https-only true \
     --min-tls-version TLS1_2
   ```

3. **Create a Blob Container:**
   ```bash
   az storage container create \
     --name tfstate \
     --account-name starbuckstfstate \
     --auth-mode login
   ```

4. **Enable versioning (for state recovery):**
   ```bash
   az storage account blob-service-properties update \
     --account-name starbuckstfstate \
     --resource-group terraform-state-rg \
     --enable-versioning true
   ```

#### Option B: Terraform Cloud (Easier for beginners)

1. Go to [Terraform Cloud](https://app.terraform.io/)
2. Create an organization
3. Create workspaces: `starbucks-cdn-test`, `starbucks-cdn-cert`, `starbucks-cdn-prod`
4. In each environment's `main.tf`, uncomment the `cloud` block and comment out the `azurerm` backend

---

### Step 2: Get Cloudflare Credentials

1. **Get your Zone ID:**
   - Log in to [Cloudflare Dashboard](https://dash.cloudflare.com/)
   - Select your domain (starbucks.com)
   - Copy the **Zone ID** from the right sidebar

2. **Create an API Token:**
   - Go to [API Tokens](https://dash.cloudflare.com/profile/api-tokens)
   - Click "Create Token"
   - Use the "Edit zone DNS" template
   - Add these permissions:
     - Zone → DNS → Edit
     - Zone → Cache Purge → Purge
     - Zone → Logs → Read
   - Include your zone: `starbucks.com`
   - Copy the token (you'll only see it once!)

---

### Step 3: Set Up Azure Service Principal

Create a Service Principal for GitHub Actions to access Azure:

1. **Get your Azure Subscription ID:**
   ```bash
   az account show --query id -o tsv
   ```

2. **Create Service Principal:**
   ```bash
   az ad sp create-for-rbac \
     --name "terraform-github-actions" \
     --role Contributor \
     --scopes /subscriptions/<YOUR-SUBSCRIPTION-ID>/resourceGroups/terraform-state-rg \
     --sdk-auth
   ```

3. **Copy the entire JSON output** (it will look like this):
   ```json
   {
     "clientId": "00000000-0000-0000-0000-000000000000",
     "clientSecret": "your-secret-here",
     "subscriptionId": "00000000-0000-0000-0000-000000000000",
     "tenantId": "00000000-0000-0000-0000-000000000000"
   }
   ```

4. **Grant Storage Permissions:**
   ```bash
   az role assignment create \
     --assignee <SERVICE-PRINCIPAL-CLIENT-ID> \
     --role "Storage Blob Data Contributor" \
     --scope /subscriptions/<SUBSCRIPTION-ID>/resourceGroups/terraform-state-rg
   ```

---

### Step 4: Configure GitHub Secrets

Go to your GitHub repository → Settings → Secrets and variables → Actions → New repository secret

Add these secrets:

| Secret Name | Description | Example |
|-------------|-------------|---------|
| `CLOUDFLARE_API_TOKEN` | API token from Step 2 | `abc123...` |
| `CLOUDFLARE_ZONE_ID` | Zone ID from Step 2 | `xyz789...` |
| `AZURE_CREDENTIALS` | Azure Service Principal credentials (JSON) | `{"clientId":"..."}` |
| `ENABLE_DATADOG` | Enable Datadog logs | `true` or `false` |
| `DATADOG_API_KEY` | Datadog API key (if enabled) | `abc123...` |
| `ENABLE_SPLUNK` | Enable Splunk logs | `true` or `false` |
| `SPLUNK_TOKEN` | Splunk HEC token (if enabled) | `abc123...` |
| `SPLUNK_ENDPOINT` | Splunk HEC URL (if enabled) | `https://...` |

---

### Step 5: Local Testing (Optional)

Before using GitHub Actions, test locally:

1. **Navigate to an environment:**
   ```powershell
   cd environments\test
   ```

2. **Create your variables file:**
   ```powershell
   copy terraform.tfvars.example terraform.tfvars
   ```

3. **Edit `terraform.tfvars` with your values:**
   ```hcl
   cloudflare_zone_id    = "your-actual-zone-id"
   cloudflare_api_token  = "your-actual-token"
   enable_datadog        = true
   datadog_api_key       = "your-datadog-key"
   # ... etc
   ```

4. **Set environment variables:**
   ```powershell
   $env:CLOUDFLARE_API_TOKEN="your-token"
   ```

5. **Login to Azure:**
   ```powershell
   az login
   ```

6. **Initialize Terraform:**
   ```powershell
   terraform init
   ```

7. **See what will be created:**
   ```powershell
   terraform plan
   ```

8. **Create the infrastructure:**
   ```powershell
   terraform apply
   ```

9. **View the outputs:**
   ```powershell
   terraform output
   ```

---

## 🔄 Deploying with GitHub Actions

### Deploy to TEST

**Automatic:** Push changes to `main` branch
- Only runs `terraform plan` automatically
- Useful for seeing what would change

**Manual:** Use GitHub Actions
1. Go to your repo → Actions tab
2. Select "Deploy to TEST"
3. Click "Run workflow"
4. Choose action: `plan` or `apply`
5. Click "Run workflow"

### Deploy to CERT

1. Go to Actions → "Deploy to CERT"
2. Click "Run workflow"
3. Choose action: `plan` or `apply`
4. Click "Run workflow"
5. (Optional) Set up approval requirements in Settings → Environments

### Deploy to PRODUCTION

1. Go to Actions → "Deploy to PRODUCTION"
2. Click "Run workflow"
3. Choose action: `plan` or `apply`
4. Type `PRODUCTION` in the confirmation field
5. Click "Run workflow"
6. Approve the deployment (if environment protection is configured)

---

## 🎯 What Gets Created

For each environment, Terraform creates:

1. **DNS Record** - A CNAME record for the subdomain (e.g., `test.cdn.starbucks.com`)
   - Proxied through Cloudflare (orange cloud ☁️)

2. **Page Rules** - Two caching rules:
   - **Rule 1:** Cache everything on the subdomain
   - **Rule 2:** Aggressive caching for static assets (images, CSS, JS)

3. **Log Export Jobs** (optional):
   - **Datadog:** Sends HTTP request logs to Datadog
   - **Splunk:** Sends HTTP request logs to Splunk HEC

---

## ⚙️ Configuration Details

### Caching Settings by Environment

| Environment | Browser Cache TTL | Edge Cache TTL | SSL Mode |
|-------------|-------------------|----------------|----------|
| **TEST** | 1 hour | 30 minutes | Full |
| **CERT** | 2 hours | 1 hour | Full |
| **PROD** | 4 hours | 2 hours | Strict |

### Log Fields Exported

The following fields are sent to Datadog and Splunk:
- Client IP, Country, Device Type
- Request method, path, protocol
- Response status, bytes
- Cache status
- Bot score
- WAF actions
- And more...

---

## 🔒 Security Best Practices

1. **Never commit secrets to git**
   - Use GitHub Secrets for sensitive values
   - The `.gitignore` excludes `terraform.tfvars`

2. **Use least-privilege API tokens**
   - Create Cloudflare tokens with only needed permissions
   - Don't use Global API Key

3. **Enable state locking**
   - The S3 backend uses DynamoDB for locking
   - Prevents concurrent modifications

4. **Protect production deployments**
   - Set up GitHub Environment protection rules
   - Require manual approval for production

---

## 🛠️ Common Commands

### Initialize Terraform
```powershell
terraform init
```

### See what will change
```powershell
terraform plan
```

### Apply changes
```powershell
terraform apply
```

### Destroy everything (careful!)
```powershell
terraform destroy
```

### Format code
```powershell
terraform fmt -recursive
```

### Validate syntax
```powershell
terraform validate
```

### Show current state
```powershell
terraform show
```

### List resources
```powershell
terraform state list
```

---

## 📚 Understanding the Code

### Module Structure

The `modules/cloudflare-cdn` folder contains reusable code:
- **`main.tf`** - Creates the actual resources (DNS, caching, logs)
- **`variables.tf`** - Defines inputs the module accepts
- **`outputs.tf`** - Defines values the module returns

### Environment Structure

Each environment folder (`test`, `cert`, `prod`) contains:
- **`main.tf`** - Calls the module with environment-specific settings
- **`variables.tf`** - Defines what secrets/values are needed
- **`outputs.tf`** - Shows useful information after deployment

### How It Works

1. You run Terraform in an environment folder
2. Terraform reads `main.tf` and sees the module call
3. It loads the module from `modules/cloudflare-cdn`
4. The module creates Cloudflare resources
5. Terraform stores the state in S3 (or Terraform Cloud)
6. Outputs are displayed (like the CDN hostname)

---

## 🐛 Troubleshooting

### Error: "Invalid credentials"
- Check your `CLOUDFLARE_API_TOKEN` is correct
- Verify the token has proper permissions

### Error: "Zone not found"
- Verify `CLOUDFLARE_ZONE_ID` is correct
- Check the zone exists in your Cloudflare account

### Error: "Backend initialization required"
- Run `terraform init` first
- Check AWS credentials if using S3 backend

### Error: "State locked"
- Someone else is running Terraform
- Wait for them to finish, or force unlock (careful!)

### Logs not appearing in Datadog/Splunk
- Check API keys are correct
- Verify endpoints are accessible
- Check Cloudflare Logpush job status in dashboard

---

## 🔄 Updating Infrastructure

### To add a new feature:

1. Modify the code in `modules/cloudflare-cdn/main.tf`
2. Test locally in TEST environment:
   ```powershell
   cd environments\test
   terraform plan
   terraform apply
   ```
3. Commit and push to GitHub
4. Deploy to CERT for validation
5. Deploy to PRODUCTION

### To change caching rules:

Edit the environment's `main.tf` and adjust:
- `cache_level`
- `browser_cache_ttl`
- `edge_cache_ttl`

---

## 📖 Learn More

- [Terraform Documentation](https://www.terraform.io/docs)
- [Cloudflare Terraform Provider](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs)
- [Cloudflare Caching Best Practices](https://developers.cloudflare.com/cache/)
- [Cloudflare Logpush](https://developers.cloudflare.com/logs/logpush/)

---

## 🤝 Contributing

1. Create a feature branch
2. Make your changes
3. Test in TEST environment
4. Create a pull request
5. After approval, deploy to CERT then PROD

---

## 📞 Support

For questions or issues:
1. Check this README first
2. Review the Terraform documentation
3. Check Cloudflare documentation
4. Contact your infrastructure team

---

## 📄 License

[Add your license here]

---

**Happy deploying! 🚀**
