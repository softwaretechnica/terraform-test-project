# ============================================================
# GitHub Actions Setup Guide
# ============================================================

This guide explains how to set up automated deployments with GitHub Actions.

## Overview

We have 3 separate workflows:
- `deploy-test.yml` - Deploys to TEST environment
- `deploy-cert.yml` - Deploys to CERT environment
- `deploy-prod.yml` - Deploys to PRODUCTION environment

Each workflow can:
- **Plan** - Preview changes without applying them
- **Apply** - Create/update infrastructure
- **Destroy** - Delete infrastructure

---

## Prerequisites

1. ✅ GitHub repository with this code
2. ✅ Azure account (for Blob Storage state storage)
3. ✅ Cloudflare credentials
4. ✅ (Optional) Datadog/Splunk accounts

---

## Step 1: Create GitHub Secrets

Secrets store sensitive values that workflows need.

### Go to Repository Settings

1. Navigate to your GitHub repository
2. Click **Settings** (top menu)
3. Click **Secrets and variables** → **Actions** (left sidebar)
4. Click **New repository secret** button

### Required Secrets

| Secret Name | Where to Get It | Example | Required? |
|-------------|-----------------|---------|-----------|
| `CLOUDFLARE_API_TOKEN` | Cloudflare Dashboard → Profile → API Tokens | `abc123def456...` | ✅ Yes |
| `CLOUDFLARE_ZONE_ID` | Cloudflare Dashboard → Domain → Overview | `xyz789abc123...` | ✅ Yes |
| `AZURE_CREDENTIALS` | Azure Service Principal (see below) | `{"clientId":"..."}` | ✅ Yes (if using Azure) |
| `ENABLE_DATADOG` | N/A - You choose | `true` or `false` | ❌ No (default: false) |
| `DATADOG_API_KEY` | Datadog → Organization Settings → API Keys | `abc123def456...` | ❌ Only if enabling Datadog |
| `ENABLE_SPLUNK` | N/A - You choose | `true` or `false` | ❌ No (default: false) |
| `SPLUNK_TOKEN` | Splunk → Settings → Data Inputs → HTTP Event Collector | `abc123def456...` | ❌ Only if enabling Splunk |
| `SPLUNK_ENDPOINT` | Your Splunk instance | `https://splunk.example.com:8088/services/collector/raw` | ❌ Only if enabling Splunk |

### Getting Cloudflare Credentials

**Zone ID:**
1. Log in to https://dash.cloudflare.com
2. Click on your domain (starbucks.com)
3. Scroll down on the Overview page
4. Copy **Zone ID** from the API section (right side)

**API Token:**
1. Go to https://dash.cloudflare.com/profile/api-tokens
2. Click **Create Token**
3. Click **Use template** next to "Edit zone DNS"
4. Configure permissions:
   - Zone → DNS → Edit
   - Zone → Cache Purge → Purge
   - Zone → Logs → Read
5. Zone Resources: Include → Specific zone → starbucks.com
6. Click **Continue to summary** → **Create Token**
7. Copy the token immediately (shown only once!)

### Getting Azure Credentials

**For Azure Blob Storage Backend:**

1. **Get your Subscription ID:**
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

3. **Copy the entire JSON output:**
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
     --scope /subscriptions/<SUBSCRIPTION-ID>/resourceGroups/terraform-state-rg/providers/Microsoft.Storage/storageAccounts/starbuckstfstate
   ```

5. **Add the JSON to GitHub Secrets as `AZURE_CREDENTIALS`**

---

## Step 2: Understanding the Workflows

### Test Environment (`deploy-test.yml`)

**Triggers:**
- ✅ Manual dispatch (click button in Actions tab)
- ✅ Automatic on push to `main` branch (plan only)

**Behavior:**
- Runs `terraform plan` to preview changes
- Can apply or destroy with manual trigger
- Fastest iteration for testing

**Usage:**
```yaml
# Triggered by:
git push origin main  # Auto-runs plan only

# Or manually:
Actions → Deploy to TEST → Run workflow
```

### Cert Environment (`deploy-cert.yml`)

**Triggers:**
- ✅ Manual dispatch only

**Behavior:**
- Requires manual trigger
- Can use environment protection (optional)
- For certification/staging testing

### Production Environment (`deploy-prod.yml`)

**Triggers:**
- ✅ Manual dispatch only
- ✅ Requires typing "PRODUCTION" to confirm

**Behavior:**
- Extra safety confirmation required
- Should have environment protection enabled
- Most restrictive workflow

**Safety Features:**
1. Validation job checks confirmation text
2. Requires manual approval (if configured)
3. Separate job for validation

---

## Step 3: Configure Environment Protection (Optional but Recommended)

This adds manual approval requirements for CERT and PROD deployments.

### Enable for CERT

1. Go to repository **Settings**
2. Click **Environments** (left sidebar)
3. Click **New environment**
4. Name: `cert`
5. Check **Required reviewers**
6. Add reviewer usernames (e.g., your DevOps team)
7. Click **Save protection rules**

### Enable for PRODUCTION

1. Click **New environment**
2. Name: `production`
3. Check **Required reviewers**
4. Add reviewers (should be senior team members)
5. **Recommended:** Check "Prevent self-review"
6. **Optional:** Set deployment branches (e.g., only `main`)
7. Click **Save protection rules**

**Result:** Now when someone runs the workflow, it will pause and wait for approval!

---

## Step 4: Run Your First Workflow

### Deploy to TEST

1. **Go to Actions Tab**
   - Navigate to your repository
   - Click **Actions** (top menu)

2. **Select Workflow**
   - Click **Deploy to TEST** (left sidebar)

3. **Run Workflow**
   - Click **Run workflow** button (right side)
   - Choose action: **plan** (to preview changes)
   - Click green **Run workflow** button

4. **Watch Progress**
   - Click on the running workflow
   - Expand each step to see details
   - Review the Terraform plan output

5. **Apply Changes** (if plan looks good)
   - Click **Run workflow** again
   - Choose action: **apply**
   - Click **Run workflow**
   - Wait for completion

6. **View Outputs**
   - Expand the "Terraform Output" step
   - See your CDN hostname and other info

---

## Step 5: Understanding Workflow Steps

Each workflow follows this sequence:

### 1. Checkout Code
```yaml
- name: Checkout Code
  uses: actions/checkout@v4
```
Downloads your repository code to the runner.

### 2. Setup Terraform
```yaml
- name: Setup Terraform
  uses: hashicorp/setup-terraform@v3
  with:
    terraform_version: 1.6.0
```
Installs Terraform CLI on the runner.

### 3. Azure Login
```yaml
- name: Azure Login
  uses: azure/login@v1
  with:
    creds: ${{ secrets.AZURE_CREDENTIALS }}
```
Sets up Azure access for Blob Storage state storage.

### 4. Terraform Init
```yaml
- name: Terraform Init
  run: terraform init
```
Initializes Terraform, downloads providers, sets up backend.

### 5. Terraform Validate
```yaml
- name: Terraform Validate
  run: terraform validate
```
Checks configuration syntax is correct.

### 6. Terraform Plan
```yaml
- name: Terraform Plan
  run: terraform plan -out=tfplan
```
Creates execution plan showing what will change.

### 7. Terraform Apply (conditional)
```yaml
- name: Terraform Apply
  if: github.event.inputs.action == 'apply'
  run: terraform apply -auto-approve tfplan
```
Applies changes only if action is "apply".

---

## Step 6: Workflow Concurrency

We use concurrency groups to prevent conflicts:

```yaml
concurrency:
  group: test-deployment
  cancel-in-progress: false
```

**What this does:**
- Only one TEST deployment can run at a time
- If another starts, it waits for the first to finish
- Prevents state conflicts

**Per Environment:**
- TEST: `group: test-deployment`
- CERT: `group: cert-deployment`
- PROD: `group: prod-deployment`

**Result:** Each environment is independent, but can't deploy to same environment simultaneously.

---

## Step 7: Monitoring Workflows

### View Running Workflows

1. Go to **Actions** tab
2. See all workflows and their status:
   - 🟡 Yellow dot = In progress
   - ✅ Green check = Success
   - ❌ Red X = Failed
   - ⏸️ Gray = Waiting for approval

### View Logs

1. Click on a workflow run
2. Click on the job name
3. Expand each step to see detailed logs
4. Look for:
   - Terraform plan output
   - Resource changes
   - Error messages

### Download Logs

1. Click on workflow run
2. Click ⋯ (three dots) → **Download log archive**
3. Extract and review offline

---

## Step 8: Workflow Best Practices

### Development Workflow

```
1. Make changes locally
2. Test in TEST environment:
   - Run workflow with action="plan"
   - Review changes
   - Run workflow with action="apply"
3. Test in CERT environment:
   - Run workflow with action="apply"
   - Validate functionality
4. Deploy to PRODUCTION:
   - Run workflow with action="plan"
   - Get approval
   - Run workflow with action="apply"
```

### Git Workflow

```
main branch (protected)
  ├── feature/new-caching-rule (branch)
  │   ├── Make changes
  │   ├── Test locally
  │   ├── Push to branch
  │   ├── Test in TEST via GitHub Actions
  │   ├── Create Pull Request
  │   └── Merge to main
  └── Trigger TEST deployment automatically
      └── Manually deploy to CERT → PROD
```

### Protection Rules

**Recommended:**
1. Protect `main` branch
   - Require pull request reviews
   - Require status checks to pass
2. Protect PROD environment
   - Require approvals from 2+ reviewers
   - Restrict to `main` branch only
3. Limit who can approve PROD deployments

---

## Troubleshooting

### Workflow fails with "Invalid credentials"

**Check:**
- Are secrets set correctly?
- Are secret names spelled exactly right?
- Try re-creating the API token with proper permissions

**Fix:**
1. Go to Settings → Secrets
2. Edit `CLOUDFLARE_API_TOKEN`
3. Generate new token with proper permissions
4. Update secret value

### Workflow fails with "Backend initialization failed"

**Check:**
- Do AWS credentials work?
- Does S3 bucket exist?
- Does DynamoDB table exist?

**Fix:**
```powershell
# Test AWS credentials locally
aws s3 ls s3://starbucks-terraform-state

# Verify DynamoDB table
aws dynamodb describe-table --table-name terraform-state-lock
```

### Workflow stuck "Waiting for approval"

**This is normal if you configured environment protection!**

**To approve:**
1. Click on the workflow run
2. Click **Review deployments**
3. Select environment(s) to approve
4. Click **Approve and deploy**

### "Error acquiring the state lock"

**Cause:** Another workflow is running or previous run crashed

**Fix:**
1. Wait 2-3 minutes
2. Check if another workflow is running
3. If still locked, run locally: `terraform force-unlock <lock-id>`

### Variables not being passed correctly

**Check workflow step:**
```yaml
-var="cloudflare_zone_id=${{ secrets.CLOUDFLARE_ZONE_ID }}"
```

**Make sure:**
- Secret name matches exactly (case-sensitive!)
- No typos in variable names
- Secrets are set in repository settings

---

## Advanced: Customizing Workflows

### Add Slack Notifications

```yaml
- name: Notify Slack
  if: always()
  uses: 8398a7/action-slack@v3
  with:
    status: ${{ job.status }}
    webhook_url: ${{ secrets.SLACK_WEBHOOK }}
```

### Add PR Comments with Plan Output

```yaml
- name: Comment Plan on PR
  uses: actions/github-script@v6
  if: github.event_name == 'pull_request'
  with:
    script: |
      const output = `#### Terraform Plan 📖
      \`\`\`
      ${{ steps.plan.outputs.stdout }}
      \`\`\``;
      github.rest.issues.createComment({
        issue_number: context.issue.number,
        owner: context.repo.owner,
        repo: context.repo.repo,
        body: output
      });
```

### Add Drift Detection (Scheduled)

```yaml
name: Detect Configuration Drift
on:
  schedule:
    - cron: '0 8 * * 1'  # Every Monday at 8am
jobs:
  drift:
    runs-on: ubuntu-latest
    steps:
      # ... same setup steps ...
      - name: Check for Drift
        run: |
          terraform plan -detailed-exitcode
          # Exit code 2 = drift detected
```

---

## Security Considerations

### ✅ Do's

- Store all secrets in GitHub Secrets
- Use environment protection for PROD
- Require manual approvals
- Use least-privilege AWS IAM policies
- Regularly rotate API tokens
- Enable S3 bucket versioning
- Use encrypted S3 buckets

### ❌ Don'ts

- Don't commit secrets to code
- Don't share API tokens in chat/email
- Don't bypass approval requirements
- Don't use personal AWS credentials
- Don't disable state locking
- Don't run workflows without reviewing plan first

---

## Summary Checklist

- [ ] All GitHub Secrets configured
- [ ] S3 bucket and DynamoDB table created
- [ ] TEST workflow runs successfully
- [ ] CERT workflow runs successfully
- [ ] PROD workflow runs successfully
- [ ] Environment protection enabled for CERT
- [ ] Environment protection enabled for PROD
- [ ] Team members added as required reviewers
- [ ] Main branch protected
- [ ] Workflows tested with plan action
- [ ] Workflows tested with apply action

---

## Additional Resources

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [GitHub Environments](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment)
- [Terraform in CI/CD](https://www.terraform.io/docs/cloud/guides/recommended-practices/part1.html)
- [Securing GitHub Actions](https://docs.github.com/en/actions/security-guides)

---

**Your GitHub Actions CI/CD is ready! 🚀**
