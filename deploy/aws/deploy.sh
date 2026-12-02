#!/bin/bash
set -e

echo "=========================================="
echo "Alchemist's Chimera - AWS CloudFormation Deployment"
echo "=========================================="

# Check for AWS CLI
if ! command -v aws &> /dev/null; then
    echo "ERROR: AWS CLI is not installed or not in PATH."
    echo "Please install AWS CLI: https://aws.amazon.com/cli/"
    exit 1
fi

# Check for jq (optional but helpful)
if ! command -v jq &> /dev/null; then
    echo "WARNING: jq is not installed. Install with: brew install jq (macOS) or apt-get install jq (Linux)"
    echo "Continuing without jq..."
    HAS_JQ=false
else
    HAS_JQ=true
fi

# Get parameters
read -p "Enter your EC2 KeyPair name: " KEY_NAME
read -p "Enter your VPC ID (press Enter to use default VPC): " VPC_ID

if [ -z "$VPC_ID" ]; then
    echo "Getting default VPC ID..."
    if [ "$HAS_JQ" = true ]; then
        VPC_ID=$(aws ec2 describe-vpcs --query "Vpcs[?IsDefault].VpcId" --output text)
    else
        VPC_ID=$(aws ec2 describe-vpcs --output text | grep -A1 "IsDefault.*true" | grep "vpc-" | awk '{print $2}' | head -1)
    fi
    
    if [ -z "$VPC_ID" ]; then
        echo "ERROR: Could not find default VPC. Please specify a VPC ID manually."
        echo "List VPCs: aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,IsDefault]' --output table"
        exit 1
    fi
    echo "Using default VPC: $VPC_ID"
fi

echo "Getting a subnet in VPC: $VPC_ID..."
if [ "$HAS_JQ" = true ]; then
    SUBNET_ID=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=[$VPC_ID]" --query "Subnets[0].SubnetId" --output text)
else
    SUBNET_ID=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=[$VPC_ID]" --output text | grep "subnet-" | awk '{print $8}' | head -1)
fi

if [ -z "$SUBNET_ID" ]; then
    echo "ERROR: Could not find a subnet in VPC $VPC_ID"
    echo "List subnets: aws ec2 describe-subnets --filters \"Name=vpc-id,Values=[$VPC_ID]\" --query 'Subnets[*].[SubnetId,AvailabilityZone]' --output table"
    exit 1
fi
echo "Using subnet: $SUBNET_ID"

read -p "Enter instance type [t3.large]: " INSTANCE_TYPE
INSTANCE_TYPE=${INSTANCE_TYPE:-t3.large}

read -p "Enter stack name [alchemists-chimera]: " STACK_NAME
STACK_NAME=${STACK_NAME:-alchemists-chimera}

echo ""
echo "=========================================="
echo "Deployment Summary:"
echo "=========================================="
echo "KeyPair:        $KEY_NAME"
echo "VPC ID:         $VPC_ID"
echo "Subnet ID:      $SUBNET_ID"
echo "Instance Type:  $INSTANCE_TYPE"
echo "Stack Name:     $STACK_NAME"
echo "Template:       $(pwd)/cloudformation-ec2.yaml"
echo "=========================================="

# Validate VPC ID format
if [[ ! "$VPC_ID" =~ ^vpc-[0-9a-fA-F]{8,17}$ ]]; then
    echo "ERROR: VPC ID '$VPC_ID' doesn't match expected format."
    echo "Expected format: vpc- followed by 8-17 hexadecimal characters (0-9, a-f, A-F)"
    exit 1
fi

# Validate subnet ID format
if [[ ! "$SUBNET_ID" =~ ^subnet-[0-9a-fA-F]{8,17}$ ]]; then
    echo "ERROR: Subnet ID '$SUBNET_ID' doesn't match expected format."
    echo "Expected format: subnet- followed by 8-17 hexadecimal characters (0-9, a-f, A-F)"
    exit 1
fi

echo "✓ Parameter format validation passed"

read -p "Proceed with deployment? (y/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

echo "Deploying CloudFormation stack..."
aws cloudformation deploy \
    --template-file cloudformation-ec2.yaml \
    --stack-name "$STACK_NAME" \
    --parameter-overrides \
        "KeyName=$KEY_NAME" \
        "InstanceType=$INSTANCE_TYPE" \
        "VpcId=$VPC_ID" \
        "SubnetId=$SUBNET_ID" \
        "RepoUrl=https://github.com/froilan-sia/alchemists-chimera.git" \
    --capabilities CAPABILITY_IAM

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "Deployment Complete!"
    echo "=========================================="
    echo "Getting stack outputs..."
    
    # Get stack outputs
    STREAMLIT_URL=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --query "Stacks[0].Outputs[?OutputKey=='StreamlitAppUrl'].OutputValue" \
        --output text 2>/dev/null || echo "")
    
    FASTAPI_URL=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --query "Stacks[0].Outputs[?OutputKey=='FastApiDocsUrl'].OutputValue" \
        --output text 2>/dev/null || echo "")
    
    SSH_CMD=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --query "Stacks[0].Outputs[?OutputKey=='SshCommand'].OutputValue" \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$STREAMLIT_URL" ]; then
        echo "Streamlit UI:     $STREAMLIT_URL"
    fi
    if [ -n "$FASTAPI_URL" ]; then
        echo "FastAPI Docs:     $FASTAPI_URL"
    fi
    if [ -n "$SSH_CMD" ]; then
        echo "SSH Command:      $SSH_CMD"
    fi
    
    echo ""
    echo "=========================================="
    echo "Next Steps:"
    echo "1. Wait 5-10 minutes for the instance to fully initialize"
    echo "2. Access the Streamlit UI at the URL above"
    echo "3. SSH into the instance if needed for debugging"
    echo "4. To delete the stack: aws cloudformation delete-stack --stack-name $STACK_NAME"
    echo "=========================================="
else
    echo ""
    echo "=========================================="
    echo "Deployment Failed!"
    echo "=========================================="
    echo "Common issues:"
    echo "1. Check that your VPC ID and subnet ID are correct"
    echo "2. Ensure your KeyPair exists in the region"
    echo "3. Check IAM permissions for CloudFormation"
    echo "4. Try deploying manually to see detailed error:"
    echo "   aws cloudformation deploy --template-file cloudformation-ec2.yaml \\"
    echo "     --stack-name \"$STACK_NAME\" \\"
    echo "     --parameter-overrides KeyName=\"$KEY_NAME\" VpcId=\"$VPC_ID\" SubnetId=\"$SUBNET_ID\" \\"
    echo "     --capabilities CAPABILITY_IAM"
    echo "=========================================="
    exit 1
fi
