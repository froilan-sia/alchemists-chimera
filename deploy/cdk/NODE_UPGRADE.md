# Node.js Upgrade Instructions

The AWS CDK deployment requires Node.js version 22 or later. You are currently running Node.js 20, which reached end-of-life in April 2026.

## Quick Upgrade Options:

### Option 1: Using nvm (Node Version Manager) - Recommended
```bash
# Install nvm if not already installed
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash

# Restart your terminal or run:
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# Install and use Node.js 22
nvm install 22
nvm use 22

# Verify
node --version  # Should show v22.x.x
```

### Option 2: Using Homebrew (macOS)
```bash
# Update Homebrew and install Node.js 22
brew update
brew install node@22

# Add to PATH
echo 'export PATH="/opt/homebrew/opt/node@22/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc

# Verify
node --version  # Should show v22.x.x
```

### Option 3: Direct Download
1. Visit https://nodejs.org/en/download
2. Download Node.js 22.x.x LTS
3. Run the installer

### Option 4: Use CloudFormation Instead
If you can't upgrade Node.js, use the CloudFormation YAML deployment instead:
```bash
cd /Users/froilansia/git/alchemists-chimera
# Follow instructions in README.md for CloudFormation deployment
```

## After Upgrading Node.js:
```bash
cd /Users/froilansia/git/alchemists-chimera/deploy/cdk
npm install  # Reinstall dependencies with new Node.js version
cdk bootstrap  # Should work now
cdk deploy
```

## Verify Current Version:
```bash
node --version
npm --version
```
