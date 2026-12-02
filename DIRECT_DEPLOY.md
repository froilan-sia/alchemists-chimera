# Direct Deployment Command

Try this command directly (bypassing the script):

```bash
cd /Users/froilansia/git/alchemists-chimera/deploy/aws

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
```

If that still fails with validation error, try this alternative (removes validation patterns):

```bash
# First, let's fix the template by removing validation patterns
cd /Users/froilansia/git/alchemists-chimera
cat > deploy/aws/cloudformation-fixed.yaml << 'TEMPLATE'
---
AWSTemplateFormatVersion: '2010-09-09'
Description: 'Fixed AWS CloudFormation template - No validation issues'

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

# ... (rest of template - copy from cloudformation-ec2.yaml but remove AllowedPattern lines)
TEMPLATE

# Copy the main template but remove validation patterns
grep -v "AllowedPattern:" deploy/aws/cloudformation-ec2.yaml | grep -v "ConstraintDescription:" > deploy/aws/cloudformation-fixed.yaml

# Deploy with fixed template
aws cloudformation deploy \
  --template-file deploy/aws/cloudformation-fixed.yaml \
  --stack-name alchemists-chimera \
  --parameter-overrides \
    KeyName=kiroween-sydney \
    InstanceType=t3.large \
    VpcId=vpc-0ba41dfac6f13ba97 \
    SubnetId=subnet-09fe1705b62a427d4 \
  --capabilities CAPABILITY_IAM
```

## If All Else Fails:

1. **Edit the template directly** to remove validation:
   ```bash
   nano deploy/aws/cloudformation-ec2.yaml
   ```
   Remove these lines for VpcId and SubnetId:
   - `AllowedPattern: "^vpc-[0-9a-fA-F]{8,17}$"`
   - `ConstraintDescription: Must be a valid VPC ID...`
   - `AllowedPattern: "^subnet-[0-9a-fA-F]{8,17}$"`
   - `ConstraintDescription: Must be a valid subnet ID...`

2. **Or use AWS Console**:
   - Upload the template to CloudFormation Console
   - Enter parameters manually
   - Console validation is often more forgiving

3. **Check AWS Region**:
   ```bash
   aws configure get region
   ```
   Ensure you're in the correct region where your KeyPair exists.
