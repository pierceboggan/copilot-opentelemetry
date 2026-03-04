// ── Contoso Copilot Monitoring — Azure Infrastructure ──────────
// Deploys: Log Analytics Workspace + Application Insights
//
// Usage:
//   az deployment group create \
//     --resource-group rg-contoso-copilot-monitoring \
//     --template-file main.bicep \
//     --parameters main.bicepparam

targetScope = 'resourceGroup'

// ── Parameters ─────────────────────────────────────────────────
@description('Base name for all resources')
param baseName string = 'contoso-copilot'

@description('Azure region for resources')
param location string = resourceGroup().location

@description('Log Analytics retention in days')
@minValue(30)
@maxValue(730)
param retentionInDays int = 30

@description('Application Insights daily data cap in GB (0 = unlimited)')
param dailyCapGb int = 1

// ── Log Analytics Workspace ────────────────────────────────────
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'law-${baseName}'
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: retentionInDays
  }
}

// ── Application Insights ───────────────────────────────────────
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: 'ai-${baseName}'
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
    IngestionMode: 'LogAnalytics'
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// ── Daily cap (if specified) ───────────────────────────────────
resource dailyCap 'Microsoft.Insights/components/CurrentBillingFeatures@2015-05-01' = if (dailyCapGb > 0) {
  name: 'ai-${baseName}/CurrentBillingFeatures'
  properties: {
    DataVolumeCap: {
      Cap: dailyCapGb
      StopSendNotificationWhenHitCap: false
      StopSendNotificationWhenHitThreshold: false
    }
    CurrentBillingFeatures: ['Basic']
  }
  dependsOn: [appInsights]
}

// ── Outputs ────────────────────────────────────────────────────
@description('Connection string for OTel Collector azuremonitor exporter')
output appInsightsConnectionString string = appInsights.properties.ConnectionString

@description('Instrumentation key (legacy, some tools still need it)')
output instrumentationKey string = appInsights.properties.InstrumentationKey

@description('Log Analytics workspace ID for KQL queries')
output logAnalyticsWorkspaceId string = logAnalytics.properties.customerId

@description('App Insights resource name')
output appInsightsName string = appInsights.name
