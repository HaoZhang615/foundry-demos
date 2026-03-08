# Microsoft Foundry Demo for IaC and IT Operations Teams

A comprehensive Jupyter notebook demonstrating Microsoft Foundry capabilities for Infrastructure as Code (IaC) and IT Operations teams. Covers AI models, agent service, Foundry IQ knowledge bases, built-in tools, evaluations, and the control plane.

## What's Included

The notebook `foundry-iac-ops-demo.ipynb` walks through:

1. **Infrastructure Deployment** — Deploy Azure resources via `azd up` (Bicep templates in `infra/`)
2. **Foundry Models** — Chat completions and embeddings via Azure OpenAI
3. **Agent Service** — Autonomous agents with file search, code interpreter, and custom function tools
4. **Foundry IQ** — Knowledge bases backed by Azure AI Search for runbook/documentation retrieval
5. **Foundry Tools** — Built-in capabilities (Code Interpreter, File Search, Function Tools)
6. **Control Plane** — Evaluations (fluency, relevance), tracing, and monitoring

## Prerequisites

- Python 3.13 (specified in `.python-version`)
- An Azure subscription with **Owner** permissions (needed for RBAC role assignments)
- Azure CLI installed and authenticated (`az login`)
- Azure Developer CLI (`azd`) installed
- **uv** package manager (optional but recommended — 10-100x faster than pip)

## Getting Started

### 1. Deploy Infrastructure

```bash
# Authenticate
az login
az account set --subscription "your-subscription-id"

# Set your principal ID (required for RBAC)
azd env set AZURE_PRINCIPAL_ID $(az ad signed-in-user show --query id -o tsv)

# Deploy everything
azd up
```

This deploys all Azure resources via Bicep and writes connection strings to `.env` via `postprovision` hooks. See [`infra/README.md`](infra/README.md) for full details on what gets deployed.

### 2. Install Dependencies

```bash
# With uv (recommended)
uv pip install -r requirements.txt --system

# Or with pip
pip install -r requirements.txt
```

### 3. Run the Notebook

Open `foundry-iac-ops-demo.ipynb` in VS Code or JupyterLab and execute cells sequentially. Each section builds on the previous one.

## Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                      Resource Group                          │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐    │
│  │   AI Foundry Resource (AIServices)                   │    │
│  │                                                      │    │
│  │   ┌──────────────────────────────────────────────┐   │    │
│  │   │  Foundry Project                             │   │    │
│  │   │  • Agents, evaluations, conversations        │   │    │
│  │   └──────────────────────────────────────────────┘   │    │
│  │                                                      │    │
│  │   ┌──────────────────────────────────────────────┐   │    │
│  │   │  Model Deployments                           │   │    │
│  │   │  • gpt-4.1-mini (chat completions)           │   │    │
│  │   │  • text-embedding-3-large (embeddings)       │   │    │
│  │   └──────────────────────────────────────────────┘   │    │
│  │                                                      │    │
│  │   RBAC: OpenAI User, OpenAI Contributor,             │    │
│  │         AI Developer, AI User                        │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐    │
│  │   Azure AI Search (Foundry IQ)                       │    │
│  │   • Vector + semantic search for knowledge bases     │    │
│  │   RBAC: Index Data Contributor, Service Contributor  │    │
│  │         Index Data Reader (project MI)               │    │
│  └──────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

### Three OpenAI Client Pattern

The notebook uses three distinct OpenAI clients for different API surfaces:

| Client | Endpoint | Purpose |
|--------|----------|---------|
| `openai_client` | AI Services (`*.cognitiveservices.azure.com`) | Chat completions, embeddings |
| `agent_openai_client` | Project-scoped (via `project_client.get_openai_client()`) | Agent conversations, file ops |
| `evals_client` | Project-scoped (`FOUNDRY_ENDPOINT/openai/v1`) | Evaluations API (fluency, relevance) |

## Project Structure

```
foundry-demo-iacteam/
├── foundry-iac-ops-demo.ipynb   # Main demo notebook
├── iq_helpers.py                 # Foundry IQ helper functions
├── iac_runbooks.csv              # Sample runbook data for knowledge base
├── pyproject.toml                # Project metadata & dependencies
├── requirements.txt              # Pip-compatible dependency list
├── azure.yaml                    # azd project config (with postprovision hooks)
├── .env.example                  # Environment variable template
├── infra/
│   ├── main.bicep                # Azure infrastructure (Bicep)
│   ├── main.json                 # Compiled ARM template
│   ├── main.parameters.json      # Deployment parameters
│   └── README.md                 # Detailed infrastructure docs
└── .github/agents/
    └── notebook-builder.agent.md # VS Code Copilot agent definition
```

## Environment Variables

After `azd up`, these are written to `.env` automatically:

| Variable | Description |
|----------|-------------|
| `AZURE_AI_PROJECT_ENDPOINT` | Foundry project endpoint (SDK v2.x) |
| `AZURE_AI_SERVICES_ENDPOINT` | AI Services endpoint (OpenAI-compatible) |
| `AZURE_AI_MODEL_DEPLOYMENT_NAME` | Chat model deployment name |
| `AZURE_AI_EMBEDDING_DEPLOYMENT_NAME` | Embedding model deployment name |
| `AZURE_AI_SEARCH_ENDPOINT` | AI Search endpoint |
| `AZURE_AI_SEARCH_NAME` | AI Search service name |
| `AZURE_AI_FOUNDRY_NAME` | AI Foundry account name |
| `AZURE_AI_PROJECT_NAME` | Foundry project name |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `AZURE_RESOURCE_GROUP` | Resource group name |
| `AZURE_LOCATION` | Azure region |

See [`.env.example`](.env.example) for the full template.

## Dependencies

From `pyproject.toml`:

| Package | Purpose |
|---------|---------|
| `azure-ai-projects>=2.0.0` | Foundry SDK (agents, projects) |
| `azure-identity>=1.15.0` | Azure authentication (`DefaultAzureCredential`) |
| `azure-search-documents>=11.5.0` | AI Search for Foundry IQ |
| `openai>=1.0.0` | OpenAI client (evals API) |
| `pandas>=2.0.0` | Data analysis |
| `matplotlib>=3.7.0` | Visualization |
| `python-dotenv>=1.0.0` | Environment config |
| `requests>=2.28.0` | HTTP client (Foundry IQ helpers) |

## Troubleshooting

### Authentication Issues
- Run `az login` and ensure the correct subscription is selected
- RBAC role propagation can take 5-10 minutes after deployment
- See `infra/README.md` § Troubleshooting for "API operation not supported for token authentication" errors

### Model Deployment Not Found
- Verify the deployment name matches `AZURE_AI_MODEL_DEPLOYMENT_NAME` in `.env`
- Check deployment status in the Azure AI Foundry portal

### Evals API Errors
- The evals API requires the **project-scoped endpoint** (not the AI Services endpoint)
- Ensure `AZURE_AI_PROJECT_ENDPOINT` is set correctly

## Cleanup

```bash
# Delete all Azure resources
az group delete --name rg-foundry-iac-ops --yes --no-wait
```

Or use the cleanup cell at the end of the notebook to remove agents, vector stores, and conversations while keeping infrastructure.

## Resources

- [Microsoft Foundry Documentation](https://learn.microsoft.com/azure/foundry/)
- [Azure AI Projects Python SDK](https://learn.microsoft.com/python/api/overview/azure/ai-projects-readme)
- [Agent Service Guide](https://learn.microsoft.com/azure/foundry/agents/overview)
- [Bicep Documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)

## License

This sample code is provided as-is under the MIT license.
