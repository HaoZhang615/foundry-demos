# AGENTS.md — foundry-demo-iacteam

## Project Overview

Microsoft Foundry demo for IaC and IT Operations teams. A Python 3.13 project with a Jupyter notebook (`foundry-iac-ops-demo.ipynb`) demonstrating Foundry capabilities: AI models, agent service, knowledge bases (Foundry IQ), built-in tools, evaluations, and the control plane. Infrastructure is deployed via Azure Bicep templates in `infra/`.

**Key files:**
- `foundry-iac-ops-demo.ipynb` — Main demo notebook (all demo logic lives here)
- `iq_helpers.py` — Foundry IQ helper module (knowledge base creation, document upload, querying)
- `iac_runbooks.csv` — Sample runbook data for Foundry IQ knowledge base
- `infra/main.bicep` — Azure infrastructure definition
- `infra/main.json` — Compiled ARM template (generated from main.bicep)
- `infra/main.parameters.json` — Bicep deployment parameters
- `azure.yaml` — Azure Developer CLI (`azd`) project config with `postprovision` hooks
- `.env.example` — Environment variable template (12 vars, maps to Bicep outputs)
- `.github/agents/notebook-builder.agent.md` — VS Code Copilot agent for notebook creation

## Build & Run Commands

### Package Management (uv preferred, pip fallback)
```bash
# Install dependencies with uv (recommended — 10-100x faster)
uv pip install -r requirements.txt --system

# Or with pip
pip install -r requirements.txt
```

### Running
```bash
# Run the notebook (primary application)
# Open foundry-iac-ops-demo.ipynb in VS Code/JupyterLab and execute cells sequentially
```

### Infrastructure Deployment
```bash
# Authenticate
az login
az account set --subscription "your-subscription-id"

# Set principal ID (required for RBAC assignments)
azd env set AZURE_PRINCIPAL_ID $(az ad signed-in-user show --query id -o tsv)

# Deploy via azd (recommended — writes outputs to .env automatically)
azd up

# Or deploy via Azure CLI
az group create --name rg-foundry-iac-ops --location eastus
az deployment group create \
  --resource-group rg-foundry-iac-ops \
  --template-file infra/main.bicep \
  --parameters infra/main.parameters.json \
  --parameters principalId=$(az ad signed-in-user show --query id -o tsv)

# Cleanup
az group delete --name rg-foundry-iac-ops --yes --no-wait
```

### Testing
There are no tests in this repository. No test framework is configured.

### Linting / Formatting
No linter or formatter is configured (no ruff, black, flake8, mypy, or pylint config). No pre-commit hooks.

## Code Style Guidelines

### Python Version
- Python 3.13 (specified in `.python-version` and `pyproject.toml`)

### Project Structure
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

### Three OpenAI Client Pattern (Critical Architecture)

The notebook uses three distinct OpenAI clients, each targeting a different API surface:

| Client | Type | Endpoint | Purpose |
|--------|------|----------|---------|
| `openai_client` | `AzureOpenAI` | AI Services (`*.cognitiveservices.azure.com`), api_version `2024-10-21` | Chat completions, embeddings |
| `agent_openai_client` | From `project_client.get_openai_client()` | Project-scoped | Agent conversations, file ops |
| `evals_client` | `OpenAI` | Project-scoped (`FOUNDRY_ENDPOINT/openai/v1`), auth via `ai.azure.com` scope | Evaluations API (azure_ai_evaluator with builtin fluency/relevance) |

**Important**: The evals API (`azure_ai_evaluator` grader type) only works on the project-scoped endpoint, NOT the AI Services endpoint. The `evals_client` uses `OpenAI` (not `AzureOpenAI`) with a manually constructed `base_url` and a bearer token scoped to `https://ai.azure.com/.default`.

### Import Conventions (from notebook)
```python
import os
import subprocess
import sys
import tempfile
import json
import time

from azure.ai.projects import AIProjectClient
from azure.ai.projects.models import (
    PromptAgentDefinition,
    FileSearchTool,
    CodeInterpreterTool,
    AutoCodeInterpreterToolParam,
    DataSourceConfigCustom,
    FunctionTool,
)
from azure.identity import DefaultAzureCredential
from dotenv import load_dotenv
from openai import AzureOpenAI, OpenAI
import pandas as pd
import matplotlib.pyplot as plt
```
- Standard library first, then third-party (Azure SDK, dotenv, openai), then data science (pandas, matplotlib)
- `from` imports for specific SDK models
- No type annotations in current codebase

### Naming Conventions
- **Variables**: `UPPER_SNAKE_CASE` for config/environment values, `lower_snake_case` for locals
- **Functions**: `lower_snake_case` (standard Python)
- **Files**: `kebab-case` for project files, `snake_case` for Python modules
- **Azure resources in Bicep**: `camelCase` for variable/parameter names, descriptive `@description` decorators on all parameters

### Environment & Configuration
- Uses `python-dotenv` with `load_dotenv()` for configuration
- All sensitive config via environment variables (see `.env.example`)
- Key env vars: `AZURE_AI_PROJECT_ENDPOINT`, `AZURE_AI_SERVICES_ENDPOINT`, `AZURE_AI_MODEL_DEPLOYMENT_NAME`, `AZURE_AI_SEARCH_ENDPOINT`, `AZURE_AI_SEARCH_NAME`, `AZURE_AI_EMBEDDING_DEPLOYMENT_NAME`, `AZURE_AI_FOUNDRY_NAME`, `AZURE_AI_PROJECT_NAME`
- **Never commit `.env` files** — they are gitignored

### Authentication
- Always use `DefaultAzureCredential()` from `azure-identity`
- Prefer managed identities over access keys in production
- Azure CLI auth (`az login`) for local development
- Evals client uses manual token acquisition: `credential.get_token("https://ai.azure.com/.default")`

### Error Handling Pattern
```python
try:
    # operation
except Exception as e:
    print(f"⚠️ Error message: {e}")
    print("   Guidance for manual resolution")
```
- Broad `except Exception` used in notebook cleanup contexts
- Print-based error reporting (notebook context, not production logging)

### Notebook Conventions
- Markdown cells for section headers and explanations — keep crisp, minimal
- Emoji status indicators: ✓ (success), ⚠️ (warning), 📋/🤖/📊/🔍 (contextual)
- Sequential cell execution expected (cells depend on prior state)
- `print()` with f-strings for all output
- Clean up resources (agents, vector stores, files, conversations) at end of notebook

### Bicep Conventions
- `targetScope = 'resourceGroup'`
- `@description()` decorator on every parameter
- `@allowed()` for enum-like parameters
- `uniqueString(resourceGroup().id)` for globally unique names
- All endpoints exposed as `output` values
- Security: SystemAssigned managed identity, network ACLs, custom subdomain
- See `infra/README.md` for full resource list, architecture diagram, and parameter reference

## Dependencies

All dependencies from `pyproject.toml`:
- `azure-ai-projects>=2.0.0` — Microsoft Foundry SDK (agents, projects)
- `azure-identity>=1.15.0` — Azure authentication
- `azure-search-documents>=11.5.0` — AI Search for Foundry IQ knowledge bases
- `openai>=1.0.0` — OpenAI client (evals API, direct completions)
- `matplotlib>=3.7.0` — Visualization
- `pandas>=2.0.0` — Data analysis
- `python-dotenv>=1.0.0` — Environment config
- `requests>=2.28.0` — HTTP client (used by iq_helpers.py)

## Copilot Agent Rules

From `.github/agents/notebook-builder.agent.md`:
1. **Test before writing** — Never write code you haven't verified. Run in terminal first, troubleshoot, then build the notebook around working code.
2. **Match existing style** — Imitate the structure and topics of existing notebooks in the repo.
3. **Visualize data** — Use built-in notebook visualization, matplotlib, pandas, seaborn.
4. **Keep markdown minimal** — Explain concepts but don't overuse markdown cells.
5. **Verify docs locally** — Microsoft Learn docs may be outdated; test API usage in your local Python environment first.
6. **No virtual environments** — Work directly in the system/devcontainer environment.

## Security Notes

- `.env`, `*.env`, `.env.local` are all gitignored
- Never commit secrets, connection strings, or subscription IDs
- `.azure/` directory is gitignored (contains local azd config)
- AI Foundry uses SystemAssigned managed identity
- Network ACLs configurable on AI Services account
- Use `DefaultAzureCredential` for authentication (Azure CLI for dev, managed identity for prod)
- RBAC roles are deployed via Bicep: Cognitive Services OpenAI User/Contributor, Azure AI Developer/User, Search Index Data Contributor/Reader, Search Service Contributor
