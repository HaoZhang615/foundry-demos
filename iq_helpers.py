"""
Foundry IQ helpers — Knowledge Base and Knowledge Source operations via Azure AI Search API.

Adapted from the Azure-Samples/AI-Engineer-Zero-to-Hero reference implementation.
Uses DefaultAzureCredential (token-based auth) instead of `az CLI` subprocess calls.
"""
import requests
from azure.identity import DefaultAzureCredential


def _get_token(credential: DefaultAzureCredential, scope: str) -> str:
    """Acquire a bearer token for the given scope."""
    return credential.get_token(scope).token


class FoundryIQClient:
    """Client for Foundry IQ (Knowledge Bases) operations via Azure AI Search REST API."""

    API_VERSION = "2025-11-01-preview"

    def __init__(self, search_endpoint: str, credential: DefaultAzureCredential):
        self.search_endpoint = search_endpoint.rstrip("/")
        self.credential = credential

    def _headers(self) -> dict:
        token = _get_token(self.credential, "https://search.azure.com/.default")
        return {
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        }

    def _url(self, path: str) -> str:
        return f"{self.search_endpoint}/{path}?api-version={self.API_VERSION}"

    # ─────────────────────────────────────────────────────────────
    # Knowledge Sources
    # ─────────────────────────────────────────────────────────────

    def create_knowledge_source(self, name: str, kind: str, config: dict) -> dict:
        """
        Create or update a knowledge source.

        For search-index sources:
            kind="searchIndex"
            config={"searchIndexParameters": {"searchIndexName": "...", "sourceDataFields": [...]}}
        """
        payload = {"name": name, "kind": kind, **config}
        resp = requests.put(
            self._url(f"knowledgesources/{name}"),
            headers=self._headers(),
            json=payload,
        )
        if resp.status_code in [200, 201]:
            return resp.json()
        elif resp.status_code == 204:
            return {"status": "success", "name": name}
        else:
            return {"error": resp.text, "status_code": resp.status_code}

    def get_knowledge_source_status(self, name: str) -> dict:
        """Check indexing status of a knowledge source."""
        resp = requests.get(
            self._url(f"knowledgesources('{name}')/status"),
            headers=self._headers(),
        )
        return resp.json() if resp.ok else {"error": resp.text}

    def delete_knowledge_source(self, name: str) -> bool:
        """Delete a knowledge source."""
        resp = requests.delete(
            self._url(f"knowledgesources/{name}"),
            headers=self._headers(),
        )
        return resp.status_code in [200, 204]

    # ─────────────────────────────────────────────────────────────
    # Knowledge Bases
    # ─────────────────────────────────────────────────────────────

    def create_knowledge_base(
        self,
        name: str,
        sources: list,
        description: str = "",
        output_mode: str = None,
        model_config: dict = None,
    ) -> dict:
        """
        Create or update a knowledge base.

        Args:
            name: Knowledge base name.
            sources: List of knowledge source names to include.
            description: Human-readable description.
            output_mode: Optional output mode (e.g. "extractive").
            model_config: Optional LLM config for answer synthesis, e.g.:
                {"kind": "azureOpenAI",
                 "azureOpenAIParameters": {"resourceUri": ..., "deploymentId": ..., ...}}
        """
        payload = {
            "name": name,
            "description": description,
            "knowledgeSources": [{"name": s} for s in sources],
        }
        if output_mode:
            payload["outputMode"] = output_mode
        if model_config:
            payload["models"] = [model_config]

        resp = requests.put(
            self._url(f"knowledgebases/{name}"),
            headers=self._headers(),
            json=payload,
        )
        if resp.status_code in [200, 201]:
            return resp.json()
        elif resp.status_code == 204:
            return {"status": "success", "name": name}
        else:
            return {"error": resp.text, "status_code": resp.status_code}

    def query_knowledge_base(self, name: str, query: str) -> dict:
        """
        Query a knowledge base directly (no agent required).

        Uses semantic intents with minimal reasoning effort so no model deployment
        is needed for the knowledge base itself.
        """
        payload = {
            "intents": [{"search": query, "type": "semantic"}],
            "retrievalReasoningEffort": {"kind": "minimal"},
        }
        resp = requests.post(
            self._url(f"knowledgebases/{name}/retrieve"),
            headers=self._headers(),
            json=payload,
        )
        return resp.json() if resp.ok else {"error": resp.text}

    def delete_knowledge_base(self, name: str) -> bool:
        """Delete a knowledge base."""
        resp = requests.delete(
            self._url(f"knowledgebases/{name}"),
            headers=self._headers(),
        )
        return resp.status_code in [200, 204]


def create_mcp_connection(
    credential: DefaultAzureCredential,
    subscription_id: str,
    resource_group: str,
    account_name: str,
    project_name: str,
    connection_name: str,
    search_endpoint: str,
    kb_name: str,
) -> dict:
    """
    Create a RemoteTool (MCP) connection from a Foundry project to a knowledge base.

    This enables agents to use MCPTool to query the knowledge base.
    """
    mcp_endpoint = (
        f"{search_endpoint}/knowledgebases/{kb_name}/mcp"
        f"?api-version=2025-11-01-preview"
    )

    url = (
        f"https://management.azure.com/subscriptions/{subscription_id}"
        f"/resourceGroups/{resource_group}"
        f"/providers/Microsoft.CognitiveServices/accounts/{account_name}"
        f"/projects/{project_name}/connections/{connection_name}"
        f"?api-version=2025-04-01-preview"
    )

    payload = {
        "properties": {
            "authType": "ProjectManagedIdentity",
            "category": "RemoteTool",
            "target": mcp_endpoint,
            "isSharedToAll": True,
            "audience": "https://search.azure.com/",
            "metadata": {"ApiType": "Azure"},
        }
    }

    mgmt_token = _get_token(credential, "https://management.azure.com/.default")
    resp = requests.put(
        url,
        headers={
            "Authorization": f"Bearer {mgmt_token}",
            "Content-Type": "application/json",
        },
        json=payload,
    )

    if resp.status_code in [200, 201]:
        return resp.json()
    else:
        return {"error": resp.text, "status_code": resp.status_code}
