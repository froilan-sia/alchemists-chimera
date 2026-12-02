#!/bin/bash
set -e

echo "=========================================="
echo "Fixing CloudFormation Deployment"
echo "=========================================="

cd deploy/aws

echo "1. Creating a clean template without !Sub in UserData..."
cat > cloudformation-fixed.yaml << 'TEMPLATE'
---
AWSTemplateFormatVersion: '2010-09-09'
Description: 'Fixed CloudFormation template - No !Sub in UserData'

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
      GroupDescription: Security group for Alchemist'\''s Chimera EC2 instance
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
          Value: Alchemist'\''s Chimera
        - Key: Kiroween
          Value: '2026'
      UserData:
        Fn::Base64: |
          #!/bin/bash
          set -Eeuo pipefail
          
          # Log start
          echo "Starting Alchemist'\''s Chimera deployment..." > /var/log/chimera-deploy.log
          
          # Get public IP
          PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)
          echo "Public IP: \${PUBLIC_IP}" >> /var/log/chimera-deploy.log
          
          # Update system
          apt-get update >> /var/log/chimera-deploy.log 2>&1
          
          # Install Docker
          apt-get install -y docker.io >> /var/log/chimera-deploy.log 2>&1
          
          # Install Git
          apt-get install -y git >> /var/log/chimera-deploy.log 2>&1
          
          # Clone repo
          mkdir -p /opt
          cd /opt
          git clone https://github.com/froilan-sia/alchemists-chimera.git alchemists-chimera >> /var/log/chimera-deploy.log 2>&1
          cd alchemists-chimera
          
          # Build and run (simplified)
          echo "Building Docker image..." >> /var/log/chimera-deploy.log
          docker build -t alchemists-chimera . >> /var/log/chimera-deploy.log 2>&1
          
          echo "Starting container..." >> /var/log/chimera-deploy.log
          docker run -d \
            --name alchemists-chimera \
            --restart unless-stopped \
            -p 7860:7860 \
            -p 8000:8000 \
            -e FASTAPI_HOST=0.0.0.0 \
            -e PUBLIC_API_BASE_URL=http://\${PUBLIC_IP}:8000 \
            alchemists-chimera >> /var/log/chimera-deploy.log 2>&1
          
          echo "Deployment complete!" >> /var/log/chimera-deploy.log
          echo "Streamlit UI: http://\${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log
          echo "FastAPI Docs: http://\${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log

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
    Value: !Sub 'http://\${ChimeraElasticIP}:7860'

  FastApiDocsUrl:
    Description: URL to access the FastAPI Swagger documentation
    Value: !Sub 'http://\${ChimeraElasticIP}:8000/docs'

  SshCommand:
    Description: SSH command to connect to the instance
    Value: !Sub 'ssh -i \${KeyName}.pem ubuntu@\${ChimeraElasticIP}'

  InstanceId:
    Description: EC2 instance ID
    Value: !Ref ChimeraInstance
TEMPLATE

echo "✅ Created fixed template"
echo ""
echo "2. Deploying with fixed template..."
echo ""

aws cloudformation deploy \
    --template-file cloudformation-fixed.yaml \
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
    echo ""
    echo "Getting outputs..."
    
    sleep 2
    
    echo "Streamlit UI will be available at:"
    aws cloudformation describe-stacks \
        --stack-name alchemists-chimera \
        --query "Stacks[0].Outputs[?OutputKey=='StreamlitAppUrl'].OutputValue" \
        --output text
    
    echo ""
    echo "The instance will take 5-10 minutes to initialize."
    echo "Check deployment logs on the instance:"
    echo "  ssh -i kiroween-sydney.pem ubuntu@[IP_ADDRESS] 'cat /var/log/chimera-deploy.log'"
else
    echo ""
    echo "=========================================="
    echo "❌ Deployment still failed."
    echo "=========================================="
    echo ""
    echo "Last resort: Try deploying with AWS Console:"
    echo "1. Go to AWS CloudFormation Console"
    echo "2. Upload 'cloudformation-fixed.yaml'"
    echo "3. Enter parameters manually"
    echo "4. Use the Console's validation (more forgiving)"
fi
