# AWS CDK Deployment for Alchemist's Chimera

This directory contains TypeScript AWS CDK (Cloud Development Kit) code for deploying The Alchemist's Chimera to AWS EC2.

## Prerequisites

1. **Node.js v22 or later** (Node 20 reached end-of-life in April 2026)
   ```bash
   node --version  # Should show v22.x.x or higher
   ```
2. **AWS CDK CLI**: `npm install -g aws-cdk`
3. **AWS CLI configured** with appropriate credentials
4. **TypeScript**: `npm install -g typescript`

## Setup

1. Install dependencies:
   ```bash
   cd deploy/cdk
   npm install
   ```

2. Bootstrap CDK in your AWS account (first time only):
   ```bash
   cdk bootstrap
   ```

## Deployment

### Option 1: Deploy with default VPC/subnet (recommended for Free Tier)
```bash
cdk deploy
```

### Option 2: Deploy with specific VPC/subnet
```bash
cdk deploy --context vpcId=vpc-12345678 --context subnetId=subnet-12345678
```

### Option 3: Deploy with specific key pair
```bash
cdk deploy --context keyName=your-keypair-name
```

### Option 4: Synthesize CloudFormation template
```bash
cdk synth
```

## Configuration

Edit `lib/alchemists-chimera-stack.ts` to customize:
- Instance type
- Volume size
- Security group rules
- Environment variables

## Cleanup
```bash
cdk destroy
```

## Advantages over CloudFormation YAML
- **Type Safety**: TypeScript prevents many common errors
- **Programmatic**: Use loops, conditions, and abstractions
- **Automatic VPC Discovery**: No need to manually find VPC/subnet IDs
- **Reusability**: Share constructs across stacks
- **Testing**: Write unit tests for infrastructure
- **IDE Support**: Better autocomplete and error checking

## Node.js Version Note
This project requires Node.js v22 or later as Node.js v20 reached end-of-life in April 2026. If you see warnings about Node.js version, upgrade using:
- **macOS/Linux**: `nvm install 22 && nvm use 22`
- **Windows**: Download from [nodejs.org](https://nodejs.org)
- **Package Managers**: 
  - `brew install node@22` (Homebrew)
  - `apt install nodejs` (Ubuntu/Debian, check version)
