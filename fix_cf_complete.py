import re

# Read the template
with open('deploy/aws/cloudformation-ec2.yaml', 'r') as f:
    content = f.read()

# First, let's see the structure
lines = content.split('\n')

# We need to:
# 1. Already changed parameters to String with empty defaults (done)
# 2. Add Conditions section after Parameters
# 3. Add Custom Resources for default VPC/subnet discovery
# 4. Update resource references to use !If conditions

# Find where to insert Conditions (after Parameters section, before Resources)
param_end = content.find('Resources:')
if param_end == -1:
    print("ERROR: Could not find Resources section")
    exit(1)

# Build the new template
new_content = content[:param_end]

# Add Conditions section
conditions_section = '''
Conditions:
  HasVpcId: !Not [!Equals [!Ref VpcId, ""]]
  HasSubnetId: !Not [!Equals [!Ref SubnetId, ""]]
  
  UseDefaultVpc: !Equals [!Ref VpcId, ""]
  UseDefaultSubnet: !Equals [!Ref SubnetId, ""]
'''

new_content += conditions_section + '\n\n' + content[param_end:]

# Now we need to add Custom Resources and update existing resource references
# This is getting complex... Let me write a simpler version

print("Added Conditions section to CloudFormation template")
print("Note: Still need to add Custom Resources and update resource references")
print("This requires more complex CloudFormation logic")

# For now, let's write the simpler version back
with open('deploy/aws/cloudformation-ec2.yaml', 'w') as f:
    f.write(new_content)
