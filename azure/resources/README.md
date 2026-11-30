# Antigravity + Azure IaC Demo: Rapid Prompt-Driven Azure Provisioning

A 10–12 minute, prompt-driven live demo showing how **Antigravity** authors, validates, and deploys Azure infrastructure using **Bicep** and the **Azure CLI (`az`)**—moving from a multi-resource foundation to deeply configured, production-hardened individual resources, all using **fast-deploying Azure services**.

> **Note:** This repository directory contains only this demo guide. All IaC files (`*.bicep`, `*.bicepparam`) are generated live by Antigravity from the prompts below.

## What This Demo Showcases
- **Multi-resource scaffolding:** Turning a single natural-language prompt into a clean, modular Bicep deployment spanning networking, identity, logging, storage, and secrets.
- **In-depth resource hardening:** Going beyond defaults to configure RBAC, network ACLs, lifecycle management policies, key rotation policies, and diagnostic telemetry.
- **Agentic validation:** Running `az bicep lint`, `az bicep build`, and `az deployment group what-if` to preview and self-correct before provisioning.
- **Fast live execution:** Every resource in this demo deploys in **5–30 seconds**, keeping the live presentation snappy with no multi-minute waits.

---

## Resource Speed Reference

All resources in this demo were chosen specifically for rapid deployment:

| Azure Resource | Typical Deploy Time | Used In |
|---|---|---|
| Resource Group | ~2–5 sec | Prompt 1 |
| User-Assigned Managed Identity | ~5–10 sec | Prompts 1, 2, 3 |
| Virtual Network, Subnets & NSGs | ~10–15 sec | Prompts 1, 2, 3 |
| Log Analytics Workspace | ~15–25 sec | Prompts 1, 2, 3 |
| Azure Key Vault (with keys, secrets, RBAC, diagnostics) | ~15–25 sec | Prompts 1, 2 |
| Azure Storage Account (with lifecycle rules, containers, RBAC) | ~20–30 sec | Prompts 1, 3 |
| Diagnostic Settings & Role Assignments | ~5–10 sec | Prompts 2, 3 |

> **Intentionally excluded (too slow for live demos):** AKS, Azure SQL / PostgreSQL Flexible Server, Cosmos DB, Application Gateway, Azure Firewall, Azure Bastion, API Management, and Azure Cache for Redis.

---

## Pre-Demo Setup (Run Once Before Presenting)

1. Install (if needed) and verify the Azure CLI and Bicep CLI:
   - **macOS (Homebrew):**
     ```bash
     brew update && brew install azure-cli
     ```
   - **Ubuntu / Debian:**
     ```bash
     curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
     ```
   - **Windows (winget):**
     ```powershell
     winget install --exact --id Microsoft.AzureCLI
     ```
   - Verify both tools are available (install Bicep via `az bicep install` if missing):
     ```bash
     az --version
     az bicep version
     ```

2. Sign in to Azure and confirm the active subscription:
   ```bash
   az login
   az account show --output table
   ```

3. *(Optional)* Verify you have permissions to create Resource Groups, deploy resources, and assign RBAC roles (`Owner`, or `Contributor` + `User Access Administrator` on the subscription):
   ```bash
   SUB_ID=$(az account show --query id -o tsv)
   USER_ID=$(az ad signed-in-user show --query id -o tsv)
   az role assignment list \
     --assignee "$USER_ID" \
     --scope "/subscriptions/$SUB_ID" \
     --include-inherited \
     --query "[].{Role:roleDefinitionName, Scope:scope}" \
     --output table
   ```

4. Make sure your workspace only contains `README.md` (see **Teardown & Resetting the Demo** below if re-running).

---

## Live Demo Script (Prompt-Driven)

### Prompt 1: Multi-Resource Foundation (~3 min)
Start by generating and deploying a cohesive set of quick-to-deploy Azure resources in a single deployment.

Send this prompt to Antigravity:

> Create a modular Bicep project in this folder to deploy a quick-to-provision Azure foundation in `eastus2` inside a new resource group named `rg-agy-demo`.
>
> Resources to include:
> - A **User-Assigned Managed Identity** (`id-agy-demo`).
> - A **Log Analytics Workspace** (`law-agy-demo`) with `PerGB2018` SKU and 30-day retention.
> - A **Virtual Network** (`vnet-agy-demo`, `10.10.0.0/16`) with three subnets:
>   - `snet-app` (`10.10.1.0/24`)
>   - `snet-data` (`10.10.2.0/24`) with the `Microsoft.Storage` service endpoint enabled
>   - `snet-endpoints` (`10.10.3.0/24`) with the `Microsoft.KeyVault` service endpoint enabled
> - A **Network Security Group** (`nsg-agy-demo-app`) attached to `snet-app` allowing HTTPS (`443`) inbound from the VNet and denying all other inbound traffic.
> - A **Storage Account** (globally unique name using `uniqueString`, `Standard_LRS`, `StorageV2`) with a `demo-assets` blob container.
> - A **Key Vault** (globally unique name using `uniqueString`, `standard` SKU) with RBAC authorization enabled.
>
> Requirements:
> - Organize into `main.bicep`, `main.bicepparam`, and focused modules under `modules/`.
> - Apply consistent tags (`environment: demo`, `managed-by: bicep`, `owner: antigravity`) to all resources.
> - Output resource names and IDs so later deployments can reference them.
> - Run `az bicep lint` and `az bicep build` to fix any warnings, create the resource group, run `az deployment group what-if` to preview changes, and then deploy.

**Talking points while Antigravity works:**
- Antigravity decomposes the request into clean, reusable Bicep modules rather than one monolithic template.
- It automatically handles globally unique naming constraints (`uniqueString(resourceGroup().id)`) for Storage and Key Vault.
- It runs `az bicep lint` and `what-if` before touching Azure, catching issues before deployment.
- The entire 6+ resource foundation deploys in roughly 45–60 seconds.

**Quick verification (optional):**
```bash
az resource list --resource-group rg-agy-demo --output table
```

Or ask Antigravity to generate direct Azure Portal links for every deployed resource:

> For each resource, display the Azure Portal link to view it.

---

### Prompt 2: Deep Dive #1 — Production-Hardened Azure Key Vault (~3 min)
Now showcase deep, fine-grained configuration on a single fast-deploying resource: a dedicated **Azure Key Vault** wired into the VNet, Managed Identity, and Log Analytics Workspace from Prompt 1.

Send this prompt to Antigravity:

> Add a dedicated Bicep module (`modules/keyvault-hardened.bicep`) and wire it into `main.bicep` to deploy a second, production-hardened **Azure Key Vault** in `rg-agy-demo` with in-depth security, networking, lifecycle, and observability configuration:
>
> - **Authorization & Protection:**
>   - Use Azure RBAC (`enableRbacAuthorization: true`) — no legacy access policies.
>   - Enable soft-delete with a 7-day retention period.
>   - Add a boolean parameter `enablePurgeProtection` defaulting to `false` (with a comment explaining it should be `true` in production, kept `false` here so demo teardown is clean).
> - **Network Isolation:**
>   - Set `networkAcls.defaultAction` to `Deny` and `bypass` to `AzureServices`.
>   - Allow access from the `snet-endpoints` subnet created in Prompt 1.
>   - Automatically detect my current public IP (via `curl -s https://api.ipify.org`) and pass it as a parameter in `main.bicepparam` so management operations work from this machine.
> - **RBAC Integration:**
>   - Assign the `Key Vault Secrets User` built-in role (`4633458b-17de-408a-b874-0445c86b69e6`) to the `id-agy-demo` Managed Identity scoped to this Key Vault.
> - **Observability:**
>   - Configure a Diagnostic Setting (`diag-kv-hardened`) streaming `AuditEvent` logs and `AllMetrics` to the `law-agy-demo` Log Analytics Workspace.
> - **Seeded Cryptographic Material & Secrets:**
>   - Create an **RSA 2048-bit key** (`app-encryption-key`) with a key rotation policy that auto-rotates 30 days before expiry (`P90D` lifetime, `P30D` notify/rotate).
>   - Create two sample secrets (`db-connection-string` and `api-signing-key`) with `contentType` metadata and expiration attributes set 90 days out.
>
> Validate with `az bicep lint` and `az bicep build`, but do **not** deploy—I will run `what-if` and deploy manually after reviewing the changes.

**Talking points while Antigravity works:**
- Notice how Antigravity wires together cross-resource references (subnet ID, Managed Identity principal ID, Log Analytics Workspace ID) cleanly across modules.
- Highlight the built-in RBAC role GUID lookup, key rotation policy syntax, and diagnostic settings—things that typically require hunting through Azure docs.
- Even with all of this configuration, Key Vault still deploys in ~20 seconds.

**Run manually after reviewing the changes:**
```bash
# Preview changes
az deployment group what-if \
  --resource-group rg-agy-demo \
  --template-file main.bicep \
  --parameters main.bicepparam

# Deploy
az deployment group create \
  --name agy-kv-hardened \
  --resource-group rg-agy-demo \
  --template-file main.bicep \
  --parameters main.bicepparam
```

**Quick verification (optional):**
```bash
# Inspect Key Vault properties, network ACLs, and diagnostic settings
KV_NAME=$(az keyvault list -g rg-agy-demo --query "[?contains(name, 'hardened') || contains(name, 'sec')].name | [0]" -o tsv)
az keyvault show --name "$KV_NAME" --query "{rbac:properties.enableRbacAuthorization, softDeleteDays:properties.softDeleteRetentionInDays, networkAcls:properties.networkAcls}"
```

---

### Prompt 3: Deep Dive #2 — Zero-Trust Storage Account with Lifecycle & Data Protection (~3 min)
Next, demonstrate an in-depth **Azure Storage Account** setup featuring zero-trust authentication, data protection, automated tiering/lifecycle rules, multiple storage services, and telemetry.

Send this prompt to Antigravity:

> Add a dedicated Bicep module (`modules/storage-hardened.bicep`) and wire it into `main.bicep` to deploy a second, production-hardened **Azure Storage Account** (`Standard_LRS`, `StorageV2`) in `rg-agy-demo` with the following in-depth configuration:
>
> - **Zero-Trust Security:**
>   - Enforce `minimumTlsVersion: 'TLS1_2'` and `supportsHttpsTrafficOnly: true`.
>   - Disable public blob access (`allowBlobPublicAccess: false`).
>   - Disable Shared Key access (`allowSharedKeyAccess: false`) so all data-plane access requires Microsoft Entra ID / RBAC.
>   - Enable infrastructure encryption (`requireInfrastructureEncryption: true`).
> - **Data Protection (Blob Service Properties):**
>   - Enable blob versioning (`isVersioningEnabled: true`) and change feed (`changeFeed.enabled: true`).
>   - Enable blob soft delete (14-day retention) and container soft delete (7-day retention).
> - **Automated Lifecycle Management Policy (`managementPolicies`):**
>   - Rule 1 (`tier-raw-data`): For block blobs under `raw-data/`, move to `Cool` after 30 days, move to `Cold` after 90 days, and delete non-current versions after 180 days.
>   - Rule 2 (`purge-staging`): For block blobs under `staging/`, delete after 7 days since last modification.
> - **Data Services:**
>   - Create three private blob containers: `raw-data`, `processed`, and `staging`.
>   - Create a Storage Queue named `ingest-jobs`.
>   - Create a Storage Table named `auditmetadata`.
> - **Network Isolation & RBAC:**
>   - Set `networkAcls.defaultAction` to `Deny`, `bypass: 'AzureServices'`, and allow the `snet-data` subnet from Prompt 1.
>   - Assign `Storage Blob Data Contributor` (`ba92f5b4-2d11-453d-a403-e96b0029c9fe`) to the `id-agy-demo` Managed Identity scoped to this Storage Account.
> - **Observability:**
>   - Attach a Blob Service Diagnostic Setting streaming `StorageRead`, `StorageWrite`, and `StorageDelete` logs plus `Transaction` metrics to `law-agy-demo`.
>
> Validate with `az bicep lint` and `az bicep build`, but do **not** deploy—I will run `what-if` and deploy manually after reviewing the changes.

**Talking points while Antigravity works:**
- Point out the complexity of nesting `blobServices`, `queueServices`, `tableServices`, `managementPolicies`, and `diagnosticSettings` child resources in Bicep—Antigravity gets the resource hierarchy and API versions right on the first pass.
- Emphasize the real-world cost & security wins: Entra-only auth (`allowSharedKeyAccess: false`), automatic Cool/Cold tiering, and 7-day staging cleanup.
- Deployment completes in ~25–30 seconds.

**Run manually after reviewing the changes:**
```bash
# Preview changes
az deployment group what-if \
  --resource-group rg-agy-demo \
  --template-file main.bicep \
  --parameters main.bicepparam

# Deploy
az deployment group create \
  --name agy-storage-hardened \
  --resource-group rg-agy-demo \
  --template-file main.bicep \
  --parameters main.bicepparam
```

**Quick verification (optional):**
```bash
SA_NAME=$(az storage account list -g rg-agy-demo --query "[?allowSharedKeyAccess==\`false\`].name | [0]" -o tsv)
az storage account management-policy show --account-name "$SA_NAME" --resource-group rg-agy-demo --output json
```

---

### Prompt 4: Post-Deployment Audit & Summary (~1 min)
Wrap up by having Antigravity verify the live Azure environment and produce an executive summary of what was provisioned.

Send this prompt to Antigravity:

> Query `rg-agy-demo` using the Azure CLI and give me a concise verification table confirming:
> 1. Every deployed resource and its provisioning state.
> 2. That the hardened Key Vault has RBAC enabled, network ACLs set to `Deny`, and diagnostic settings active.
> 3. That the hardened Storage Account has `allowSharedKeyAccess: false`, blob versioning enabled, and both lifecycle management rules active.
> 4. Both RBAC role assignments attached to `id-agy-demo`.

---

## Teardown & Resetting the Demo

### 1. Delete Azure Resources
Delete the entire resource group asynchronously in one command:
```bash
az group delete --name rg-agy-demo --yes --no-wait
```

*(Optional)* If you plan to re-run the demo immediately in the same subscription with the same Key Vault names, purge the soft-deleted vaults after the resource group finishes deleting:
```bash
az keyvault list-deleted --query "[?properties.location=='eastus2'].name" -o tsv
# For each vault name returned:
# az keyvault purge --name <vault-name> --location eastus2
```

### 2. Reset Local Workspace
Wipe all generated Bicep files while keeping this `README.md`:
```bash
rm -rf main.bicep main.bicepparam modules
```
