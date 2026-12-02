# Implementation Plan

## Overview

This document outlines the implementation tasks for fixing the CloudFormation UserData variable escaping bug. The bug involves `${PUBLIC_IP}` variables in the CloudFormation template's UserData script being incorrectly interpreted as CloudFormation resource references instead of bash variables. The fix requires escaping bash variables with double-dollar syntax (`$${PUBLIC_IP}`) to prevent CloudFormation from attempting to resolve them as template parameters or resources.

## Tasks

- [ ] 1. Write bug condition exploration test
  - **Property 1: Bug Condition** - CloudFormation UserData Variable Escaping Bug
  - **CRITICAL**: This test MUST FAIL on unfixed code - failure confirms the bug exists
  - **DO NOT attempt to fix the test or the code when it fails**
  - **NOTE**: This test encodes the expected behavior - it will validate the fix when it passes after implementation
  - **GOAL**: Surface counterexamples that demonstrate the bug exists
  - **Scoped PBT Approach**: For this deterministic bug, scope the property to the concrete failing lines in the CloudFormation template
  - Test implementation details from Bug Condition in design: Check that `cloudformation-ec2.yaml` contains `${PUBLIC_IP}` in UserData section inside `!Sub` function
  - The test assertions should match the Expected Behavior Properties from design: All `${PUBLIC_IP}` occurrences in UserData should be escaped as `$${PUBLIC_IP}`
  - Run test on UNFIXED code
  - **EXPECTED OUTCOME**: Test FAILS (this is correct - it proves the bug exists)
  - Document counterexamples found: Lines with unescaped `${PUBLIC_IP}` in UserData section
  - Mark task complete when test is written, run, and failure is documented
  - _Requirements: Bug Condition section from design_

- [ ] 2. Write preservation property tests (BEFORE implementing fix)
  - **Property 2: Preservation** - CloudFormation Template Structure Preservation
  - **IMPORTANT**: Follow observation-first methodology
  - Observe behavior on UNFIXED code for non-buggy inputs: All template sections outside UserData
  - Write property-based tests capturing observed behavior patterns from Preservation Requirements:
    1. All CloudFormation resource definitions (EC2 instance, Security Group, Elastic IP) have identical properties
    2. Parameter definitions, defaults, and constraints remain unchanged
    3. Output values and references continue to work correctly
    4. Security group ingress rules remain the same
    5. Instance configuration (AMI, instance type, block devices) is preserved
  - Property-based testing generates many test cases for stronger guarantees
  - Run tests on UNFIXED code
  - **EXPECTED OUTCOME**: Tests PASS (this confirms baseline behavior to preserve)
  - Mark task complete when tests are written, run, and passing on unfixed code
  - _Requirements: Preservation Requirements section from design_

- [ ] 3. Fix for CloudFormation UserData variable escaping bug

  - [ ] 3.1 Implement the fix
    - **File**: `/Users/froilansia/git/alchemists-chimera/deploy/aws/cloudformation-ec2.yaml`
    - **Change 1**: Line ~94: Change `-e PUBLIC_API_BASE_URL=http://${PUBLIC_IP}:8000 \` to `-e PUBLIC_API_BASE_URL=http://$${PUBLIC_IP}:8000 \`
    - **Change 2**: Line ~134: Change `echo "Public IP: ${PUBLIC_IP}" >> /var/log/chimera-deploy.log` to `echo "Public IP: $${PUBLIC_IP}" >> /var/log/chimera-deploy.log`
    - **Change 3**: Line ~135: Change `echo "Streamlit UI: http://${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log` to `echo "Streamlit UI: http://$${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log`
    - **Change 4**: Line ~136: Change `echo "FastAPI Docs: http://${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log` to `echo "FastAPI Docs: http://$${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log`
    - **Note**: Line 82 `PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)` remains unchanged (doesn't need escaping)
    - _Bug_Condition: isBugCondition(template) where template.UserData contains "${PUBLIC_IP}" inside Fn::Base64: !Sub |_
    - _Expected_Behavior: expectedBehavior(result) from design - bash variables in UserData should be properly escaped as `$${PUBLIC_IP}`_
    - _Preservation: Preservation Requirements from design - all template elements outside UserData must remain unchanged_
    - _Requirements: Fix Implementation section from design_

  - [ ] 3.2 Verify bug condition exploration test now passes
    - **Property 1: Expected Behavior** - CloudFormation UserData Variable Escaping Fixed
    - **IMPORTANT**: Re-run the SAME test from task 1 - do NOT write a new test
    - The test from task 1 encodes the expected behavior
    - When this test passes, it confirms the expected behavior is satisfied
    - Run bug condition exploration test from step 1 on FIXED code
    - **EXPECTED OUTCOME**: Test PASSES (confirms bug is fixed)
    - _Requirements: Expected Behavior Properties from design_

  - [ ] 3.3 Verify preservation tests still pass
    - **Property 2: Preservation** - CloudFormation Template Structure Unchanged
    - **IMPORTANT**: Re-run the SAME tests from task 2 - do NOT write new tests
    - Run preservation property tests from step 2 on FIXED code
    - **EXPECTED OUTCOME**: Tests PASS (confirms no regressions)
    - Confirm all tests still pass after fix (no regressions)

- [ ] 4. Checkpoint - Ensure all tests pass
  - Run comprehensive test suite including bug condition and preservation tests
  - Verify CloudFormation template passes validation with AWS CloudFormation service
  - Ensure deployment would succeed (test with dry-run if AWS credentials available)
  - Document that all tests pass and bug is fixed
  - Update any related documentation if needed
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- **Bug Location**: `/Users/froilansia/git/alchemists-chimera/deploy/aws/cloudformation-ec2.yaml`
- **Bug Condition**: `${PUBLIC_IP}` appears in UserData section inside `!Sub` function without proper escaping
- **Expected Fix**: Change `${PUBLIC_IP}` to `$${PUBLIC_IP}` in 4 locations in the UserData script
- **Preservation**: All other CloudFormation template elements (resources, parameters, outputs, security groups) must remain unchanged
- **Testing Strategy**: Follow bugfix workflow with exploration tests before fix, preservation tests, then implementation and verification
- **AWS Dependencies**: Testing may require AWS credentials for CloudFormation validation tests
- **Risk Assessment**: Low risk - only affects bash variable escaping syntax, no functional changes to deployment logic