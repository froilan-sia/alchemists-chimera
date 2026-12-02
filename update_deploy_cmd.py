import re

# Read the README
with open('README.md', 'r') as f:
    content = f.read()

# Update the deployment command example
content = re.sub(
    r'aws cloudformation deploy[^`]*```',
    '''aws cloudformation deploy \\
  --template-file deploy/aws/cloudformation-ec2.yaml \\
  --stack-name alchemists-chimera \\
  --parameter-overrides \\
    KeyName=your-keypair-name \\
    InstanceType=t3.large \\
    VpcId=vpc-12345678 \\  # Replace with your VPC ID
    SubnetId=subnet-12345678 \\  # Replace with your subnet ID
    RepoUrl=https://github.com/froilan-sia/alchemists-chimera.git \\
  --capabilities CAPABILITY_IAM```''',
    content
)

# Also need to update the template defaults explanation
# Find and update the section about template defaults
if "REPLACE_WITH_YOUR_VPC_ID" in content:
    # Already updated
    pass
else:
    # Add note about replacing defaults
    content = content.replace(
        '### Deployment Steps',
        '''### Deployment Steps

**Important**: Before deploying, edit the CloudFormation template (`deploy/aws/cloudformation-ec2.yaml`) and replace:
- `REPLACE_WITH_YOUR_VPC_ID` with your actual VPC ID
- `REPLACE_WITH_YOUR_SUBNET_ID` with your actual subnet ID

Or override these values using the `--parameter-overrides` flag as shown below.
'''
    )

# Write updated README
with open('README.md', 'w') as f:
    f.write(content)

print("Updated deployment command in README")
