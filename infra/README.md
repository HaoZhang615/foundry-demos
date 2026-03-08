# Infrastructure as Code - Bicep Deployment

This directory contains the Bicep templates for deploying all required Azure resources for the Microsoft Foundry IaC and IT Operations demo.

## What Gets Deployed

The `main.bicep` template deploys a complete Microsoft Foundry environment:

### Core AI Services

1. **Foundry Project** (`Microsoft.MachineLearningServices/workspaces` - kind: Project)
  - Your working environment for agents and applications
  - Standalone project with its own storage, key vault, and telemetry
  - Isolated workspace for development

2. **Azure OpenAI Service** (`Microsoft.CognitiveServices/accounts`)
   - GPT-4o model deployment (30K TPM capacity)
   - Endpoint configured as a connection in the AI Project
   - Ready for agent conversations and completions

### Data & Search Services

3. **Azure AI Search** (`Microsoft.Search/searchServices`)
   - Vector search capabilities for RAG scenarios
   - Configured as a connection for Foundry IQ
   - Basic SKU (suitable for demos, upgrade for production)

4. **Storage Account** (`Microsoft.Storage/storageAccounts`)
   - Stores agent files, datasets, and artifacts
   - Standard LRS (Locally Redundant Storage)
   - Secure with HTTPS-only access

### Observability

5. **Log Analytics Workspace** (`Microsoft.OperationalInsights/workspaces`)
   - Centralized logging and analytics
   - 30-day retention period

6. **Application Insights** (`Microsoft.Insights/components`)
   - Agent tracing and telemetry
   - Connected to Log Analytics
   - Enables distributed tracing with OpenTelemetry

### Security

7. **Key Vault** (`Microsoft.KeyVault/vaults`)
   - Stores secrets and connection credentials
   - RBAC-enabled for secure access
   - Soft delete enabled (7-day retention)

### Connections

The template automatically creates two connections in your AI Project:

1. **aoai-connection** - Connects to Azure OpenAI for model inference
2. **search-connection** - Connects to Azure AI Search for vector operations

## Architecture Diagram

```
┌──────────────────────────────────────────────────────────┐
│                    Resource Group                        │
│                                                          │
│  ┌────────────────────────────────────────────────────┐  │
│  │           Foundry Project (Project Workspace)      │  │
│  │                                                    │  │
│  │  Connections:                                      │  │
│  │    • Azure OpenAI ────────────────┐                │  │
│  │    • Azure AI Search ──────────┐  │                │  │
│  └────────────────────────────────│──│────────────────┘  │
│                                   │  │                   │
│  ┌──────────────────────────────────┐ │                  │
│  │    Azure OpenAI Service          │◄┘                  │
│  │    • gpt-4o deployment           │                    │
│  │    • 30K TPM capacity            │                    │
│  └──────────────────────────────────┘                    │
│                                                          │
│  ┌──────────────────────────────────┐                    │
│  │    Azure AI Search               │◄───────────────────┘
│  │    • Vector search enabled       │
│  │    • Basic SKU                   │
│  └──────────────────────────────────┘
│                                                          │
│  ┌──────────────────────────────────┐
│  │    Storage Account               │
│  │    • Blob storage for files      │
│  │    • Secure with HTTPS           │
│  └──────────────────────────────────┘
│                                                          │
│  ┌──────────────────────────────────┐
│  │    Application Insights          │
│  │    • Agent tracing & metrics     │
│  │    • OpenTelemetry support       │
│  │         │                        │
│  │         ▼                        │
│  │    Log Analytics Workspace       │
│  └──────────────────────────────────┘
│                                                          │
│  ┌──────────────────────────────────┐
│  │    Key Vault                     │
│  │    • Secrets & credentials       │
│  │    • RBAC-enabled                │
│  └──────────────────────────────────┘
└──────────────────────────────────────────────────────────┘
```

## Parameters

The deployment can be customized via `main.parameters.json`:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `baseName` | `foundry-iac-ops` | Base name for all resources (unique suffix added) |
| `location` | Resource Group location | Azure region for deployment |
| `openAiModelDeploymentName` | `gpt-4o` | Name of the model deployment |
| `openAiModelName` | `gpt-4o` | OpenAI model to deploy |
| `openAiModelVersion` | `2024-08-06` | Model version |
| `openAiModelCapacity` | `30` | Tokens per minute (in thousands) |
| `searchServiceSku` | `basic` | AI Search service tier |

## Deployment Commands

### Using Azure CLI

```bash
# Create resource group
az group create \
  --name rg-foundry-iac-ops \
  --location eastus

# Deploy infrastructure
az deployment group create \
  --resource-group rg-foundry-iac-ops \
  --template-file main.bicep \
  --parameters main.parameters.json

# Get outputs
az deployment group show \
  --resource-group rg-foundry-iac-ops \
  --name <deployment-name> \
  --query properties.outputs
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
| `projectEndpoint` | Foundry Project endpoint URL |
| `openAiModelDeploymentName` | Name of the deployed model |
| `searchServiceEndpoint` | Azure AI Search endpoint |
| `storageAccountName` | Storage account name |
| `appInsightsConnectionString` | Application Insights connection string |

## Cost Estimation

Daily cost estimates (East US region, as of 2024):

| Resource | SKU | Est. Daily Cost |
|----------|-----|-----------------|
| Foundry Project | Standard | ~$0.50 |
| Azure OpenAI (GPT-4o) | 30K TPM | Usage-based (~$0.15-5.00/1K tokens) |
| Azure AI Search | Basic | ~$2.50 |
| Storage Account | Standard LRS | ~$0.05 |
| Application Insights | Pay-as-you-go | ~$0.20 |
| Log Analytics | Pay-as-you-go | ~$0.10 |
| Key Vault | Standard | ~$0.10 |
| **Total Fixed** | | **~$3.45/day** |

> **Note**: OpenAI costs are usage-based and can vary significantly based on your prompts and token usage.

## Security Considerations

The deployed infrastructure follows security best practices:

- ✅ All resources use HTTPS/TLS 1.2+
- ✅ Storage account blocks public blob access
- ✅ Key Vault uses RBAC for access control
- ✅ Soft delete enabled on Key Vault
- ✅ Network access can be restricted (configure after deployment)
- ✅ Managed identities for service-to-service authentication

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
  "openAiModelName": { "value": "gpt-4" },
  "openAiModelVersion": { "value": "2024-05-13" },
  "openAiModelCapacity": { "value": 50 }
}
```

### Upgrade Search Service

For production workloads, upgrade to Standard SKU:
```json
{
  "searchServiceSku": { "value": "standard" }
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

2. **Name Conflicts**: Resource names must be globally unique (handled by uniqueSuffix)

3. **Permission Issues**: Ensure you have Owner or Contributor role on the subscription

### Verification

After deployment, verify resources:
```bash
# List all resources in the group
az resource list \
  --resource-group rg-foundry-iac-ops \
  --output table

# Test OpenAI endpoint
az cognitiveservices account show \
  --name <openai-account-name> \
  --resource-group rg-foundry-iac-ops
```

## Support

For issues with:
- **Bicep syntax**: See [Bicep documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- **Azure resources**: Check [Azure documentation](https://learn.microsoft.com/azure/)
- **Microsoft Foundry**: Visit [Foundry documentation](https://learn.microsoft.com/azure/foundry/)
