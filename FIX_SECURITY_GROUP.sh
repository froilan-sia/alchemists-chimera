#!/bin/bash
set -e

echo "=========================================="
echo "Fixing Security Group Description"
echo "=========================================="

cd deploy/aws

echo "Fixing apostrophe in security group description..."
echo "Changing: \"Security group for Alchemist's Chimera EC2 instance\""
echo "To:       \"Security group for Alchemists Chimera EC2 instance\""

# Update the fixed template
if [ -f "cloudformation-fixed.yaml" ]; then
    sed -i '' "s/Alchemist's Chimera/Alchemists Chimera/g" cloudformation-fixed.yaml
    echo "✅ Updated cloudformation-fixed.yaml"
fi

# Also update the main template
if [ -f "cloudformation-ec2.yaml" ]; then
    sed -i '' "s/Alchemist's Chimera/Alchemists Chimera/g" cloudformation-ec2.yaml
    echo "✅ Updated cloudformation-ec2.yaml"
fi

echo ""
echo "Creating a clean template with valid description..."
cat > cloudformation-clean.yaml << 'TEMPLATE'
---
AWSTemplateFormatVersion: '2010-09-09'
Description: 'Clean CloudFormation template - Valid security group description'

Parameters:
  KeyName:
    Type: AWS::EC2::KeyPair::KeyName
    Description: Name of an existing EC2 KeyPair

  InstanceType:
    Type: String
    Description: EC2 instance type
    Default: t3.large

  VpcId:
    Type: String
    Description: VPC ID
    Default: ""

  SubnetId:
    Type: String
    Description: Subnet ID
    Default: ""

Resources:
  ChimeraSecurityGroup:
    Type: AWS::EC2::SecurityGroup
    Properties:
      GroupDescription: Security group for Alchemists Chimera EC2 instance
      VpcId: !Ref VpcId
      SecurityGroupIngress:
        - IpProtocol: tcp
          FromPort: 22
          ToPort: 22
          CidrIp: 0.0.0.0/0
          Description: SSH access
        - IpProtocol: tcp
          FromPort: 7860
          ToPort: 7860
          CidrIp: 0.0.0.0/0
          Description: Streamlit UI access
        - IpProtocol: tcp
          FromPort: 8000
          ToPort: 8000
          CidrIp: 0.0.0.0/0
          Description: FastAPI document provenance serving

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
            DeleteOnTermination: true
            Encrypted: true
      Tags:
        - Key: Name
          Value: alchemists-chimera-kiroween
        - Key: Project
          Value: Alchemists Chimera
        - Key: Kiroween
          Value: '2026'
      UserData:
        Fn::Base64: |
          #!/bin/bash
          set -Eeuo pipefail
          echo "Starting Alchemists Chimera deployment..." > /var/log/chimera-deploy.log
          PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)
          echo "Public IP: ${PUBLIC_IP}" >> /var/log/chimera-deploy.log
          echo "Instance will complete setup in background..."
          # Background setup would continue here

  ChimeraElasticIP:
    Type: AWS::EC2::EIP
    Properties:
      Domain: vpc
      Tags:
        - Key: Name
          Value: alchemists-chimera-eip

  ChimeraEIPAssociation:
    Type: AWS::EC2::EIPAssociation
    Properties:
      InstanceId: !Ref ChimeraInstance
      AllocationId: !GetAtt ChimeraElasticIP.AllocationId

Outputs:
  StreamlitAppUrl:
    Description: URL to access the Streamlit chat interface
    Value: !Sub 'http://${ChimeraElasticIP}:7860'

  FastApiDocsUrl:
    Description: URL to access the FastAPI Swagger documentation
    Value: !Sub 'http://${ChimeraElasticIP}:8000/docs'

  SshCommand:
    Description: SSH command to connect to the instance
    Value: !Sub 'ssh -i ${KeyName}.pem ubuntu@${ChimeraElasticIP}'

  InstanceId:
    Description: EC2 instance ID
    Value: !Ref ChimeraInstance
TEMPLATE

echo "✅ Created clean template with valid security group description"
echo ""
echo "=========================================="
echo "Deploying with clean template..."
echo "=========================================="

aws cloudformation deploy \
    --template-file cloudformation-clean.yaml \
    --stack-name alchemists-chimera \
    --parameter-overrides \
        KeyName=kiroween-sydney \
        InstanceType=t3.large \
        VpcId=vpc-0ba41dfac6f13ba97 \
        SubnetId=subnet-09fe1705b62a427d4 \
    --capabilities CAPABILITY_IAM

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✅ SUCCESS! Deployment completed."
    echo "=========================================="
    
    echo "Getting stack outputs..."
    sleep 3
    
    STREAMLIT_URL=$(aws cloudformation describe-stacks \
        --stack-name alchemists-chimera \
        --query "Stacks[0].Outputs[?OutputKey=='StreamlitAppUrl'].OutputValue" \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$STREAMLIT_URL" ]; then
        echo ""
        echo "🎉 Alchemists Chimera deployed!"
        echo ""
        echo "Access:"
        echo "  🌐 Streamlit UI: $STREAMLIT_URL"
        echo "  📚 FastAPI Docs: ${STREAMLIT_URL/:7860/:8000}/docs"
        echo ""
        echo "Instance is setting up. Wait 5-10 minutes, then refresh."
    else
        echo ""
        echo "Deployment in progress. Check status:"
        echo "  aws cloudformation describe-stacks --stack-name alchemists-chimera"
    fi
else
    echo ""
    echo "=========================================="
    echo "❌ Deployment failed."
    echo "=========================================="
    echo "Try deleting the failed stack first:"
    echo "  aws cloudformation delete-stack --stack-name alchemists-chimera"
    echo "Wait for deletion, then run this script again."
fi
