@description('Azure region for the regional resources (ACR, Container Apps, Log Analytics, Application Insights, alert). All listed regions are EU-based and verified to support every resource type used here.')
@allowed([
  'westeurope'
  'northeurope'
  'swedencentral'
  'francecentral'
  'germanywestcentral'
  'norwayeast'
  'switzerlandnorth'
  'uksouth'
  'italynorth'
  'polandcentral'
  'spaincentral'
])
param location string = 'westeurope'

@description('Azure region for the Static Web App. Static Web Apps support only a small set of regions; West Europe is the single EU option (the others are US/Asia fallbacks).')
@allowed([
  'westeurope'
  'eastus2'
  'centralus'
  'westus2'
  'eastasia'
])
param staticWebAppLocation string = 'westeurope'

@description('Lowercase prefix used for resource names. Use letters, numbers, and hyphens.')
param namePrefix string

@description('Backend container image to run in Azure Container Apps.')
param backendImage string = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'

@description('Backend HTTP port exposed by the FastAPI container.')
param backendPort int = 8000

@description('Minimum number of backend replicas kept warm.')
param minReplicas int = 1

@description('Git build SHA exposed through the backend BUILD_SHA environment variable.')
param buildSha string = 'dev'

@description('Allowed production frontend origin for backend CORS.')
param frontendOrigin string = '*'

var cleanPrefix = take(replace(replace(toLower(namePrefix), '-', ''), '_', ''), 32)
var uniqueSuffix = uniqueString(resourceGroup().id, namePrefix)
var acrName = take('${cleanPrefix}${uniqueSuffix}', 50)
var logAnalyticsName = take('${namePrefix}-law-${uniqueSuffix}', 63)
var appInsightsName = take('${namePrefix}-appi-${uniqueSuffix}', 64)
var containerEnvName = take('${namePrefix}-aca-env-${uniqueSuffix}', 32)
var containerAppName = take('${namePrefix}-backend', 32)
var staticWebAppName = take('${namePrefix}-swa-${uniqueSuffix}', 60)
var alertName = take('${namePrefix}-backend-5xx', 64)
var commonTags = {
  workshop: 'sdlc'
  app: namePrefix
}

resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: acrName
  location: location
  tags: union(commonTags, {
    component: 'registry'
  })
  sku: {
    name: 'Basic'
  }
  properties: {
    adminUserEnabled: true
  }
}

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: logAnalyticsName
  location: location
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  kind: 'web'
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

resource containerEnv 'Microsoft.App/managedEnvironments@2023-05-01' = {
  name: containerEnvName
  location: location
  tags: union(commonTags, {
    component: 'containerapps'
  })
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalytics.properties.customerId
        sharedKey: logAnalytics.listKeys().primarySharedKey
      }
    }
  }
}

resource backend 'Microsoft.App/containerApps@2023-05-01' = {
  name: containerAppName
  location: location
  tags: union(commonTags, {
    component: 'backend'
  })
  properties: {
    managedEnvironmentId: containerEnv.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: backendPort
        transport: 'auto'
        allowInsecure: false
        traffic: [
          {
            latestRevision: true
            weight: 100
          }
        ]
      }
      registries: [
        {
          server: acr.properties.loginServer
          username: acr.name
          passwordSecretRef: 'acr-password'
        }
      ]
      secrets: [
        {
          name: 'acr-password'
          value: acr.listCredentials().passwords[0].value
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'backend'
          image: backendImage
          env: [
            {
              name: 'BUILD_SHA'
              value: buildSha
            }
            {
              name: 'FRONTEND_ORIGIN'
              value: frontendOrigin
            }
            {
              name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
              value: appInsights.properties.ConnectionString
            }
          ]
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
        }
      ]
      scale: {
        minReplicas: minReplicas
        maxReplicas: 3
      }
    }
  }
}

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' = {
  name: staticWebAppName
  location: staticWebAppLocation
  tags: union(commonTags, {
    component: 'frontend'
  })
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {}
}

resource backend5xxAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: alertName
  location: 'global'
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    description: 'Auto-resolving alert for backend 5xx responses observed in Application Insights request telemetry.'
    severity: 2
    enabled: true
    scopes: [
      appInsights.id
    ]
    targetResourceType: 'Microsoft.Insights/components'
    targetResourceRegion: location
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'Backend5xxRequests'
          metricNamespace: 'microsoft.insights/components'
          metricName: 'requests/failed'
          dimensions: [
            {
              name: 'request/resultCode'
              operator: 'Include'
              values: [
                '500'
                '501'
                '502'
                '503'
                '504'
                '505'
              ]
            }
          ]
          operator: 'GreaterThan'
          threshold: 0
          timeAggregation: 'Count'
          criterionType: 'StaticThresholdCriterion'
        }
      ]
    }
    actions: []
  }
}

output acrLoginServer string = acr.properties.loginServer
output backendUrl string = 'https://${backend.properties.configuration.ingress.fqdn}'
output swaUrl string = 'https://${staticWebApp.properties.defaultHostname}'
