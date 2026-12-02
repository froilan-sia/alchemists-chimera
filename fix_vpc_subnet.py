import re

# Read the template
with open('deploy/aws/cloudformation-ec2.yaml', 'r') as f:
    lines = f.readlines()

# Find and update VpcId parameter
updated_lines = []
for i, line in enumerate(lines):
    if line.strip() == 'VpcId:':
        # Update VpcId parameter section
        updated_lines.append(line)
        # Next line should be Type
        if i+1 < len(lines) and 'Type: AWS::EC2::VPC::Id' in lines[i+1]:
            updated_lines.append('    Type: String\n')
            # Skip the original type line
            i += 1
        else:
            updated_lines.append(lines[i+1])
            i += 1
        # Update description and add default
        if i+1 < len(lines) and 'Description:' in lines[i+1]:
            updated_lines.append('    Description: VPC ID where the instance will be launched (e.g., vpc-12345678). Use "aws ec2 describe-vpcs" to find your default VPC.\n')
            # Add default after description
            updated_lines.append('    Default: ""\n')
            updated_lines.append('    AllowedPattern: "^$|^vpc-[0-9a-f]{8,17}$"\n')
            updated_lines.append('    ConstraintDescription: Must be a valid VPC ID or empty string\n')
            i += 1
        else:
            updated_lines.append(lines[i+1])
            i += 1
    elif line.strip() == 'SubnetId:':
        # Update SubnetId parameter section
        updated_lines.append(line)
        # Next line should be Type
        if i+1 < len(lines) and 'Type: AWS::EC2::Subnet::Id' in lines[i+1]:
            updated_lines.append('    Type: String\n')
            # Skip the original type line
            i += 1
        else:
            updated_lines.append(lines[i+1])
            i += 1
        # Update description and add default
        if i+1 < len(lines) and 'Description:' in lines[i+1]:
            updated_lines.append('    Description: Subnet ID where the instance will be launched (e.g., subnet-12345678). Use "aws ec2 describe-subnets" to find subnets in your VPC.\n')
            # Add default after description
            updated_lines.append('    Default: ""\n')
            updated_lines.append('    AllowedPattern: "^$|^subnet-[0-9a-f]{8,17}$"\n')
            updated_lines.append('    ConstraintDescription: Must be a valid subnet ID or empty string\n')
            i += 1
        else:
            updated_lines.append(lines[i+1])
            i += 1
    else:
        updated_lines.append(line)

# Write the fixed template
with open('deploy/aws/cloudformation-ec2.yaml', 'w') as f:
    f.writelines(updated_lines)

print("Updated CloudFormation template parameters")
