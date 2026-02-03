#!/bin/bash
set -e

# Configuration
LOCATION="westus"
RG_NAME="smart-deals-west-rg"
# Generate a unique suffix for global resource names
SUFFIX=$(openssl rand -hex 3)
STORAGE_NAME="smartdealsstore$SUFFIX"
APP_INSIGHTS_NAME="smart-deals-insights"
COSMOS_ACCOUNT_NAME="smart-deals-cosmos-$SUFFIX"
COSMOS_DB_NAME="smart-deals-db"
FUNCTION_APP_NAME="smart-deals-func-$SUFFIX"

echo "Starting Azure Setup for SmartDeals..."
echo "Region: $LOCATION"
echo "Resource Group: $RG_NAME"
echo "Unique Suffix: $SUFFIX"

# Step 2: Create Resource Group
echo "Creating Resource Group..."
az group create --name $RG_NAME --location $LOCATION

# Step 3: Create Storage Account
echo "Creating Storage Account: $STORAGE_NAME..."
az storage account create --name $STORAGE_NAME --resource-group $RG_NAME \
    --location $LOCATION --sku Standard_LRS --kind StorageV2 \
    --allow-blob-public-access false --https-only true

echo "Creating Blob Containers..."
az storage container create --name flyers --account-name $STORAGE_NAME
az storage container create --name ocr-text --account-name $STORAGE_NAME
az storage container create --name logs --account-name $STORAGE_NAME

# Step 4: Create Application Insights
echo "Creating Application Insights: $APP_INSIGHTS_NAME..."
# Ensure extension is installed
az extension add -n application-insights || true
az monitor app-insights component create --app $APP_INSIGHTS_NAME \
    --location $LOCATION --resource-group $RG_NAME --application-type web

# Step 5: Create Azure Cosmos DB
echo "Creating Cosmos DB Account: $COSMOS_ACCOUNT_NAME..."
# Using Serverless capability for 'serverless-first' and 'lowest cost'
# Note: If 'autoscale' is strictly required over serverless, one would use provisioned.
# Serverless is generally lower cost for sporadic usage.
az cosmosdb create --name $COSMOS_ACCOUNT_NAME --resource-group $RG_NAME \
    --capabilities EnableServerless --default-consistency-level Session \
    --locations regionName=$LOCATION failoverPriority=0 isZoneRedundant=False

echo "Creating Cosmos DB Database: $COSMOS_DB_NAME..."
az cosmosdb sql database create --account-name $COSMOS_ACCOUNT_NAME --resource-group $RG_NAME \
    --name $COSMOS_DB_NAME

echo "Creating Containers..."
for container in deals sources users decision_logs; do
    echo "Creating container: $container"
    az cosmosdb sql container create --account-name $COSMOS_ACCOUNT_NAME --resource-group $RG_NAME \
    --database-name $COSMOS_DB_NAME --name $container \
    --partition-key-path "/id"
done

# Step 6: Create Azure Functions App
echo "Creating Function App: $FUNCTION_APP_NAME..."
az functionapp create --name $FUNCTION_APP_NAME --storage-account $STORAGE_NAME \
    --consumption-plan-location $LOCATION --resource-group $RG_NAME \
    --os-type Linux --runtime python --runtime-version 3.10 \
    --app-insights $APP_INSIGHTS_NAME --functions-version 4

# Step 7: Configure Function App Settings
echo "Configuring Function App Settings..."
COSMOS_KEY=$(az cosmosdb keys list --name $COSMOS_ACCOUNT_NAME --resource-group $RG_NAME --query primaryMasterKey -o tsv)
COSMOS_ENDPOINT=$(az cosmosdb show --name $COSMOS_ACCOUNT_NAME --resource-group $RG_NAME --query documentEndpoint -o tsv)

az functionapp config appsettings set --name $FUNCTION_APP_NAME --resource-group $RG_NAME \
    --settings STORAGE_ACCOUNT_NAME=$STORAGE_NAME \
    COSMOS_DB_ENDPOINT=$COSMOS_ENDPOINT \
    COSMOS_DB_KEY="$COSMOS_KEY"

echo "Azure Setup Complete!"
echo "Function App Name: $FUNCTION_APP_NAME"
