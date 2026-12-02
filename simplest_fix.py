import re

# Read the template
with open('deploy/aws/cloudformation-ec2.yaml', 'r') as f:
    content = f.read()

# The simplest fix: provide clear examples and make parameters required
# but with example values that users need to replace

# Update VpcId description with example and command
content = re.sub(
    r'VpcId:\s*\n\s*Type: String\s*\n\s*Description: [^\n]*\n',
    '''VpcId:
    Type: String
    Description: VPC ID where the instance will be launched (REQUIRED). Example: vpc-12345678. Run: aws ec2 describe-vpcs --query "Vpcs[?IsDefault].VpcId" --output text
    Default: "REPLACE_WITH_YOUR_VPC_ID"
    AllowedPattern: "^vpc-[0-9a-f]{8,17}$"
    ConstraintDescription: Must be a valid VPC ID
''',
    content
)

# Update SubnetId description with example and command
content = re.sub(
    r'SubnetId:\s*\n\s*Type: String\s*\n\s*Description: [^\n]*\n',
    '''SubnetId:
    Type: String
    Description: Subnet ID where the instance will be launched (REQUIRED). Example: subnet-12345678. Run: aws ec2 describe-subnets --filters "Name=vpc-id,Values=[YOUR_VPC_ID]" --query "Subnets[0].SubnetId" --output text
    Default: "REPLACE_WITH_YOUR_SUBNET_ID"
    AllowedPattern: "^subnet-[0-9a-f]{8,17}$"
    ConstraintDescription: Must be a valid subnet ID
''',
    content
)

# Remove the Conditions section we added (too complex for simple fix)
# Find and remove Conditions section
lines = content.split('\n')
in_conditions = False
filtered_lines = []
for line in lines:
    if line.strip() == 'Conditions:':
        in_conditions = True
        continue
    if in_conditions and line.strip() and not line.startswith('  '):
        in_conditions = False
    if not in_conditions:
        filtered_lines.append(line)

content = '\n'.join(filtered_lines)

# Write the fixed template
with open('deploy/aws/cloudformation-ec2.yaml', 'w') as f:
    f.write(content)

print("Simplified CloudFormation template fix applied")
print("Users must replace REPLACE_WITH_YOUR_VPC_ID and REPLACE_WITH_YOUR_SUBNET_ID")
print("with actual values from their AWS account")
