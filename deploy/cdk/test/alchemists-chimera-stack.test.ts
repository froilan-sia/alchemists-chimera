import * as cdk from 'aws-cdk-lib';
import { Template } from 'aws-cdk-lib/assertions';
import { AlchemistsChimeraStack } from '../lib/alchemists-chimera-stack';

test('CDK Stack creates EC2 instance', () => {
  const app = new cdk.App();
  const stack = new AlchemistsChimeraStack(app, 'TestStack', {});
  const template = Template.fromStack(stack);

  // Should have an EC2 instance
  template.hasResourceProperties('AWS::EC2::Instance', {
    InstanceType: 't3.large',
  });

  // Should have a Security Group
  template.resourceCountIs('AWS::EC2::SecurityGroup', 1);

  // Should have an Elastic IP
  template.resourceCountIs('AWS::EC2::EIP', 1);

  // Should have outputs
  template.hasOutput('StreamlitAppUrl', {});
  template.hasOutput('FastApiDocsUrl', {});
});
