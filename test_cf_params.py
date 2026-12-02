#!/usr/bin/env python3
"""Test that CloudFormation template parameter fixes are correct."""

import re

def test_parameter_definitions():
    """Test that VpcId and SubnetId parameters have proper definitions."""
    
    with open('deploy/aws/cloudformation-ec2.yaml', 'r') as f:
        content = f.read()
    
    tests_passed = True
    
    # Test 1: VpcId should have Type: String
    if 'VpcId:\n    Type: String' not in content:
        print("ERROR: VpcId should have Type: String")
        tests_passed = False
    else:
        print("✓ VpcId has Type: String")
    
    # Test 2: VpcId should have Default value
    if 'Default: "REPLACE_WITH_YOUR_VPC_ID"' not in content:
        print("ERROR: VpcId missing Default value")
        tests_passed = False
    else:
        print("✓ VpcId has Default value")
    
    # Test 3: VpcId should have AllowedPattern
    if 'AllowedPattern: "^vpc-[0-9a-f]{8,17}$"' not in content:
        print("ERROR: VpcId missing AllowedPattern")
        tests_passed = False
    else:
        print("✓ VpcId has AllowedPattern validation")
    
    # Test 4: SubnetId should have Type: String
    if 'SubnetId:\n    Type: String' not in content:
        print("ERROR: SubnetId should have Type: String")
        tests_passed = False
    else:
        print("✓ SubnetId has Type: String")
    
    # Test 5: SubnetId should have Default value
    if 'Default: "REPLACE_WITH_YOUR_SUBNET_ID"' not in content:
        print("ERROR: SubnetId missing Default value")
        tests_passed = False
    else:
        print("✓ SubnetId has Default value")
    
    # Test 6: SubnetId should have AllowedPattern
    if 'AllowedPattern: "^subnet-[0-9a-f]{8,17}$"' not in content:
        print("ERROR: SubnetId missing AllowedPattern")
        tests_passed = False
    else:
        print("✓ SubnetId has AllowedPattern validation")
    
    # Test 7: No Conditions section (we removed it for simplicity)
    if 'Conditions:' in content:
        print("ERROR: Conditions section should not exist in simplified fix")
        tests_passed = False
    else:
        print("✓ No complex Conditions section (simplified approach)")
    
    # Test 8: Resource references still use !Ref
    if 'VpcId: !Ref VpcId' not in content:
        print("ERROR: SecurityGroup missing VpcId reference")
        tests_passed = False
    else:
        print("✓ SecurityGroup references VpcId correctly")
    
    if 'SubnetId: !Ref SubnetId' not in content:
        print("ERROR: EC2 Instance missing SubnetId reference")
        tests_passed = False
    else:
        print("✓ EC2 Instance references SubnetId correctly")
    
    return tests_passed

def test_template_completeness():
    """Test that template has all required CloudFormation sections."""
    
    with open('deploy/aws/cloudformation-ec2.yaml', 'r') as f:
        content = f.read()
    
    required_sections = [
        'AWSTemplateFormatVersion',
        'Description',
        'Parameters',
        'Resources',
        'Outputs'
    ]
    
    for section in required_sections:
        if section not in content:
            print(f"ERROR: Missing required section: {section}")
            return False
    
    print("✓ Template has all required CloudFormation sections")
    return True

if __name__ == '__main__':
    print("Testing CloudFormation template parameter fixes...")
    print("=" * 60)
    
    tests = [
        test_parameter_definitions,
        test_template_completeness,
    ]
    
    all_passed = True
    for test in tests:
        try:
            if not test():
                all_passed = False
                print(f"✗ Test failed: {test.__name__}")
            else:
                print(f"✓ Test passed: {test.__name__}")
        except Exception as e:
            print(f"✗ Test error in {test.__name__}: {e}")
            all_passed = False
        print()
    
    if all_passed:
        print("=" * 60)
        print("SUCCESS: All CloudFormation template tests passed!")
        print("The template should now deploy without")
        print("'Parameters: [VpcId, SubnetId] must have values' error.")
        print("\nIMPORTANT: Users must replace placeholder values:")
        print("  REPLACE_WITH_YOUR_VPC_ID → actual VPC ID")
        print("  REPLACE_WITH_YOUR_SUBNET_ID → actual subnet ID")
    else:
        print("=" * 60)
        print("FAILURE: Some tests failed")
        exit(1)
