// Main Bicep file for deploying Microsoft Foundry infrastructure for IaC and IT Operations demo
// Architecture: New Foundry model (CognitiveServices/accounts + projects)
// Reference: https://github.com/Azure-AI-Foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-bicep
targetScope = 'resourceGroup'

// ─── Parameters ─────────────────────────────────────────────────────────────

@description('Location for all resources')
param location string = resourceGroup().location

@description('Base name for the AI Foundry resource (max 9 chars, used with unique suffix)')
@maxLength(9)
param aiFoundryName string = 'fndryiac'

@description('Name for the Foundry project')
param projectName string = 'iac-ops-demo'

@description('OpenAI model deployment name')
param modelDeploymentName string = 'gpt-4.1-mini'

@description('Embedding model deployment name')
param embeddingDeploymentName string = 'text-embedding-3-large'

@description('OpenAI model name')
param modelName string = 'gpt-4.1-mini'

@description('OpenAI model version')
param modelVersion string = '2025-04-14'

@description('Model deployment SKU')
@allowed([
  'Standard'
  'GlobalStandard'
])
param modelSkuName string = 'Standard'

@description('Model capacity in TPM (tokens per minute)')
param modelCapacity int = 30

@description('Principal ID of the deploying user (from `az ad signed-in-user show --query id -o tsv`)')
param principalId string

// ─── Variables ──────────────────────────────────────────────────────────────

// Generate unique suffix to ensure globally unique resource names
var uniqueSuffix = substring(uniqueString(resourceGroup().id), 0, 6)
var accountName = toLower('${aiFoundryName}${uniqueSuffix}')
var searchName = toLower('iq-search-${uniqueSuffix}')

// Well-known built-in RBAC role definition IDs
var cognitiveServicesOpenAIUserRoleId = '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd'
var cognitiveServicesOpenAIContributorRoleId = 'a001fd3d-188f-4b5d-821b-7da978bf7442'
var azureAIDeveloperRoleId = '64702f94-c441-49e6-a78b-ef80e0188fee'
var azureAIUserRoleId = '53ca6127-db72-4b80-b1b0-d745d6d5456d'
var searchIndexDataContributorRoleId = '8ebe5a00-799e-43f5-93ac-243d3dce84a7'
var searchServiceContributorRoleId = '7ca78c08-252a-4471-8644-bb5ff32d4ba0'
var searchIndexDataReaderRoleId = '1407120a-92aa-4202-b7e9-c0e197c71c8f'

// ─── AI Foundry Resource (AI Services Account) ─────────────────────────────

@description('AI Foundry resource — the main AI Services account with project management enabled')
resource aiFoundry 'Microsoft.CognitiveServices/accounts@2025-04-01-preview' = {
  name: accountName
  location: location
  sku: {
    name: 'S0'
  }
  kind: 'AIServices'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    allowProjectManagement: true
    customSubDomainName: accountName
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
    networkAcls: {
      defaultAction: 'Allow'
    }
  }
}

// ─── Foundry Project ────────────────────────────────────────────────────────

@description('Foundry project — groups developer work (agents, evaluations, files)')
resource aiProject 'Microsoft.CognitiveServices/accounts/projects@2025-04-01-preview' = {
  parent: aiFoundry
  name: projectName
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    description: 'Microsoft Foundry Project for IaC and IT Operations Demo'
    displayName: 'IaC Ops Demo'
  }
}

// ─── Model Deployment ───────────────────────────────────────────────────────

@description('OpenAI model deployment for agent conversations and completions')
resource modelDeployment 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = {
  parent: aiFoundry
  name: modelDeploymentName
  sku: {
    name: modelSkuName
    capacity: modelCapacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: modelName
      version: modelVersion
    }
  }
}

// ─── Foundry IQ Search Resource ───────────────────────────────────────────────

@description('Azure AI Search service for Foundry IQ knowledge bases')
resource search 'Microsoft.Search/searchServices@2024-06-01-preview' = {
  name: searchName
  location: location
  sku: {
    name: 'basic'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hostingMode: 'default'
    publicNetworkAccess: 'enabled'
    authOptions: {
      aadOrApiKey: {
        aadAuthFailureMode: 'http401WithBearerChallenge'
      }
    }
  }
}

// ─── Embedding Model Deployment ───────────────────────────────────────────────

@description('OpenAI embedding deployment for Foundry IQ vectorization')
resource embeddingDeployment 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = {
  parent: aiFoundry
  name: embeddingDeploymentName
  sku: {
    name: 'Standard'
    capacity: 30
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: 'text-embedding-3-large'
      version: '1'
    }
  }
  dependsOn: [
    modelDeployment
  ]
}

// ─── RBAC Role Assignments ──────────────────────────────────────────────────
// Token-based auth (DefaultAzureCredential) requires explicit data-plane roles.
// Without these, the service returns: "API operation not supported for token authentication"

@description('Cognitive Services OpenAI User — allows chat completions, embeddings, inference')
resource openAIUserRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(aiFoundry.id, principalId, cognitiveServicesOpenAIUserRoleId)
  scope: aiFoundry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesOpenAIUserRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Cognitive Services OpenAI Contributor — allows agent creation, vector stores, file uploads')
resource openAIContributorRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(aiFoundry.id, principalId, cognitiveServicesOpenAIContributorRoleId)
  scope: aiFoundry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesOpenAIContributorRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Azure AI Developer — required for Projects_OpenAI_ChatCompletions_Create CheckAccess')
resource aiDeveloperRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(aiFoundry.id, principalId, azureAIDeveloperRoleId)
  scope: aiFoundry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', azureAIDeveloperRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Azure AI User — data-plane access for new AIServices + project resource type')
resource aiUserRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(aiFoundry.id, principalId, azureAIUserRoleId)
  scope: aiFoundry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', azureAIUserRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Search Index Data Contributor — allows index/schema/document management for Foundry IQ setup')
resource searchIndexDataContributorRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(search.id, principalId, searchIndexDataContributorRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributorRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Search Service Contributor — allows search service configuration and management')
resource searchServiceContributorRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(search.id, principalId, searchServiceContributorRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributorRoleId)
    principalId: principalId
    principalType: 'User'
  }
}

@description('Search Index Data Reader — allows project managed identity to query Foundry IQ indexes')
resource searchIndexDataReaderRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(search.id, aiProject.id, searchIndexDataReaderRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataReaderRoleId)
    principalId: aiProject.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// ─── Outputs ────────────────────────────────────────────────────────────────
// azd stores these as environment variables using the exact output name.
// UPPER_SNAKE_CASE names match .env conventions so `azd env get-values > .env` just works.

@description('Azure subscription ID')
output AZURE_SUBSCRIPTION_ID string = subscription().subscriptionId

@description('Resource group name')
output AZURE_RESOURCE_GROUP string = resourceGroup().name

@description('Azure region')
output AZURE_LOCATION string = location

@description('Project endpoint for azure-ai-projects SDK v2.x')
output AZURE_AI_PROJECT_ENDPOINT string = 'https://${accountName}.services.ai.azure.com/api/projects/${projectName}'

@description('Model deployment name')
output AZURE_AI_MODEL_DEPLOYMENT_NAME string = modelDeploymentName

@description('Azure AI Search endpoint')
output AZURE_AI_SEARCH_ENDPOINT string = 'https://${search.name}.search.windows.net'

@description('Azure AI Search service name')
output AZURE_AI_SEARCH_NAME string = search.name

@description('Embedding model deployment name')
output AZURE_AI_EMBEDDING_DEPLOYMENT_NAME string = embeddingDeployment.name

@description('AI Services endpoint (OpenAI-compatible)')
output AZURE_AI_SERVICES_ENDPOINT string = aiFoundry.properties.endpoint

@description('AI Foundry account name')
output AZURE_AI_FOUNDRY_NAME string = aiFoundry.name

@description('Foundry project name')
output AZURE_AI_PROJECT_NAME string = aiProject.name
