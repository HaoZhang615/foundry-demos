# Microsoft Foundry Demo for IaC and IT Operations Teams

This repository contains a comprehensive Jupyter notebook demonstrating Microsoft Foundry capabilities for Infrastructure as Code (IaC) and IT Operations teams.

## What's Included

The notebook `foundry-iac-ops-demo.ipynb` demonstrates:

**Section 0: Infrastructure Deployment** ⭐ NEW!
- Automated Bicep deployment of all Azure resources
- One-click setup for complete Foundry environment
- Auto-configuration with saved connection strings

1. **Foundry Models** - Deploy AI models for infrastructure code analysis
2. **Agent Service** - Create autonomous agents for IT automation
3. **Foundry IQ** - Query knowledge bases for infrastructure insights
4. **Foundry Tools** - Leverage built-in capabilities (Code Interpreter, File Search, etc.)
5. **Control Plane** - Evaluate, trace, and monitor AI operations

### Key Features ⭐ NEW!

- **🚀 Fast Package Installation**: Uses `uv` package manager (10-100x faster than pip)
- **☁️ Infrastructure as Code**: Complete Bicep templates for Azure deployment
- **🔄 Automated Setup**: Deploy infrastructure and configure environment in one go
- **📊 Production-Ready**: Includes monitoring, logging, and security best practices

## Prerequisites

- Python 3.9 or later
- An Azure subscription with Owner or Contributor permissions
- Azure CLI installed and authenticated (`az login`)
- **uv** - Fast Python package installer (will be installed automatically in the notebook)

## Getting Started

### Option 1: Automated Deployment (Recommended)

The notebook includes automated infrastructure deployment using Bicep.

1. **Authenticate with Azure**
   ```bash
   az login
   az account set --subscription "your-subscription-id"
   ```

2. **Configure deployment settings**
   
   Create a `.env` file or set environment variables:
   ```bash
   AZURE_SUBSCRIPTION_ID=your-subscription-id
   AZURE_RESOURCE_GROUP=rg-foundry-iac-ops
   AZURE_LOCATION=eastus
   ```

3. **Run the notebook**
   
   Open `foundry-iac-ops-demo.ipynb` in VS Code and run cells sequentially.
   
   The notebook will:
   - ✅ Install uv package manager (faster than pip)
   - ✅ Deploy all Azure resources via Bicep (10-15 minutes)
   - ✅ Configure your environment automatically
   - ✅ Save connection strings to `.env`

### Option 2: Manual Setup

If you prefer to set up resources manually:

1. **Deploy infrastructure manually**
   ```bash
   az login
   az group create --name rg-foundry-iac-ops --location eastus
   az deployment group create \
     --resource-group rg-foundry-iac-ops \
     --template-file infra/main.bicep \
     --parameters infra/main.parameters.json
   ```

2. **Configure environment**
   
   Copy `.env.example` to `.env` and update with your values:
   ```bash
   cp .env.example .env
   # Edit .env with your project endpoint and model deployment
   ```

3. **Install dependencies**
   ```bash
   # Install uv first (optional but recommended - 10-100x faster than pip)
   pip install uv
   
   # Install packages with uv from requirements.txt
   uv pip install -r requirements.txt --system
   
   # Or use traditional pip
   pip install -r requirements.txt
   ```

4. **Run the notebook**
   
   Skip the deployment section (Section 0) and start from Section 1.

## Practical Scenarios Demonstrated

- **Infrastructure Code Analysis**: Analyze Terraform/ARM templates for security issues
- **Incident Triage**: Automate incident classification and response
- **Knowledge Base Search**: Query infrastructure documentation and runbooks
- **Metrics Analysis**: Use AI to analyze performance data and recommend optimizations
- **Evaluation**: Measure agent quality and safety
- **Monitoring**: Set up distributed tracing and logging

## Key Features for IT Operations

### Autonomous Agents
Create AI agents that can:
- Triage and classify incidents automatically
- Provide step-by-step troubleshooting guidance
- Review infrastructure changes for compliance
- Answer questions about infrastructure setup

### Knowledge Management
- Upload runbooks, SOPs, and documentation
- Agents can search and retrieve relevant information
- Keep knowledge base synchronized with your latest docs

### Infrastructure Analysis
- Static analysis of IaC templates (Terraform, ARM, CloudFormation)
- Security and compliance checking
- Cost optimization recommendations
- Performance metrics analysis

### Monitoring & Observability
- Distributed tracing of agent operations
- Azure Monitor integration
- Performance metrics and dashboards
- Quality evaluations

## Architecture

```
┌─────────────────────────────────────────────────────┐
│          Microsoft Foundry Project                   │
│                                                      │
│  ┌──────────────┐  ┌─────────────┐  ┌────────────┐ │
│  │   Models     │  │   Agents    │  │   Tools    │ │
│  │ (GPT-4, etc) │  │  (Custom)   │  │  (Built-in)│ │
│  └──────────────┘  └─────────────┘  └────────────┘ │
│          │                │                │         │
│          └────────────────┴────────────────┘         │
│                          │                           │
│  ┌──────────────────────┴─────────────────────────┐ │
│  │         Control Plane                           │ │
│  │  (Evaluation, Tracing, Logging)                 │ │
│  └──────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────┘
         │
         ↓
┌─────────────────────────────────────────────────────┐
│     Azure Monitor / Application Insights             │
└─────────────────────────────────────────────────────┘
```

## Extending the Demo

### Add Your Own Documentation
```python
# Upload your runbooks and documentation
files = ["runbook1.md", "policy.pdf", "architecture.docx"]
for file in files:
    openai_client.vector_stores.files.upload_and_poll(
        vector_store_id=vector_store.id,
        file=open(file, 'rb')
    )
```

### Create Custom Function Tools
```python
from azure.ai.projects.models import FunctionTool

# Define a tool to check infrastructure status
status_tool = FunctionTool(
    name="check_infra_status",
    parameters={
        "type": "object",
        "properties": {
            "resource_id": {"type": "string"}
        }
    },
    description="Check the status of an Azure resource"
)
```

### Integrate with Your Tools
- Connect to ServiceNow, PagerDuty, Jira
- Call Azure Resource Manager APIs
- Execute Azure Functions for complex operations
- Use Azure AI Search for enterprise search

## Best Practices

1. **Security**: Use managed identities instead of access keys
2. **Cost Management**: Monitor token usage and set budgets
3. **Quality**: Regularly evaluate agent performance
4. **Observability**: Enable tracing for all production agents
5. **Documentation**: Keep knowledge bases up to date

### Why uv?

This demo uses [uv](https://github.com/astral-sh/uv) as the Python package manager instead of pip:

- ⚡ **10-100x faster** than pip for package installation
- 🔒 **Better dependency resolution** - more reliable and deterministic
- 🎯 **Single binary** - no Python required for installation
- 💾 **Efficient caching** - reuses downloads across environments
- 🔄 **Drop-in replacement** - uses `uv pip install` syntax

The notebook automatically installs uv if not present, then uses it for all package installations.

## Troubleshooting

### Authentication Issues
- Ensure you're logged in with `az login`
- Check you have the right permissions in your Foundry project
- Verify your service principal credentials if using them

### Model Deployment Not Found
- Check the deployment name in the Foundry portal (Build > Models)
- Ensure the model is deployed and online

### Rate Limiting
- Implement retry logic with exponential backoff
- Monitor your quota in the Foundry portal
- Consider upgrading your deployment for higher throughput

## Resources

- [Microsoft Foundry Documentation](https://learn.microsoft.com/azure/foundry/)
- [Python SDK Documentation](https://learn.microsoft.com/python/api/overview/azure/ai-projects-readme)
- [Agent Service Guide](https://learn.microsoft.com/azure/foundry/agents/overview)
- [Sample Code Repository](https://github.com/Azure/azure-sdk-for-python/tree/main/sdk/ai/azure-ai-projects/samples)

## Support

For questions or issues:
- Open an issue on [GitHub](https://github.com/Azure/azure-sdk-for-python/issues)
- Visit [Microsoft Q&A](https://learn.microsoft.com/answers/tags/133/azure-ai-services)
- Contact your Microsoft account team

## License

This sample code is provided as-is under the MIT license.
