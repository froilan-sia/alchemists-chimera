# Bugfix Requirements Document

## Introduction

The CloudFormation template `cloudformation-ec2.yaml` fails to deploy with error "Template format error: Unresolved resource dependencies [PUBLIC_IP] in the Resources block of the template." This occurs because the UserData script contains `${PUBLIC_IP}` references that CloudFormation's `!Sub` function attempts to resolve as CloudFormation parameters or resource attributes, but `PUBLIC_IP` is not defined in the template. The script attempts to fetch the public IP via EC2 instance metadata, but CloudFormation interprets the `${PUBLIC_IP}` syntax as a template reference.

## Bug Analysis

### Current Behavior (Defect)

1.1 WHEN CloudFormation template contains `${PUBLIC_IP}` in UserData script within `!Sub` function THEN the system fails with "Unresolved resource dependencies [PUBLIC_IP]" error
1.2 WHEN UserData script tries to use bash variable substitution for `PUBLIC_IP` within CloudFormation's `!Sub` context THEN the system incorrectly interprets `${PUBLIC_IP}` as a CloudFormation reference

### Expected Behavior (Correct)

2.1 WHEN CloudFormation template contains bash variable `${PUBLIC_IP}` in UserData script THEN the system SHALL escape the `$` sign or use proper CloudFormation reference to the Elastic IP
2.2 WHEN UserData script needs the instance's public IP address THEN the system SHALL either use the Elastic IP resource reference `!Ref ChimeraElasticIP` or escape bash variables from CloudFormation substitution

### Unchanged Behavior (Regression Prevention)

3.1 WHEN CloudFormation template deploys successfully THEN the system SHALL CONTINUE TO create EC2 instance with attached Elastic IP
3.2 WHEN EC2 instance launches THEN the system SHALL CONTINUE TO run Docker container with correct environment variables including PUBLIC_API_BASE_URL
3.3 WHEN UserData script executes THEN the system SHALL CONTINUE TO correctly set up the application with all required dependencies