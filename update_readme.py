import re

# Read the README
with open('README.md', 'r') as f:
    content = f.read()

# Find the AWS deployment section and add instructions
# Look for "## AWS EC2 CloudFormation Deployment"
aws_section = re.search(r'(## AWS EC2 CloudFormation Deployment[\s\S]*?)(?=##\s|$)', content)
if aws_section:
    section_text = aws_section.group(1)
    
    # Add VPC/subnet instructions after Prerequisites
    new_section = section_text.replace(
        '### Prerequisites\n',
        '''### Prerequisites
- AWS CLI configured with appropriate credentials
- Existing EC2 KeyPair for SSH access
- **VPC and Subnet IDs** (required for deployment):

#### Getting VPC and Subnet IDs:
1. **Get your default VPC ID**:
   ```bash
   aws ec2 describe-vpcs --query "Vpcs[?IsDefault].VpcId" --output text
   ```
   
2. **Get a subnet ID in that VPC** (replace VPC_ID with your VPC ID from step 1):
   ```bash
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=[VPC_ID]" --query "Subnets[0].SubnetId" --output text
   ```
   
3. **Alternative: List all VPCs and subnets**:
   ```bash
   # List all VPCs
   aws ec2 describe-vpcs --query "Vpcs[*].[VpcId,IsDefault]" --output table
   
   # List subnets in a VPC
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=[VPC_ID]" --query "Subnets[*].[SubnetId,AvailabilityZone]" --output table
   ```

'''
    )
    
    # Replace the section in content
    content = content.replace(section_text, new_section)
    
    # Write updated README
    with open('README.md', 'w') as f:
        f.write(content)
    
    print("Updated README with VPC/subnet instructions")
else:
    print("ERROR: Could not find AWS deployment section in README")
