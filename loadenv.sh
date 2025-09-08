#!/bin/bash

# Load environment variables from .env file
# Usage: source ./loadenv.sh

# Check if .env file exists
if [ ! -f ".env" ]; then
    echo "Error: .env file not found in current directory"
    return 1
fi

# Read .env file and export variables
echo "Loading environment variables from .env file..."

# Export all variables from .env file
export $(grep -v '^#' .env | xargs)

echo "Environment variables loaded and exported successfully!"
echo ""
echo "Available variables:"
echo "- TENANT_ID: $TENANT_ID"
echo "- CLIENT_ID: $CLIENT_ID"
echo "- BOUNDARY_CLUSTER_ID: $BOUNDARY_CLUSTER_ID"
echo "- BOUNDARY_ADDR: $BOUNDARY_ADDR"
echo "- VAULT_ADDR: $VAULT_ADDR"
echo "- subscriptionid: $subscriptionid"
echo "- OBJECT_ID: $OBJECT_ID"

echo ""
echo "✓ Environment variables are now available in your shell session"
