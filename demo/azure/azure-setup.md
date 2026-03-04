# Azure Application Insights — Setup & Verification

## Option A: Deploy with Bicep (Recommended)

```bash
# 1. Create resource group
az group create --name rg-contoso-copilot-monitoring --location eastus

# 2. Deploy App Insights + Log Analytics
az deployment group create \
  --resource-group rg-contoso-copilot-monitoring \
  --template-file main.bicep \
  --parameters main.bicepparam

# 3. Get the connection string (auto-used by demo.sh --azure)
az deployment group show \
  -g rg-contoso-copilot-monitoring \
  -n main \
  --query properties.outputs.appInsightsConnectionString.value \
  -o tsv
```

## Option B: Manual (Azure Portal)

1. Go to **Azure Portal** → Create a resource → **Application Insights**
2. Name: `ai-contoso-copilot`, Region: East US
3. Workspace: Create new Log Analytics workspace or select existing
4. After creation, go to **Overview** → copy **Connection String**

## Configure the Demo

```bash
# Copy env template
cp .env.demo .env

# Paste your connection string
# APPLICATIONINSIGHTS_CONNECTION_STRING=InstrumentationKey=...;IngestionEndpoint=...

# Launch with Azure fan-out
./demo.sh --azure
```

## Verify Data in Azure Portal

### Traces (appear within 1-2 minutes)

**Transaction Search:**
- App Insights → **Transaction search**
- Filter by Event types: "Request", "Dependency"
- Look for operation names: `invoke_agent`, `chat`, `execute_tool`
- Click any trace → see full end-to-end waterfall

**Logs (KQL):**
```kql
// Agent invocations with duration and token usage
requests
| where timestamp > ago(1h)
| where name contains "invoke_agent"
| project timestamp, name, duration, 
    agent = tostring(customDimensions["gen_ai.agent.name"]),
    model = tostring(customDimensions["gen_ai.request.model"]),
    inputTokens = toint(customDimensions["gen_ai.usage.input_tokens"]),
    outputTokens = toint(customDimensions["gen_ai.usage.output_tokens"])
| order by timestamp desc
```

### Metrics (appear within 5-10 minutes)

**Metrics Explorer:**
- App Insights → **Metrics**
- Namespace: "Custom"
- Metrics starting with `gen_ai.*` or `copilot_chat.*`

**Logs (KQL):**
```kql
// Token usage by model
customMetrics
| where timestamp > ago(1h)
| where name == "gen_ai.client.token.usage"
| extend model = tostring(customDimensions["gen_ai.request.model"]),
         tokenType = tostring(customDimensions["gen_ai.token.type"])
| summarize totalTokens = sum(value) by model, tokenType
| order by totalTokens desc

// Tool call frequency
customMetrics
| where timestamp > ago(1h)
| where name == "copilot_chat.tool.call.count"
| extend toolName = tostring(customDimensions["copilot_chat.tool.name"]),
         success = tostring(customDimensions["copilot_chat.tool.success"])
| summarize calls = sum(value) by toolName, success
| order by calls desc
```

## Teardown

```bash
az group delete --name rg-contoso-copilot-monitoring --yes
```
