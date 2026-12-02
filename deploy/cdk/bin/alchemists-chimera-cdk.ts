#!/usr/bin/env node
import * as cdk from 'aws-cdk-lib';
import { AlchemistsChimeraStack } from '../lib/alchemists-chimera-stack';

const app = new cdk.App();

// Get context values or use undefined (CDK will use default VPC)
const vpcId = app.node.tryGetContext('vpcId');
const subnetId = app.node.tryGetContext('subnetId');

new AlchemistsChimeraStack(app, 'AlchemistsChimeraStack', {
  /* If you don't specify 'env', this stack will be environment-agnostic.
   * Account/Region-dependent features and context lookups will not work,
   * but a single synthesized template can be deployed anywhere. */
  env: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION,
  },
  
  // Custom properties
  vpcId,
  subnetId,
  
  /* For more information, see https://docs.aws.amazon.com/cdk/latest/guide/environments.html */
});

// Add tags to all resources in the stack
cdk.Tags.of(app).add('Project', "Alchemist's Chimera");
cdk.Tags.of(app).add('Kiroween', '2026');
cdk.Tags.of(app).add('ManagedBy', 'CDK');
