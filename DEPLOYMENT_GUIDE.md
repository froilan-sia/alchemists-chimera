# Quick Deployment Guide

## For Most Users (Recommended)

### Use CloudFormation - No Node.js Upgrade Needed

1. **Navigate to deployment directory**:
   ```bash
   cd /Users/froilansia/git/alchemists-chimera/deploy/aws
   ```

2. **Run the interactive deployment script**:
   ```bash
   ./deploy.sh
   ```

3. **Follow the prompts** - The script will:
   - Check for AWS CLI
   - Help you find your VPC and subnet IDs
   - Show a deployment summary
   - Deploy the stack
   - Show the URLs after deployment

## Alternative Methods

### Manual CloudFormation Deployment

If you prefer manual control:

```bash
# Get your VPC and subnet IDs
VPC_ID=$(aws ec2 describe-vpcs --query "Vpcs[?IsDefault].VpcId" --output text)
SUBNET_ID=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=[$VPC_ID]" --query "Subnets[0].SubnetId" --output text)

# Deploy
aws cloudformation deploy \
  --template-file cloudformation-ec2.yaml \
  --stack-name alchemists-chimera \
  --parameter-overrides \
    KeyName=your-keypair \
    VpcId=$VPC_ID \
    SubnetId=$SUBNET_ID \
  --capabilities CAPABILITY_IAM
```

### CDK Deployment (Advanced)

Only use if you have Node.js 22+ installed:

```bash
cd deploy/cdk
# Check Node.js version first
node --version  # Must be 22.x.x or higher

# If Node.js is outdated, upgrade it first
# See deploy/cdk/NODE_UPGRADE.md for instructions

npm install
cdk bootstrap  # First time only
cdk deploy
```

## Troubleshooting

### Common Issues:

1. **Node.js version error**:
   - Use CloudFormation instead of CDK
   - Or upgrade Node.js to version 22+

2. **AWS CLI not installed**:
   - Install from: https://aws.amazon.com/cli/

3. **No default VPC found**:
   - List VPCs: `aws ec2 describe-vpcs --query "Vpcs[*].[VpcId,IsDefault]" --output table`
   - Use a VPC ID from the list

4. **KeyPair doesn't exist**:
   - Create one in AWS Console or with: `aws ec2 create-key-pair --key-name YourKeyName`

## Cleanup

To delete the deployment and avoid charges:

```bash
aws cloudformation delete-stack --stack-name alchemists-chimera
```

## Support

- CloudFormation template: `deploy/aws/cloudformation-ec2.yaml`
- CDK code: `deploy/cdk/`
- Main documentation: `README.md`
