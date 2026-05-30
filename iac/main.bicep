targetScope = 'resourceGroup'

@description('プロジェクト名（小文字英数、12文字以内推奨）')
@minLength(3)
@maxLength(12)
param projectName string

@description('デプロイリージョン')
param location string = resourceGroup().location

@description('共通タグ')
param tags object = {}

@description('OpenAIモデルのデプロイ名（実体デプロイは別手順）')
param openAiDeploymentName string = 'gpt-4o-mini'

var suffix = uniqueString(resourceGroup().id, projectName)
var baseName = toLower(replace(projectName, '-', ''))
var storageName = 'st${baseName}${substring(suffix, 0, 10)}'
var cosmosName = 'cosmos-${baseName}-${substring(suffix, 0, 8)}'
var speechName = 'speech-${baseName}-${substring(suffix, 0, 8)}'
var openAiName = 'openai-${baseName}-${substring(suffix, 0, 8)}'
var appInsightsName = '${projectName}-appi-${suffix}'
var keyVaultName = 'kv${substring(suffix, 0, 8)}${baseName}'
var planName = '${projectName}-plan-${suffix}'
var funcName = take(replace('${projectName}-func-${suffix}', '-', ''), 60)
var swaName = '${projectName}-swa-${suffix}'
var sbName = take(replace('${projectName}-sb-${suffix}', '-', ''), 50)
var logicAppName = '${projectName}-logic-${suffix}'

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: location
  tags: tags
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    allowBlobPublicAccess: false
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  kind: 'web'
  tags: tags
  properties: {
    Application_Type: 'web'
  }
}

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
    enabledForTemplateDeployment: true
  }
}

resource cosmos 'Microsoft.DocumentDB/databaseAccounts@2024-02-15' = {
  name: cosmosName
  location: location
  tags: tags
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    locations: [
      {
        locationName: location
        failoverPriority: 0
      }
    ]
    minimalTlsVersion: 'Tls12'
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
  }
}

resource cosmosSqlDb 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-02-15' = {
  name: '${cosmos.name}/displayAnnouncement'
  properties: {
    resource: {
      id: 'displayAnnouncement'
    }
  }
}

resource announcementsContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-02-15' = {
  name: '${cosmos.name}/${cosmosSqlDb.name}/announcements'
  properties: {
    resource: {
      id: 'announcements'
      partitionKey: {
        paths: [
          '/id'
        ]
        kind: 'Hash'
      }
      indexingPolicy: {
        indexingMode: 'consistent'
        automatic: true
      }
    }
  }
}

resource dictionariesContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-02-15' = {
  name: '${cosmos.name}/${cosmosSqlDb.name}/dictionaries'
  properties: {
    resource: {
      id: 'dictionaries'
      partitionKey: {
        paths: [
          '/id'
        ]
        kind: 'Hash'
      }
    }
  }
}

resource processingLogsContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-02-15' = {
  name: '${cosmos.name}/${cosmosSqlDb.name}/processingLogs'
  properties: {
    resource: {
      id: 'processingLogs'
      partitionKey: {
        paths: [
          '/announcementId'
        ]
        kind: 'Hash'
      }
    }
  }
}

resource speech 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: speechName
  location: location
  tags: tags
  kind: 'SpeechServices'
  sku: {
    name: 'S0'
  }
  properties: {
    customSubDomainName: toLower(replace(speechName, '_', ''))
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
  }
}

resource openai 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: openAiName
  location: location
  tags: tags
  kind: 'OpenAI'
  sku: {
    name: 'S0'
  }
  properties: {
    customSubDomainName: toLower(replace(openAiName, '_', ''))
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
  }
}

resource serviceBus 'Microsoft.ServiceBus/namespaces@2024-01-01' = {
  name: sbName
  location: location
  tags: tags
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  properties: {
    publicNetworkAccess: 'Enabled'
  }
}

resource queueTranscription 'Microsoft.ServiceBus/namespaces/queues@2024-01-01' = {
  name: '${serviceBus.name}/transcription-jobs'
  properties: {
    lockDuration: 'PT1M'
    maxDeliveryCount: 10
  }
}

resource plan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: planName
  location: location
  tags: tags
  sku: {
    name: 'Y1'
    tier: 'Dynamic'
  }
  kind: 'functionapp'
  properties: {
    reserved: true
  }
}

resource functionApp 'Microsoft.Web/sites@2023-12-01' = {
  name: funcName
  location: location
  tags: tags
  kind: 'functionapp,linux'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'DOTNET-ISOLATED|8.0'
      appSettings: [
        {
          name: 'FUNCTIONS_EXTENSION_VERSION'
          value: '~4'
        }
        {
          name: 'FUNCTIONS_WORKER_RUNTIME'
          value: 'dotnet-isolated'
        }
        {
          name: 'AzureWebJobsStorage'
          value: 'DefaultEndpointsProtocol=https;AccountName=${storage.name};AccountKey=${storage.listKeys().keys[0].value};EndpointSuffix=${environment().suffixes.storage}'
        }
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: appInsights.properties.ConnectionString
        }
        {
          name: 'COSMOS_DB_ACCOUNT'
          value: cosmos.name
        }
        {
          name: 'SPEECH_ACCOUNT_NAME'
          value: speech.name
        }
        {
          name: 'OPENAI_ACCOUNT_NAME'
          value: openai.name
        }
        {
          name: 'OPENAI_DEPLOYMENT_NAME'
          value: openAiDeploymentName
        }
      ]
    }
  }
}

resource staticWebApp 'Microsoft.Web/staticSites@2023-12-01' = {
  name: swaName
  location: location
  tags: tags
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  properties: {
    repositoryUrl: ''
    branch: ''
    stagingEnvironmentPolicy: 'Enabled'
    allowConfigFileUpdates: true
  }
}

resource logicWorkflow 'Microsoft.Logic/workflows@2019-05-01' = {
  name: logicAppName
  location: location
  tags: tags
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {
        blobConnection: {
          type: 'String'
        }
      }
      triggers: {
        manual: {
          type: 'Request'
          kind: 'Http'
          inputs: {
            schema: {}
          }
        }
      }
      actions: {}
      outputs: {}
    }
    parameters: {}
  }
}

output storageAccountName string = storage.name
output cosmosAccountName string = cosmos.name
output speechAccountName string = speech.name
output openAiAccountName string = openai.name
output functionAppName string = functionApp.name
output staticWebAppName string = staticWebApp.name
output logicAppName string = logicWorkflow.name
output keyVaultName string = keyVault.name
output serviceBusNamespace string = serviceBus.name
