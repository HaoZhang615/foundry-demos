# Infrastructure as Code - Bicep Deployment

This directory contains the Bicep templates for deploying the Azure resources required for the Microsoft Foundry IaC and IT Operations demo.

## What Gets Deployed

The `main.bicep` template deploys a Microsoft Foundry environment with Foundry IQ support using the new `CognitiveServices/accounts` architecture plus Azure AI Search for knowledge base indexing.

1. **AI Foundry Resource** (`Microsoft.CognitiveServices/accounts` — kind: `AIServices`)
   - Main AI Services account with project management enabled (`allowProjectManagement: true`)
   - Hosts model deployments and serves as the parent for Foundry projects
   - SystemAssigned managed identity; custom subdomain for endpoint routing
   - API version: `2025-04-01-preview`

2. **Foundry Project** (`Microsoft.CognitiveServices/accounts/projects`)
   - Developer workspace nested under the AI Foundry resource
   - Groups agents, evaluations, files, and conversations
   - Own SystemAssigned managed identity
   - API version: `2025-04-01-preview`

3. **Model Deployment** (`Microsoft.CognitiveServices/accounts/deployments`)
   - gpt-4.1-mini deployment attached to the AI Foundry resource
   - Configurable SKU (Standard or GlobalStandard) and capacity (TPM)
   - API version: `2024-10-01`

4. **RBAC: Cognitive Services OpenAI User** (`Microsoft.Authorization/roleAssignments`)
   - Grants the deploying user data-plane access for chat completions, embeddings, and inference
   - Required for `DefaultAzureCredential` token-based authentication
   - Role GUID: `5e0bd9bd-7b93-4f28-af87-19fc36ad61bd`
   - API version: `2022-04-01`

5. **RBAC: Cognitive Services OpenAI Contributor** (`Microsoft.Authorization/roleAssignments`)
   - Grants the deploying user data-plane access for agent creation, vector stores, and file uploads
   - Role GUID: `a001fd3d-188f-4b5d-821b-7da978bf7442`
   - API version: `2022-04-01`

6. **RBAC: Azure AI Developer** (`Microsoft.Authorization/roleAssignments`)
   - Required for the Foundry project endpoint's CheckAccess authorization layer
   - Enables `Projects_OpenAI_ChatCompletions_Create` and other project-scoped operations
   - Role GUID: `64702f94-c441-49e6-a78b-ef80e0188fee`
   - API version: `2022-04-01`

7. **RBAC: Azure AI User** (`Microsoft.Authorization/roleAssignments`)
   - Data-plane access for new AIServices + project resource type (inference, agents, etc.)
   - Role GUID: `53ca6127-db72-4b80-b1b0-d745d6d5456d`
   - API version: `2022-04-01`

8. **Azure AI Search** (`Microsoft.Search/searchServices`)
   - Provides vector and semantic search for Foundry IQ knowledge bases
   - Basic SKU with AAD-based authentication (`aadOrApiKey` with bearer challenge)
   - SystemAssigned managed identity
   - API version: `2024-06-01-preview`

9. **Embedding Model Deployment** (`Microsoft.CognitiveServices/accounts/deployments`)
   - text-embedding-3-large deployment for Foundry IQ document vectorization
   - Standard SKU, 30K TPM capacity
   - Deployed after the chat model (sequential dependency)
   - API version: `2024-10-01`

10. **RBAC: Search Index Data Contributor** (`Microsoft.Authorization/roleAssignments`)
    - Grants the deploying user permission to create/manage search indexes and upload documents
    - Required for Foundry IQ index setup from the notebook
    - Role GUID: `8ebe5a00-799e-43f5-93ac-243d3dce84a7`
    - Scoped to: AI Search resource

11. **RBAC: Search Service Contributor** (`Microsoft.Authorization/roleAssignments`)
    - Grants the deploying user permission to configure the search service
    - Role GUID: `7ca78c08-252a-4471-8644-bb5ff32d4ba0`
    - Scoped to: AI Search resource

12. **RBAC: Search Index Data Reader** (`Microsoft.Authorization/roleAssignments`)
    - Assigned to the **Foundry Project managed identity** (not the user)
    - Allows the project to query Foundry IQ indexes at runtime
    - Role GUID: `1407120a-92aa-4202-b7e9-c0e197c71c8f`
    - Scoped to: AI Search resource; Principal type: `ServicePrincipal`
## Architecture Diagram

```
┌──────────────────────────────────────────────────────────────┐
│                      Resource Group                          │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐    │
│  │   AI Foundry Resource                                │    │
│  │   (Microsoft.CognitiveServices/accounts)             │    │
│  │   kind: AIServices                                   │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐  │    │
│  │  │   Foundry Project                              │  │    │
│  │  │   (accounts/projects)                          │  │    │
│  │  │   • Agent workspace                            │  │    │
│  │  │   • Evaluations, files, conversations          │  │    │
│  │  └────────────────┬───────────────────────────────┘  │    │
│  │                   │ MI queries indexes                │    │
│  │  ┌────────────────┼───────────────────────────────┐  │    │
│  │  │   Model Deployments                            │  │    │
│  │  │   (accounts/deployments)                       │  │    │
│  │  │   • gpt-4.1-mini (2025-04-14) — 30K TPM       │  │    │
│  │  │   • text-embedding-3-large — 30K TPM           │  │    │
│  │  └────────────────────────────────────────────────┘  │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐  │    │
│  │  │   RBAC (on AI Services)                        │  │    │
│  │  │   • Cognitive Services OpenAI User             │  │    │
│  │  │   • Cognitive Services OpenAI Contributor      │  │    │
│  │  │   • Azure AI Developer                        │  │    │
│  │  │   • Azure AI User                             │  │    │
│  │  └────────────────────────────────────────────────┘  │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌──────────────────────┼───────────────────────────────┐    │
│  │   Azure AI Search    ▼ (Foundry IQ)                  │    │
│  │   (Microsoft.Search/searchServices)                  │    │
│  │   SKU: basic                                         │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐  │    │
│  │  │   RBAC (on AI Search)                          │  │    │
│  │  │   • Search Index Data Contributor (user)       │  │    │
│  │  │   • Search Service Contributor (user)          │  │    │
│  │  │   • Search Index Data Reader (project MI)      │  │    │
│  │  └────────────────────────────────────────────────┘  │    │
│  └──────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

## Parameters

The deployment can be customized via `main.parameters.json`:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `location` | Resource Group location | Azure region for all resources |
| `aiFoundryName` | `fndryiac` | Base name for the AI Foundry account (max 9 chars; a unique 6-char suffix is appended) |
| `projectName` | `iac-ops-demo` | Name for the Foundry project |
| `modelDeploymentName` | `gpt-4.1-mini` | Name of the model deployment |
| `modelName` | `gpt-4.1-mini` | OpenAI model to deploy |
| `modelVersion` | `2025-04-14` | Model version |
| `modelSkuName` | `Standard` | Deployment SKU (`Standard` or `GlobalStandard`) |
| `modelCapacity` | `30` | Capacity in thousands of tokens per minute (TPM) |
| `principalId` | _(required)_ | Principal ID of the deploying user (from `az ad signed-in-user show --query id -o tsv`) |
| `embeddingDeploymentName` | `text-embedding-3-large` | Name of the embedding model deployment (for Foundry IQ vectorization) |

## Deployment Commands

### Using Azure CLI

```bash
# Create resource group
az group create \
  --name rg-foundry-iac-ops \
  --location eastus

# Deploy infrastructure (principalId is required for RBAC)
az deployment group create \
  --resource-group rg-foundry-iac-ops \
  --template-file main.bicep \
  --parameters main.parameters.json \
  --parameters principalId=$(az ad signed-in-user show --query id -o tsv)

# Get outputs
az deployment group show \
  --resource-group rg-foundry-iac-ops \
  --name main \
  --query properties.outputs
```

### Using Azure Developer CLI (azd)

```bash
# Set your principal ID (required for RBAC role assignments)
azd env set AZURE_PRINCIPAL_ID $(az ad signed-in-user show --query id -o tsv)

# From the repository root
azd up
```

### Using the Notebook (Recommended)

The notebook automates the entire deployment process:
1. Authenticates with Azure
2. Creates the resource group
3. Deploys all resources
4. Retrieves outputs
5. Saves configuration to `.env` file

## Outputs

The deployment provides these outputs for use in your applications:

| Output | Description |
|--------|-------------|
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `AZURE_RESOURCE_GROUP` | Resource group name |
| `AZURE_LOCATION` | Azure region |
| `AZURE_AI_PROJECT_ENDPOINT` | Project endpoint for `azure-ai-projects` SDK v2.x (`https://<account>.services.ai.azure.com/api/projects/<project>`) |
| `AZURE_AI_MODEL_DEPLOYMENT_NAME` | Model deployment name |
| `AZURE_AI_SERVICES_ENDPOINT` | AI Services endpoint (OpenAI-compatible) |
| `AZURE_AI_FOUNDRY_NAME` | AI Foundry account name |
| `AZURE_AI_PROJECT_NAME` | Foundry project name |
| `AZURE_AI_SEARCH_ENDPOINT` | AI Search endpoint (`https://<name>.search.windows.net`) |
| `AZURE_AI_SEARCH_NAME` | AI Search service name |
| `AZURE_AI_EMBEDDING_DEPLOYMENT_NAME` | Embedding model deployment name |

## Cost Estimation

Daily cost estimates (East US region, as of 2025):

| Resource | SKU | Est. Daily Cost |
|----------|-----|-----------------|
| AI Foundry Resource (AI Services) | S0 | ~$0.00 (no fixed charge) |
| gpt-4.1-mini Model Deployment | Standard, 30K TPM | Usage-based (~$2.50-5.00/1M tokens) |
| text-embedding-3-large Deployment | Standard, 30K TPM | Usage-based (~$0.13/1M tokens) |
| Azure AI Search | Basic | ~$7.37/day (~$221/month) |
| **Total Fixed** | | **~$7.37/day** |

> **Note**: OpenAI token costs are usage-based and vary with prompt and completion length. The AI Search basic tier has a fixed monthly cost. There is no fixed daily charge for the AI Services account or the project resource itself.

## Security Considerations

The deployed infrastructure follows security best practices:

- ✅ SystemAssigned managed identity on both the account and the project
- ✅ Network ACLs configured (default action: `Allow`; restrict to specific VNets/IPs for production)
- ✅ `disableLocalAuth` is available as a parameter to enforce Entra ID-only authentication
- ✅ Custom subdomain enables private endpoint routing
- ✅ No shared keys or connection strings required — use `DefaultAzureCredential` with the project endpoint
- ✅ Data-plane RBAC roles assigned to deploying user (Cognitive Services OpenAI User + Contributor, Search Index Data Contributor + Service Contributor) — no shared keys needed
- ✅ AI Search uses AAD authentication with bearer challenge fallback
- ✅ Project managed identity gets Search Index Data Reader for runtime queries (principle of least privilege)

## Cleanup

To delete all resources:

```bash
# Delete the entire resource group
az group delete --name rg-foundry-iac-ops --yes --no-wait
```

Or use the cleanup cell in the notebook to remove individual agents and data while keeping infrastructure.

## Customization

### Deploy to a Different Region

Edit `main.parameters.json` or pass as parameter:
```bash
az deployment group create \
  --resource-group rg-foundry-iac-ops \
  --template-file main.bicep \
  --parameters main.parameters.json \
  --parameters location=westus2
```

### Use a Different Model

Update the model parameters:
```json
{
  "modelName": { "value": "gpt-4.1-mini-mini" },
  "modelVersion": { "value": "2024-07-18" },
  "modelCapacity": { "value": 50 }
}
```

### Use GlobalStandard SKU for Higher Throughput

For production workloads requiring global routing:
```json
{
  "modelSkuName": { "value": "GlobalStandard" },
  "modelCapacity": { "value": 100 }
}
```

## Troubleshooting

### Deployment Failures

1. **Quota Issues**: Check your Azure OpenAI quota in the region
   ```bash
   az cognitiveservices usage list \
     --location eastus \
     --query "[?resourceType=='Microsoft.CognitiveServices/accounts']"
   ```

2. **Name Conflicts**: The account name is derived from `aiFoundryName` + a 6-character unique suffix based on the resource group ID. If conflicts persist, change `aiFoundryName` in `main.parameters.json`.

3. **Permission Issues**: Ensure you have Owner or Contributor role on the subscription. The `2025-04-01-preview` API requires the `Microsoft.CognitiveServices` resource provider to be registered.

4. **Preview API Availability**: The `accounts/projects` resource type requires API version `2025-04-01-preview`. Confirm the provider is available in your target region.

5. **"API operation not supported for token authentication"**: This error means RBAC data-plane roles are missing on the AI Services resource. Ensure `principalId` was set correctly and redeploy. Role propagation can take 5-10 minutes after deployment.

### Verification

After deployment, verify resources:
```bash
# List all resources in the group
az resource list \
  --resource-group rg-foundry-iac-ops \
  --output table

# Show the AI Foundry account and its endpoint
az cognitiveservices account show \
  --name <aiFoundryName> \
  --resource-group rg-foundry-iac-ops \
  --query "{endpoint:properties.endpoint, kind:kind}"
```

## Support

For issues with:
- **Bicep syntax**: See [Bicep documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- **Azure resources**: Check [Azure documentation](https://learn.microsoft.com/azure/)
- **Microsoft Foundry**: Visit [Foundry documentation](https://learn.microsoft.com/azure/foundry/)
