# Implementation Plan

## Overview

Implementation tasks for fixing the CloudFormation template error where VpcId and SubnetId parameters must have values. This follows the bug condition methodology with Property 1 (bug condition) and Property 2 (preservation) tests.

## Tasks

- [ ] 1. Write bug condition exploration test
  - **Property 1: Bug Condition** - Missing VPC/Subnet Parameters Deployment Failure
  - **CRITICAL**: This test MUST FAIL on unfixed code - failure confirms the bug exists
  - **DO NOT attempt to fix the test or the code when it fails**
  - **NOTE**: This test encodes the expected behavior - it will validate the fix when it passes after implementation
  - **GOAL**: Surface counterexamples that demonstrate the bug exists
  - **Scoped PBT Approach**: For deterministic bugs, scope the property to the concrete failing case(s) to ensure reproducibility
  - Test that CloudFormation validation fails when VpcId is empty or missing (from Bug Condition in design)
  - Test that CloudFormation validation fails when SubnetId is empty or missing (from Bug Condition in design)
  - Test that CloudFormation validation fails when both VpcId and SubnetId are empty or missing (from Bug Condition in design)
  - Run test on UNFIXED CloudFormation template `/Users/froilansia/git/alchemists-chimera/deploy/aws/cloudformation-ec2.yaml`
  - **EXPECTED OUTCOME**: Test FAILS (this is correct - it proves the bug exists)
  - Document counterexamples found to understand root cause
  - Mark task complete when test is written, run, and failure is documented
  - _Requirements: 2.1, 2.2, 2.3_

- [ ] 2. Write preservation property tests (BEFORE implementing fix)
  - **Property 2: Preservation** - Explicit VPC/Subnet Parameter Provisioning Behavior
  - **IMPORTANT**: Follow observation-first methodology
  - Observe behavior on UNFIXED code for explicit parameter provisioning
  - Observe: CloudFormation validates successfully when VpcId parameter is explicitly provided with valid VPC ID
  - Observe: CloudFormation validates successfully when SubnetId parameter is explicitly provided with valid subnet ID
  - Observe: CloudFormation validates successfully when both VpcId and SubnetId parameters are explicitly provided with valid IDs
  - Write property-based tests capturing observed behavior patterns from Preservation Requirements
  - Property-based testing generates many test cases for stronger guarantees
  - Run tests on UNFIXED CloudFormation template
  - **EXPECTED OUTCOME**: Tests PASS (this confirms baseline behavior to preserve)
  - Mark task complete when tests are written, run, and passing on unfixed code
  - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [ ] 3. Fix for CloudFormation optional VPC/subnet parameters

  - [ ] 3.1 Change parameter types from AWS-specific to String
    - Change VpcId parameter type from `AWS::EC2::VPC::Id` to `String`
    - Change SubnetId parameter type from `AWS::EC2::Subnet::Id` to `String`
    - Add allowed patterns for validation: `'^$|^vpc-[0-9a-f]{8,17}$'` and `'^$|^subnet-[0-9a-f]{8,17}$'`
    - Update parameter descriptions to indicate optional nature
    - Set default values to empty strings: `Default: ''`
    - Add constraint descriptions explaining valid formats or empty for defaults
    - _Bug_Condition: isBugCondition(input) where input.VpcId IS NULL OR input.VpcId = '' OR input.SubnetId IS NULL OR input.SubnetId = ''_
    - _Expected_Behavior: expectedBehavior(result) from design - either deploy successfully using sensible defaults or provide clear guidance_
    - _Preservation: When parameters are explicitly provided, deployment behavior must remain unchanged from original template_
    - _Requirements: 2.1, 2.2, 2.3, 3.1, 3.2, 3.3, 3.4_

  - [ ] 3.2 Add CloudFormation conditions to check parameter presence
    - Add `Conditions` section to CloudFormation template
    - Create condition: `UseProvidedVpc: !Not [!Equals [!Ref VpcId, '']]`
    - Create condition: `UseProvidedSubnet: !Not [!Equals [!Ref SubnetId, '']]`
    - Create condition: `UseDefaultVpc: !Equals [!Ref VpcId, '']`
    - Create condition: `UseDefaultSubnet: !Equals [!Ref SubnetId, '']`
    - Ensure conditions are placed in correct template section (after Parameters, before Resources)
    - Test condition logic with various input scenarios
    - _Bug_Condition: isBugCondition(input) where parameters are empty or missing_
    - _Expected_Behavior: Conditions correctly identify when to use provided vs default resources_
    - _Preservation: Conditions evaluate correctly when parameters are provided_
    - _Requirements: 2.1, 2.2, 2.3, 3.1, 3.2, 3.3, 3.4_

  - [ ] 3.3 Add custom resources for default VPC and subnet discovery
    - Create AWS Lambda-backed custom resource for default VPC discovery
    - Implement Lambda function to call EC2 DescribeVpcs API with filter `IsDefault = true`
    - Return default VPC ID as resource output
    - Create similar custom resource for default subnet discovery
    - Implement Lambda function to call EC2 DescribeSubnets API
    - Find subnet in the VPC (use default VPC ID from either parameter or custom resource)
    - Prefer public subnets for easier instance access
    - Handle error cases (e.g., no default VPC in region)
    - _Bug_Condition: isBugCondition(input) where VpcId or SubnetId are empty_
    - _Expected_Behavior: Custom resources successfully retrieve default AWS resources when parameters not provided_
    - _Preservation: Custom resources not used when parameters are explicitly provided_
    - _Requirements: 2.1, 2.2, 2.3_

  - [ ] 3.4 Update resource references to use conditional logic
    - Update `ChimeraSecurityGroup` resource: Change `VpcId: !Ref VpcId` to `VpcId: !If [UseProvidedVpc, !Ref VpcId, !GetAtt DefaultVpcResource.VpcId]`
    - Update `ChimeraInstance` resource: Change `SubnetId: !Ref SubnetId` to `SubnetId: !If [UseProvidedSubnet, !Ref SubnetId, !GetAtt DefaultSubnetResource.SubnetId]`
    - Ensure all references to VpcId and SubnetId use conditional logic where appropriate
    - Test resource creation with both empty and provided parameters
    - Verify network configuration is correct in all scenarios
    - _Bug_Condition: isBugCondition(input) where parameters are empty_
    - _Expected_Behavior: Resources use appropriate VPC/subnet (provided or default)_
    - _Preservation: Resources use provided VPC/subnet when parameters are explicitly given_
    - _Requirements: 2.1, 2.2, 2.3, 3.1, 3.2, 3.3, 3.4_

  - [ ] 3.5 Verify bug condition exploration test now passes
    - **Property 1: Expected Behavior** - Missing VPC/Subnet Parameters Deployment Success
    - **IMPORTANT**: Re-run the SAME test from task 1 - do NOT write a new test
    - The test from task 1 encodes the expected behavior
    - When this test passes, it confirms the expected behavior is satisfied
    - Run bug condition exploration test from step 1 on FIXED CloudFormation template
    - **EXPECTED OUTCOME**: Test PASSES (confirms bug is fixed)
    - Verify CloudFormation validation succeeds when VpcId is empty (uses default VPC)
    - Verify CloudFormation validation succeeds when SubnetId is empty (uses default subnet)
    - Verify CloudFormation validation succeeds when both parameters are empty (uses defaults)
    - _Requirements: Expected Behavior Properties from design_

  - [ ] 3.6 Verify preservation tests still pass
    - **Property 2: Preservation** - Explicit VPC/Subnet Parameter Provisioning Behavior
    - **IMPORTANT**: Re-run the SAME tests from task 2 - do NOT write new tests
    - Run preservation property tests from step 2 on FIXED CloudFormation template
    - **EXPECTED OUTCOME**: Tests PASS (confirms no regressions)
    - Verify CloudFormation validation still succeeds when VpcId is explicitly provided
    - Verify CloudFormation validation still succeeds when SubnetId is explicitly provided
    - Verify CloudFormation validation still succeeds when both parameters are explicitly provided
    - Confirm all tests still pass after fix (no regressions)
    - Test deployment with explicit parameters to ensure resource creation unchanged

- [ ] 4. Checkpoint - Ensure all tests pass
  - Run comprehensive test suite on fixed CloudFormation template
  - Test deployment scenarios:
    - Empty VpcId and SubnetId (should use defaults)
    - Provided VpcId, empty SubnetId (should use provided VPC, default subnet)
    - Empty VpcId, provided SubnetId (should use default VPC, provided subnet)
    - Provided VpcId and SubnetId (should use both provided)
  - Verify template passes CloudFormation `validate-template` for all scenarios
  - Confirm all stack outputs (URLs, IPs, IDs) are generated correctly
  - Test stack creation and deletion lifecycle
  - Ensure all tests pass, ask the user if questions arise.


## Notes

- **Task Ordering**: Tasks must be completed in order - exploration tests first, preservation tests second, implementation third
- **Bug Condition Methodology**: Follows bug condition (Property 1) and preservation (Property 2) methodology
- **Testing Strategy**: Use property-based testing for both bug condition exploration and preservation validation
- **CloudFormation Validation**: All changes must maintain CloudFormation template validity and backward compatibility
- **Default VPC Handling**: When parameters are empty, the template should use AWS default VPC and subnet
- **Error Handling**: Invalid parameter values should still produce appropriate CloudFormation validation errors