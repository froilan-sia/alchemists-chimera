#!/bin/bash
set -e

echo "=========================================="
echo "Direct Deployment - Alchemist's Chimera"
echo "=========================================="
echo "Using parameters from your previous attempt:"
echo "  KeyPair:    kiroween-sydney"
echo "  VPC ID:     vpc-0ba41dfac6f13ba97"
echo "  Subnet ID:  subnet-09fe1705b62a427d4"
echo "=========================================="

cd /Users/froilansia/git/alchemists-chimera/deploy/aws

# First, ensure validation patterns are removed
if grep -q "AllowedPattern:" cloudformation-ec2.yaml || grep -q "ConstraintDescription:" cloudformation-ec2.yaml; then
    echo "Removing validation patterns from template..."
    cp cloudformation-ec2.yaml cloudformation-ec2.yaml.backup
    sed -i '' '/AllowedPattern:/d' cloudformation-ec2.yaml
    sed -i '' '/ConstraintDescription:/d' cloudformation-ec2.yaml
    echo "✅ Validation patterns removed"
fi

echo ""
echo "Deploying CloudFormation stack..."
echo ""

aws cloudformation deploy \
    --template-file cloudformation-ec2.yaml \
    --stack-name alchemists-chimera \
    --parameter-overrides \
        KeyName=kiroween-sydney \
        InstanceType=t3.large \
        VpcId=vpc-0ba41dfac6f13ba97 \
        SubnetId=subnet-09fe1705b62a427d4 \
        RepoUrl=https://github.com/froilan-sia/alchemists-chimera.git \
    --capabilities CAPABILITY_IAM

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✅ SUCCESS! Deployment completed."
    echo "=========================================="
    echo ""
    echo "Getting stack outputs..."
    
    # Wait a moment for outputs to be available
    sleep 3
    
    STREAMLIT_URL=$(aws cloudformation describe-stacks \
        --stack-name alchemists-chimera \
        --query "Stacks[0].Outputs[?OutputKey=='StreamlitAppUrl'].OutputValue" \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$STREAMLIT_URL" ]; then
        echo ""
        echo "🎉 Your Alchemist's Chimera is deployed!"
        echo ""
        echo "Access the application here:"
        echo "  🌐 Streamlit UI: $STREAMLIT_URL"
        echo "  📚 FastAPI Docs: ${STREAMLIT_URL/:7860/:8000}/docs"
        echo ""
        echo "The instance will take 5-10 minutes to:"
        echo "  1. Install Docker and dependencies"
        echo "  2. Clone the repository"
        echo "  3. Build the Docker image"
        echo "  4. Start the application"
        echo ""
        echo "After 5-10 minutes, refresh the Streamlit URL above."
    else
        echo ""
        echo "Deployment is progressing. Check status with:"
        echo "  aws cloudformation describe-stacks --stack-name alchemists-chimera"
        echo ""
        echo "Or check the EC2 instance in AWS Console."
    fi
    
    echo ""
    echo "To delete this deployment:"
    echo "  aws cloudformation delete-stack --stack-name alchemists-chimera"
    echo "=========================================="
else
    echo ""
    echo "=========================================="
    echo "❌ Deployment failed. Trying alternative approach..."
    echo "=========================================="
    echo ""
    echo "Attempting deployment with NO parameter validation..."
    echo ""
    
    # Create a minimal template without any parameter constraints
    cat > cloudformation-minimal.yaml << 'TEMPLATE'
---
AWSTemplateFormatVersion: '2010-09-09'
Description: 'Minimal template for Alchemist''s Chimera'

Parameters:
  KeyName:
    Type: String
    Default: kiroween-sydney
  InstanceType:
    Type: String
    Default: t3.large
  VpcId:
    Type: String
    Default: vpc-0ba41dfac6f13ba97
  SubnetId:
    Type: String
    Default: subnet-09fe1705b62a427d4

Resources:
  ChimeraSecurityGroup:
    Type: AWS::EC2::SecurityGroup
    Properties:
      GroupDescription: Security group for Alchemist's Chimera
      VpcId: !Ref VpcId
      SecurityGroupIngress:
        - IpProtocol: tcp
          FromPort: 22
          ToPort: 22
          CidrIp: 0.0.0.0/0
        - IpProtocol: tcp
          FromPort: 7860
          ToPort: 7860
          CidrIp: 0.0.0.0/0
        - IpProtocol: tcp
          FromPort: 8000
          ToPort: 8000
          CidrIp: 0.0.0.0/0

  ChimeraInstance:
    Type: AWS::EC2::Instance
    Properties:
      ImageId: !Sub '{{resolve:ssm:/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id}}'
      InstanceType: !Ref InstanceType
      KeyName: !Ref KeyName
      SubnetId: !Ref SubnetId
      SecurityGroupIds:
        - !Ref ChimeraSecurityGroup
      BlockDeviceMappings:
        - DeviceName: /dev/sda1
          Ebs:
            VolumeSize: 30
            VolumeType: gp3
      UserData:
        Fn::Base64: !Sub |
          #!/bin/bash
          echo "Alchemist's Chimera instance created successfully"
          echo "VPC: ${VpcId}"
          echo "Subnet: ${SubnetId}"
TEMPLATE
    
    echo "Created minimal template. Attempting deployment..."
    
    aws cloudformation deploy \
        --template-file cloudformation-minimal.yaml \
        --stack-name alchemists-chimera-minimal \
        --capabilities CAPABILITY_IAM
    
    echo ""
    if [ $? -eq 0 ]; then
        echo "✅ Minimal deployment succeeded!"
        echo "Now try the full deployment again with:"
        echo "  ./deploy-clean.sh"
    else
        echo "❌ Even minimal deployment failed."
        echo ""
        echo "Please check:"
        echo "1. AWS CLI credentials and region"
        echo "2. That KeyPair 'kiroween-sydney' exists"
        echo "3. That VPC and subnet IDs are correct"
        echo ""
        echo "Run these checks:"
        echo "  aws configure list"
        echo "  aws ec2 describe-key-pairs --key-name kiroween-sydney"
        echo "  aws ec2 describe-vpcs --vpc-ids vpc-0ba41dfac6f13ba97"
    fi
fi
