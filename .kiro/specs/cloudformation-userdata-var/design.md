# CloudFormation UserData Variable Bugfix Design

## Overview

This bugfix addresses an issue in the AWS CloudFormation template where bash variable `${PUBLIC_IP}` inside the UserData script is being incorrectly interpreted as a CloudFormation resource dependency. When CloudFormation processes the template, it attempts to resolve `${PUBLIC_IP}` as a template parameter or resource reference within the `!Sub` intrinsic function, causing deployment failures. The fix involves proper escaping of bash variables in CloudFormation UserData scripts.

## Glossary

- **Bug_Condition (C)**: The condition that triggers the bug - when `${VAR}` syntax appears inside CloudFormation `!Sub` function UserData and CloudFormation attempts to resolve it as a template reference
- **Property (P)**: The desired behavior - bash variables in UserData should be properly escaped to prevent CloudFormation interpretation
- **Preservation**: All other CloudFormation template functionality must remain unchanged including resource definitions, parameters, outputs, and security group configurations
- **!Sub**: CloudFormation intrinsic function that substitutes variables in strings
- **UserData**: EC2 instance initialization script that runs when the instance launches
- **Fn::Base64**: CloudFormation function that encodes UserData script in base64

## Bug Details

### Bug Condition

The bug manifests when the CloudFormation template is deployed and CloudFormation attempts to process the UserData script. The `${PUBLIC_IP}` variable in the docker run command is being interpreted as a CloudFormation resource reference rather than a bash variable, causing template validation or deployment failures.

**Formal Specification:**
```
FUNCTION isBugCondition(template)
  INPUT: template of type CloudFormationTemplate
  OUTPUT: boolean
  
  RETURN EXISTS line IN template.UserData 
         WHERE line CONTAINS "${PUBLIC_IP}"
         AND line IS INSIDE Fn::Base64: !Sub |
         AND NOT line CONTAINS "$${PUBLIC_IP}"
END FUNCTION
```

### Examples

- **Example 1**: Line 161 `-e PUBLIC_API_BASE_URL=http://${PUBLIC_IP}:8000 \` causes CloudFormation to look for a resource named `PUBLIC_IP`
- **Expected**: CloudFormation should treat `${PUBLIC_IP}` as bash variable syntax
- **Actual**: CloudFormation tries to resolve it as template parameter/resource
- **Error**: Template validation fails with "Template error: instance of Fn::Sub references invalid resource attribute PUBLIC_IP"

- **Example 2**: Similar issue occurs in log lines 176-178 with `${PUBLIC_IP}` references
- **Expected**: Bash variable substitution at instance runtime
- **Actual**: CloudFormation template processing error

- **Example 3**: The bash script correctly sets `PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)` but the variable isn't properly escaped for CloudFormation
- **Expected**: Proper escaping: `$${PUBLIC_IP}` for CloudFormation `!Sub` context
- **Actual**: Unescaped `${PUBLIC_IP}` causes template interpretation

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**
- All CloudFormation resource definitions (EC2 instance, Security Group, Elastic IP) must remain functionally identical
- Parameter definitions and validation must remain unchanged
- Output values and references must continue to work correctly
- Security group ingress rules must remain the same
- Instance configuration (AMI, instance type, block devices) must be preserved
- The overall deployment architecture and workflow must be unchanged

**Scope:**
All template elements that do NOT involve bash variable escaping in UserData should be completely unaffected by this fix. This includes:
- Resource property definitions outside UserData
- Parameter declarations and constraints
- Output definitions and value references
- Intrinsic function usage elsewhere in the template
- Tags and metadata

## Hypothesized Root Cause

Based on the bug description, the most likely issues are:

1. **Incorrect CloudFormation `!Sub` Syntax**: When using `!Sub` for UserData, bash variables need double-dollar escaping (`$${VAR}`) to prevent CloudFormation from interpreting them as template references
   - CloudFormation `!Sub` processes `${}` patterns first
   - Bash variable syntax conflicts with CloudFormation substitution syntax
   - The escape sequence `$${` tells CloudFormation to output `${` literally

2. **Missing CloudFormation Documentation Awareness**: The template author may not have been aware of the escaping requirement for bash variables inside `!Sub` blocks
   - Common pitfall when embedding bash scripts in CloudFormation
   - Easy to miss during template development

3. **Alternative Approach Consideration**: The template could use CloudFormation's `Fn::Join` or multiple `!Sub` sections instead of escaping, but escaping is the standard solution

4. **Testing Gap**: The template may not have been fully validated with CloudFormation's strict parsing before deployment attempts

## Correctness Properties

Property 1: Bug Condition - Bash Variables Properly Escaped

_For any_ CloudFormation template where bash variables appear inside `!Sub` function UserData, the fixed template SHALL use `$${VAR}` syntax for all bash variables to prevent CloudFormation from interpreting them as template references.

**Validates: Requirements 2.1, 2.2**

Property 2: Preservation - Template Structure Unchanged

_For any_ template element outside the UserData bash variable escaping context, the fixed template SHALL produce exactly the same CloudFormation resources, parameters, outputs, and configuration as the original template, preserving all deployment functionality.

**Validates: Requirements 3.1, 3.2**

## Fix Implementation

### Changes Required

Assuming our root cause analysis is correct:

**File**: `/Users/froilansia/git/alchemists-chimera/deploy/aws/cloudformation-ec2.yaml`

**Section**: UserData script lines containing bash variable references

**Specific Changes**:
1. **Line 82**: Already correct - bash variable assignment `PUBLIC_IP=$(curl...)` doesn't need escaping
2. **Line 94**: Change `-e PUBLIC_API_BASE_URL=http://${PUBLIC_IP}:8000 \` to `-e PUBLIC_API_BASE_URL=http://$${PUBLIC_IP}:8000 \`
3. **Line 134**: Change `echo "Public IP: ${PUBLIC_IP}" >> /var/log/chimera-deploy.log` to `echo "Public IP: $${PUBLIC_IP}" >> /var/log/chimera-deploy.log`
4. **Line 135**: Change `echo "Streamlit UI: http://${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log` to `echo "Streamlit UI: http://$${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log`
5. **Line 136**: Change `echo "FastAPI Docs: http://${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log` to `echo "FastAPI Docs: http://$${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log`

**Alternative Approach Considered**: 
- Use `Fn::Join` with separate literal strings instead of `!Sub`
- Use multiple `!Sub` sections for different parts of the script
- **Chosen Solution**: Double-dollar escaping is the CloudFormation best practice and maintains script readability

## Testing Strategy

### Validation Approach

The testing strategy follows a two-phase approach: first, surface counterexamples that demonstrate the bug on unfixed code, then verify the fix works correctly and preserves existing behavior.

### Exploratory Bug Condition Checking

**Goal**: Surface counterexamples that demonstrate the bug BEFORE implementing the fix. Confirm or refute the root cause analysis. If we refute, we will need to re-hypothesize.

**Test Plan**: Use CloudFormation template validation tools to check the UNFIXED template. We can use `aws cloudformation validate-template` or deploy to a test stack to observe failures.

**Test Cases**:
1. **Template Validation Test**: Run `aws cloudformation validate-template` on unfixed template (will fail on unfixed code)
2. **Dry-run Deployment Test**: Attempt `aws cloudformation create-stack` with `--dry-run` flag (will fail on unfixed code)
3. **Actual Deployment Test**: Create a test stack in a sandbox AWS account (will fail on unfixed code)
4. **Edge Case Test**: Check if other bash variables in the template have similar issues (may fail on unfixed code)

**Expected Counterexamples**:
- CloudFormation template validation errors referencing "invalid resource attribute PUBLIC_IP"
- Deployment failures with "Template error" messages
- Possible causes: incorrect escaping, misunderstanding of CloudFormation `!Sub` behavior

### Fix Checking

**Goal**: Verify that for all inputs where the bug condition holds, the fixed function produces the expected behavior.

**Pseudocode:**
```
FOR ALL template WHERE isBugCondition(template) DO
  result := applyFix(template)
  ASSERT validateTemplate(result) = SUCCESS
END FOR
```

### Preservation Checking

**Goal**: Verify that for all inputs where the bug condition does NOT hold, the fixed function produces the same result as the original function.

**Pseudocode:**
```
FOR ALL templateSection WHERE NOT isBugCondition(templateSection) DO
  ASSERT originalTemplate(templateSection) = fixedTemplate(templateSection)
END FOR
```

**Testing Approach**: Property-based testing is recommended for preservation checking because:
- It generates many test cases automatically across the input domain
- It catches edge cases that manual unit tests might miss
- It provides strong guarantees that behavior is unchanged for all non-buggy inputs

**Test Plan**: Observe behavior on UNFIXED template first for non-UserData sections, then write tests to verify this continues after fix.

**Test Cases**:
1. **Resource Preservation Test**: Verify all CloudFormation resources (EC2, SecurityGroup, EIP) have identical properties after fix
2. **Parameter Preservation Test**: Verify parameter definitions, defaults, and constraints remain unchanged
3. **Output Preservation Test**: Verify output values and references continue to work correctly
4. **Security Group Preservation Test**: Verify ingress rules and configurations are unchanged

### Unit Tests

- Test individual line replacements for proper escaping
- Test that bash variable assignment line remains unchanged
- Test that non-bash-variable lines remain unchanged
- Test edge cases (empty variables, special characters)

### Property-Based Tests

- Generate random CloudFormation templates with similar patterns and verify escaping works correctly
- Generate random bash scripts and verify proper CloudFormation escaping
- Test that escaped templates pass CloudFormation validation across many scenarios

### Integration Tests

- Full template validation with AWS CloudFormation service
- Test deployment in sandbox AWS environment
- Verify instance launches successfully with correct UserData execution
- Test that application endpoints are accessible after deployment