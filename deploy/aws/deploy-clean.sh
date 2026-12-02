#!/bin/bash
set -e

echo "=========================================="
echo "Alchemist's Chimera - Clean AWS Deployment"
echo "=========================================="
echo "Using template WITHOUT parameter validation"
echo "=========================================="

# Check for AWS CLI
if ! command -v aws &> /dev/null; then
    echo "ERROR: AWS CLI is not installed or not in PATH."
    echo "Please install AWS CLI: https://aws.amazon.com/cli/"
    exit 1
fi

# Get parameters
read -p "Enter your EC2 KeyPair name: " KEY_NAME
read -p "Enter your VPC ID (press Enter to use default VPC): " VPC_ID

if [ -z "$VPC_ID" ]; then
    echo "Getting default VPC ID..."
    VPC_ID=$(aws ec2 describe-vpcs --query "Vpcs[?IsDefault].VpcId" --output text 2>/dev/null || aws ec2 describe-vpcs --output text | grep -A1 "IsDefault.*true" | grep "vpc-" | awk '{print $2}' | head -1)
    
    if [ -z "$VPC_ID" ]; then
        echo "ERROR: Could not find default VPC. Please specify a VPC ID manually."
        echo "List VPCs: aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,IsDefault]' --output table"
        exit 1
    fi
    echo "Using default VPC: $VPC_ID"
fi

echo "Getting a subnet in VPC: $VPC_ID..."
SUBNET_ID=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=[$VPC_ID]" --query "Subnets[0].SubnetId" --output text 2>/dev/null || aws ec2 describe-subnets --filters "Name=vpc-id,Values=[$VPC_ID]" --output text | grep "subnet-" | awk '{print $8}' | head -1)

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
    echo "✅ Deployment Complete!"
    echo "=========================================="
    
    # Try to get outputs
    echo "Getting stack outputs..."
    sleep 5  # Give CloudFormation time to create outputs
    
    STREAMLIT_URL=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --query "Stacks[0].Outputs[?OutputKey=='StreamlitAppUrl'].OutputValue" \
        --output text 2>/dev/null || echo "Not available yet")
    
    if [ "$STREAMLIT_URL" != "Not available yet" ]; then
        echo "Streamlit UI:     $STREAMLIT_URL"
        echo "FastAPI Docs:     ${STREAMLIT_URL/:7860/:8000}/docs"
    fi
    
    SSH_CMD=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --query "Stacks[0].Outputs[?OutputKey=='SshCommand'].OutputValue" \
        --output text 2>/dev/null || echo "ssh -i $KEY_NAME.pem ubuntu@[IP_ADDRESS]")
    
    echo "SSH Command:      $SSH_CMD"
    
    echo ""
    echo "=========================================="
    echo "Next Steps:"
    echo "1. Wait 5-10 minutes for the instance to fully initialize"
    echo "2. The instance will automatically:"
    echo "   - Install Docker and Git"
    echo "   - Clone the repository"
    echo "   - Build and run the Docker container"
    echo "3. Access the Streamlit UI at the URL above"
    echo "4. To delete: aws cloudformation delete-stack --stack-name $STACK_NAME"
    echo "=========================================="
else
    echo ""
    echo "=========================================="
    echo "❌ Deployment Failed!"
    echo "=========================================="
    echo "Troubleshooting steps:"
    echo ""
    echo "1. Check KeyPair exists in this region:"
    echo "   aws ec2 describe-key-pairs --key-name \"$KEY_NAME\""
    echo ""
    echo "2. Verify VPC and subnet IDs:"
    echo "   aws ec2 describe-vpcs --vpc-ids \"$VPC_ID\""
    echo "   aws ec2 describe-subnets --subnet-ids \"$SUBNET_ID\""
    echo ""
    echo "3. Check IAM permissions:"
    echo "   Ensure your IAM user/role has permissions for:"
    echo "   - CloudFormation"
    echo "   - EC2 (instances, security groups, EIPs)"
    echo "   - VPC"
    echo ""
    echo "4. Try manual deployment to see full error:"
    echo "   aws cloudformation deploy --template-file cloudformation-ec2.yaml \\"
    echo "     --stack-name \"$STACK_NAME\" \\"
    echo "     --parameter-overrides \\"
    echo "        KeyName=\"$KEY_NAME\" \\"
    echo "        InstanceType=\"$INSTANCE_TYPE\" \\"
    echo "        VpcId=\"$VPC_ID\" \\"
    echo "        SubnetId=\"$SUBNET_ID\" \\"
    echo "     --capabilities CAPABILITY_IAM"
    echo "=========================================="
    exit 1
fi
