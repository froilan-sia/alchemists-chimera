# CloudFormation Optional VPC/Subnet Bugfix Design

## Overview

The CloudFormation template for deploying the Alchemist's Chimera application requires users to provide VpcId and SubnetId parameters, which creates a barrier to entry especially for Free Tier users who may not know their VPC/subnet IDs. The bug manifests when users deploy the stack without providing these parameters, causing CloudFormation to fail with "Parameters: [VpcId, SubnetId] must have values". This design document formalizes the bug condition, defines the expected behavior, and outlines a hybrid solution that makes parameters optional while maintaining backward compatibility.

## Glossary

- **Bug_Condition (C)**: The condition that triggers the bug - when VpcId or SubnetId parameters are empty or not provided during CloudFormation deployment
- **Property (P)**: The desired behavior when parameters are missing - the system should use sensible defaults or provide clear guidance
- **Preservation**: Existing functionality when parameters are explicitly provided must remain unchanged by the fix
- **VpcId**: AWS VPC ID parameter in CloudFormation template
- **SubnetId**: AWS Subnet ID parameter in CloudFormation template  
- **DefaultVpc**: The default VPC that exists in most AWS accounts (created automatically in each region)
- **DefaultSubnet**: A subnet within the default VPC that can be automatically selected

## Bug Details

### Bug Condition

The bug manifests when a user attempts to deploy the CloudFormation stack without providing VpcId and/or SubnetId parameters. The CloudFormation service validates that parameters marked with AWS-specific types (`AWS::EC2::VPC::Id` and `AWS::EC2::Subnet::Id`) must have values, but doesn't provide sensible defaults for users who don't know their VPC/subnet IDs or want a simpler deployment experience.

**Formal Specification:**
```
FUNCTION isBugCondition(deploymentInput)
  INPUT: deploymentInput of type CloudFormationParameters
  OUTPUT: boolean
  
  RETURN (deploymentInput.VpcId IS NULL OR deploymentInput.VpcId = '')
         OR (deploymentInput.SubnetId IS NULL OR deploymentInput.SubnetId = '')
         AND CloudFormationValidationFails(deploymentInput)
END FUNCTION
```

### Examples

- **Example 1**: User runs `aws cloudformation deploy` without VpcId parameter - **Expected**: Deployment succeeds using default VPC, **Actual**: Deployment fails with "Parameters: [VpcId] must have values"
- **Example 2**: User runs `aws cloudformation deploy` without SubnetId parameter - **Expected**: Deployment succeeds using default subnet in VPC, **Actual**: Deployment fails with "Parameters: [SubnetId] must have values"
- **Example 3**: User runs `aws cloudformation deploy` without both parameters - **Expected**: Deployment succeeds using default VPC and subnet, **Actual**: Deployment fails with "Parameters: [VpcId, SubnetId] must have values"
- **Edge Case Example**: User provides invalid VPC ID - **Expected**: Clear error message about invalid VPC, **Actual**: (should remain unchanged - CloudFormation validates)

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**
- When VpcId parameter is explicitly provided, the system must continue to use the specified VPC
- When SubnetId parameter is explicitly provided, the system must continue to use the specified subnet
- When both parameters are explicitly provided, the system must continue to deploy using the specified VPC and subnet
- All existing resource creation (EC2 instance, security group, Elastic IP, EBS volume) must continue to work exactly as before
- Security group rules and network configurations must remain unchanged for provided VPC/subnet

**Scope:**
All deployments where VpcId and SubnetId parameters are explicitly provided should be completely unaffected by this fix. This includes:
- Existing deployment scripts that provide these parameters
- Advanced users who want to deploy to specific VPC/subnets
- Production deployments with custom network configurations

## Hypothesized Root Cause

Based on the bug description and CloudFormation behavior analysis, the root causes are:

1. **AWS-Specific Parameter Types**: Using `AWS::EC2::VPC::Id` and `AWS::EC2::Subnet::Id` parameter types requires values to be provided, as these types have built-in validation that checks parameter existence in the AWS account.

2. **Missing Default Values**: The parameters don't have default values specified, making them required parameters in CloudFormation's validation logic.

3. **No Fallback Mechanism**: The template doesn't include logic to handle missing parameters by using AWS defaults (default VPC) or providing clear user guidance.

4. **Complexity of AWS Defaults**: While AWS creates a default VPC in each region, CloudFormation doesn't have intrinsic functions to automatically retrieve it, requiring custom resource or parameter transformation logic.

## Correctness Properties

Property 1: Bug Condition - Missing VPC/Subnet Parameters

_For any_ CloudFormation deployment input where VpcId or SubnetId parameters are empty or not provided (isBugCondition returns true), the fixed template SHALL either deploy successfully using sensible defaults (default VPC/subnet) or provide clear guidance to the user about parameter requirements, avoiding the "Parameters must have values" error.

**Validates: Requirements 2.1, 2.2, 2.3**

Property 2: Preservation - Explicit Parameter Provisioning

_For any_ CloudFormation deployment input where VpcId and SubnetId parameters are explicitly provided (isBugCondition returns false), the fixed template SHALL produce exactly the same deployment behavior as the original template, preserving all existing functionality for deployments with explicit network configuration.

**Validates: Requirements 3.1, 3.2, 3.3, 3.4**

## Fix Implementation

### Changes Required

Based on analysis of the design options and AWS CloudFormation capabilities, the optimal solution is a hybrid approach:

**File**: `/Users/froilansia/git/alchemists-chimera/deploy/aws/cloudformation-ec2.yaml`

**Specific Changes**:
1. **Change Parameter Types**: Convert from `AWS::EC2::VPC::Id` and `AWS::EC2::Subnet::Id` to `String` type to allow optional parameters
   - This enables parameters to be optional or have empty default values
   - Maintain validation through constraints rather than AWS-specific types

2. **Add Default Values**: Provide empty string defaults with clear descriptions
   - `VpcId`: Default to empty string with description explaining default VPC will be used
   - `SubnetId`: Default to empty string with description explaining default subnet will be used

3. **Add CloudFormation Conditions**: Create conditions to check if parameters are provided
   - `UseProvidedVpc`: Checks if VpcId is not empty
   - `UseProvidedSubnet`: Checks if SubnetId is not empty
   - `UseDefaultVpc`: Inverse of UseProvidedVpc
   - `UseDefaultSubnet`: Inverse of UseProvidedSubnet

4. **Add Custom Resource for Default VPC**: Create an AWS::CloudFormation::CustomResource or use AWS::SSM::Parameter to retrieve default VPC when not provided
   - Use AWS Lambda-backed custom resource to call AWS EC2 DescribeVpcs API
   - Filter for VPCs where `IsDefault = true`
   - Return default VPC ID for use in template

5. **Add Custom Resource for Default Subnet**: Similar approach for default subnet
   - Use default VPC ID (either provided or retrieved)
   - Call DescribeSubnets API to find a subnet in the VPC
   - Prefer public subnets in default VPC for easier access

6. **Update Resource References**: Modify SecurityGroup and EC2 Instance resources to use conditional references
   - SecurityGroup VpcId: `!If [UseProvidedVpc, !Ref VpcId, !GetAtt DefaultVpcResource.VpcId]`
   - EC2 Instance SubnetId: `!If [UseProvidedSubnet, !Ref SubnetId, !GetAtt DefaultSubnetResource.SubnetId]`

7. **Improve Documentation**: Update parameter descriptions and add deployment examples
   - Add examples showing both with and without VPC/subnet parameters
   - Document that default VPC will be used if not specified
   - Warn about potential issues with default VPC (e.g., if deleted)

### Implementation Details

**Parameter Changes**:
```yaml
VpcId:
  Type: String
  Description: |
    (Optional) VPC ID where the instance will be launched.
    If not provided, the default VPC in the region will be used.
    Most AWS accounts have a default VPC created automatically.
  Default: ''
  AllowedPattern: '^$|^vpc-[0-9a-f]{8,17}$'
  ConstraintDescription: Must be a valid VPC ID (vpc-xxxxxxxx) or empty for default VPC

SubnetId:
  Type: String
  Description: |
    (Optional) Subnet ID where the instance will be launched.
    If not provided, a subnet in the VPC (default or specified) will be selected.
    For default VPC, a public subnet will be chosen if available.
  Default: ''
  AllowedPattern: '^$|^subnet-[0-9a-f]{8,17}$'
  ConstraintDescription: Must be a valid Subnet ID (subnet-xxxxxxxx) or empty for default subnet
```

**Condition Definitions**:
```yaml
Conditions:
  UseProvidedVpc: !Not [!Equals [!Ref VpcId, '']]
  UseProvidedSubnet: !Not [!Equals [!Ref SubnetId, '']]
  UseDefaultVpc: !Equals [!Ref VpcId, '']
  UseDefaultSubnet: !Equals [!Ref SubnetId, '']
```

## Testing Strategy

### Validation Approach

The testing strategy follows a two-phase approach: first, surface counterexamples that demonstrate the bug on unfixed code, then verify the fix works correctly and preserves existing behavior.

### Exploratory Bug Condition Checking

**Goal**: Surface counterexamples that demonstrate the bug BEFORE implementing the fix. Confirm that the root cause analysis is correct.

**Test Plan**: Deploy the UNFIXED CloudFormation template with missing parameters to observe the failures and understand the exact error conditions.

**Test Cases**:
1. **Missing VpcId Test**: Deploy without VpcId parameter (will fail on unfixed code)
2. **Missing SubnetId Test**: Deploy without SubnetId parameter (will fail on unfixed code)  
3. **Missing Both Test**: Deploy without both parameters (will fail on unfixed code)
4. **Valid Parameters Test**: Deploy with valid parameters (should succeed on unfixed code)

**Expected Counterexamples**:
- CloudFormation fails with "Parameters: [VpcId] must have values" when VpcId missing
- CloudFormation fails with "Parameters: [SubnetId] must have values" when SubnetId missing
- Confirms that AWS-specific parameter types require values

### Fix Checking

**Goal**: Verify that for all inputs where the bug condition holds (missing parameters), the fixed function produces the expected behavior.

**Pseudocode:**
```
FOR ALL deploymentInput WHERE isBugCondition(deploymentInput) DO
  result := deployCloudFormation_fixed(deploymentInput)
  ASSERT deploymentSucceeds(result) OR providesClearGuidance(result)
END FOR
```

### Preservation Checking

**Goal**: Verify that for all inputs where the bug condition does NOT hold (parameters provided), the fixed function produces the same result as the original function.

**Pseudocode:**
```
FOR ALL deploymentInput WHERE NOT isBugCondition(deploymentInput) DO
  ASSERT deployCloudFormation_original(deploymentInput) = deployCloudFormation_fixed(deploymentInput)
END FOR
```

**Testing Approach**: Use AWS CloudFormation validation and deployment tests to ensure backward compatibility.

**Test Plan**: Deploy with various parameter combinations on UNFIXED code first to establish baseline behavior, then verify the same behavior after fix.

**Test Cases**:
1. **Explicit VPC/Subnet Preservation**: Deploy with explicit VpcId and SubnetId, verify all resources created correctly
2. **Security Group Rules Preservation**: Verify security group rules are unchanged when parameters provided
3. **Network Configuration Preservation**: Verify EC2 instance network configuration matches provided VPC/subnet
4. **Output Values Preservation**: Verify stack outputs (URLs, IPs, IDs) are consistent

### Unit Tests

- **CloudFormation Template Validation**: Use `cfn-lint` or AWS CloudFormation validate-template to check template syntax
- **Parameter Validation Tests**: Verify parameter constraints and descriptions
- **Condition Logic Tests**: Validate CloudFormation condition expressions work correctly
- **Resource Reference Tests**: Check that conditional references resolve properly

### Property-Based Tests

- **Random Parameter Combinations**: Generate random valid/invalid parameter values and test template behavior
- **Parameter Edge Cases**: Test empty strings, valid IDs, invalid patterns across many scenarios
- **AWS Region Variations**: Test behavior across different AWS regions (default VPC availability may vary)

### Integration Tests

- **Full Deployment Test**: Deploy the fixed template without parameters (should succeed with default VPC)
- **Explicit Parameter Test**: Deploy with explicit parameters (should match original behavior)
- **Mixed Parameter Test**: Deploy with VpcId but no SubnetId (should use provided VPC, default subnet)
- **Error Case Test**: Deploy with invalid VPC ID (should fail with appropriate error)
- **Cleanup Test**: Verify stack deletion works correctly for all deployment scenarios