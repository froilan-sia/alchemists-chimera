import * as cdk from 'aws-cdk-lib';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as iam from 'aws-cdk-lib/aws-iam';
import { Construct } from 'constructs';

export interface AlchemistsChimeraStackProps extends cdk.StackProps {
  /** Optional VPC ID. If not provided, uses default VPC */
  readonly vpcId?: string;
  /** Optional Subnet ID. If not provided, uses first subnet in VPC */
  readonly subnetId?: string;
}

export class AlchemistsChimeraStack extends cdk.Stack {
  constructor(scope: Construct, id: string, props: AlchemistsChimeraStackProps) {
    super(scope, id, props);

    // Get or create VPC
    let vpc: ec2.IVpc;
    if (props.vpcId) {
      // Use specified VPC
      vpc = ec2.Vpc.fromLookup(this, 'Vpc', {
        vpcId: props.vpcId,
      });
    } else {
      // Use default VPC
      vpc = ec2.Vpc.fromLookup(this, 'Vpc', {
        isDefault: true,
      });
    }

    // Select subnet
    let subnetSelection: ec2.SubnetSelection;
    if (props.subnetId) {
      // Use specified subnet
      subnetSelection = {
        subnetType: ec2.SubnetType.PUBLIC,
        subnetFilters: [ec2.SubnetFilter.byIds([props.subnetId!])],
      };
    } else {
      // Use first public subnet
      subnetSelection = {
        subnetType: ec2.SubnetType.PUBLIC,
      };
    }

    // Security Group
    const securityGroup = new ec2.SecurityGroup(this, 'ChimeraSecurityGroup', {
      vpc,
      description: 'Security group for Alchemist\'s Chimera EC2 instance',
      allowAllOutbound: true,
    });

    // Allow SSH access
    securityGroup.addIngressRule(
      ec2.Peer.anyIpv4(),
      ec2.Port.tcp(22),
      'SSH access'
    );

    // Allow Streamlit UI access
    securityGroup.addIngressRule(
      ec2.Peer.anyIpv4(),
      ec2.Port.tcp(7860),
      'Streamlit UI access'
    );

    // Allow FastAPI document provenance serving
    securityGroup.addIngressRule(
      ec2.Peer.anyIpv4(),
      ec2.Port.tcp(8000),
      'FastAPI document provenance serving'
    );

    // IAM Role for EC2 instance
    const instanceRole = new iam.Role(this, 'InstanceRole', {
      assumedBy: new iam.ServicePrincipal('ec2.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonSSMManagedInstanceCore'),
      ],
    });

    // Add permissions for EC2 instance metadata service
    instanceRole.addToPolicy(new iam.PolicyStatement({
      actions: ['ec2:DescribeInstances'],
      resources: ['*'],
    }));

    // User data script
    const userData = ec2.UserData.forLinux();
    userData.addCommands(
      '#!/bin/bash',
      'set -Eeuo pipefail',
      '',
      '# Update system and install Docker, Git',
      'apt-get update',
      'apt-get install -y \\',
      '  apt-transport-https \\',
      '  ca-certificates \\',
      '  curl \\',
      '  gnupg \\',
      '  lsb-release \\',
      '  software-properties-common',
      '',
      '# Install Docker',
      'curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg',
      'echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null',
      'apt-get update',
      'apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin',
      '',
      '# Install Git',
      'apt-get install -y git',
      '',
      '# Clone the repository',
      'mkdir -p /opt',
      'cd /opt',
      'git clone https://github.com/froilan-sia/alchemists-chimera.git alchemists-chimera',
      'cd alchemists-chimera',
      '',
      '# Get public IP for PUBLIC_API_BASE_URL environment variable',
      'PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)',
      '',
      '# Build Docker image',
      'docker build -t alchemists-chimera .',
      '',
      '# Run container with appropriate ports and environment variables',
      'docker run -d \\',
      '  --name alchemists-chimera \\',
      '  --restart unless-stopped \\',
      '  -p 7860:7860 \\',
      '  -p 8000:8000 \\',
      '  -e FASTAPI_HOST=0.0.0.0 \\',
      '  -e PUBLIC_API_BASE_URL=http://${PUBLIC_IP}:8000 \\',
      '  -v /opt/alchemists-chimera/data:/app/data \\',
      '  -v /opt/alchemists-chimera/models:/app/models \\',
      '  alchemists-chimera',
      '',
      '# Create systemd service for automatic restart on instance reboot',
      'cat > /etc/systemd/system/alchemists-chimera.service << \'EOF\'',
      '[Unit]',
      'Description=Alchemist\'s Chimera Docker Container',
      'Requires=docker.service',
      'After=docker.service',
      '',
      '[Service]',
      'Type=simple',
      'ExecStart=/usr/bin/docker start -a alchemists-chimera',
      'ExecStop=/usr/bin/docker stop -t 2 alchemists-chimera',
      'Restart=always',
      'RestartSec=10',
      '',
      '[Install]',
      'WantedBy=multi-user.target',
      'EOF',
      '',
      'systemctl daemon-reload',
      'systemctl enable alchemists-chimera.service',
      '',
      '# Log deployment',
      'echo "Alchemist\'s Chimera deployed successfully" > /var/log/chimera-deploy.log',
      'echo "Public IP: ${PUBLIC_IP}" >> /var/log/chimera-deploy.log',
      'echo "Streamlit UI: http://${PUBLIC_IP}:7860" >> /var/log/chimera-deploy.log',
      'echo "FastAPI Docs: http://${PUBLIC_IP}:8000/docs" >> /var/log/chimera-deploy.log'
    );

    // EC2 Instance
    const instance = new ec2.Instance(this, 'ChimeraInstance', {
      vpc,
      vpcSubnets: subnetSelection,
      instanceType: new ec2.InstanceType('t3.large'),
      machineImage: ec2.MachineImage.fromSsmParameter(
        '/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id'
      ),
      securityGroup,
      role: instanceRole,
      keyName: this.node.tryGetContext('keyName') || undefined,
      blockDevices: [
        {
          deviceName: '/dev/sda1',
          volume: ec2.BlockDeviceVolume.ebs(30, {
            volumeType: ec2.EbsDeviceVolumeType.GP3,
            encrypted: true,
            deleteOnTermination: true,
          }),
        },
      ],
      userData,
    });

    // Elastic IP
    const elasticIp = new ec2.CfnEIP(this, 'ChimeraElasticIP', {
      domain: 'vpc',
      tags: [
        { key: 'Name', value: 'alchemists-chimera-eip' },
        { key: 'Project', value: 'Alchemist\'s Chimera' },
      ],
    });

    // Associate Elastic IP with instance
    new ec2.CfnEIPAssociation(this, 'ChimeraEIPAssociation', {
      instanceId: instance.instanceId,
      allocationId: elasticIp.attrAllocationId,
    });

    // Outputs
    new cdk.CfnOutput(this, 'StreamlitAppUrl', {
      description: 'URL to access the Streamlit chat interface',
      value: `http://${elasticIp.ref}:7860`,
    });

    new cdk.CfnOutput(this, 'FastApiDocsUrl', {
      description: 'URL to access the FastAPI Swagger documentation',
      value: `http://${elasticIp.ref}:8000/docs`,
    });

    new cdk.CfnOutput(this, 'InstanceId', {
      description: 'EC2 instance ID',
      value: instance.instanceId,
    });

    new cdk.CfnOutput(this, 'SshCommand', {
      description: 'SSH command to connect to the instance',
      value: `ssh -i ${this.node.tryGetContext('keyName') || 'YOUR_KEY.pem'} ubuntu@${elasticIp.ref}`,
    });

    // Add tags
    cdk.Tags.of(instance).add('Name', 'alchemists-chimera-kiroween');
    cdk.Tags.of(instance).add('Project', 'Alchemist\'s Chimera');
    cdk.Tags.of(instance).add('Kiroween', '2026');
  }
}
