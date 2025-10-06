# Proxmox VM Provisioning with Ansible

This repository contains Ansible playbooks and configurations to provision virtual machines on Proxmox VE. It plans and creates "master" and "worker" VMs defined in `group_vars`, and prints a summary of the resulting hosts. RKE2/Kubernetes deployment has been removed from this repository to keep the scope focused on provisioning.

## Overview

What this repo does:
- Provisions VMs on Proxmox using a cloud-init template
- Creates masters and workers as defined in `group_vars/rke2_masters.yml` and `group_vars/rke2_workers.yml`
- Waits for SSH reachability and prints a cluster summary of the provisioned VMs

What this repo does NOT do anymore:
- Install or configure RKE2/Kubernetes
- Install CNI, Ingress, LoadBalancer, cert-manager, monitoring, etc.

## Prerequisites

### System Requirements
- Proxmox VE 7.0 or later
- Ansible 2.12 or later
- Python 3.8 or later
- SSH access to Proxmox host
- Ubuntu 22.04 cloud image template in Proxmox

### Network Requirements
- Proxmox host accessible at `192.168.68.65:8006` (adjust to your environment)
- VM IP range available on your LAN (see `group_vars/*`)

### SSH Keys
- Proxmox SSH key: `~/.ssh/proxmox`

## Quick Start

### 1. Clone and Setup
```bash
git clone <repository-url>
cd Ansible-Proxmox-Setup
```

### 2. Install Dependencies
```bash
# Install Ansible
pip install ansible

# Install required collections
ansible-galaxy collection install -r requirements.yml

# (Optional) Install Task runner for convenient commands
brew install go-task/tap/go-task  # macOS
```

### 3. Configure Secrets
```bash
# Edit vault file with your credentials
ansible-vault edit vault.yml
```

Required secrets:
- `vault_proxmox_password`: Your Proxmox root password
- `vault_ubuntu_password`: Password for Ubuntu VMs (default: ubuntu)

### 4. Provision the VMs
```bash
# Create the Ubuntu cloud-init template (if not present)
ansible-playbook -i inventory/hosts.yml playbooks/setup-cloud-init-template.yml --ask-vault-pass

# Provision VMs in Proxmox (masters and workers)
ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --ask-vault-pass
```

Or using Task (if installed):
```bash
task cloudinit
task provision
```

### 5. Deploy RKE2 Cluster
```bash
# Standard deployment
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass

# Clean deployment (fixes corruption issues)
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml -e "cleanup_existing=true" --ask-vault-pass
```

Or using Task:
```bash
task deploy        # Standard deployment
task deploy-clean  # Clean deployment (fixes issues)
```

### 6. Destroy the Cluster (When Needed)
```bash
# Complete destruction (VMs + RKE2)
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml --ask-vault-pass

# Destroy VMs only (keep RKE2)
ansible-playbook -i inventory/hosts.yml playbooks/destroy-vms-only.yml --ask-vault-pass

# Uninstall RKE2 only (keep VMs)
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml --ask-vault-pass
```

See [DESTROY.md](DESTROY.md) for comprehensive destruction options and safety information.

### 7. Access the Cluster
```bash
# SSH to first master node
ssh -i ~/.ssh/proxmox ubuntu@192.168.68.100

# Use kubectl directly on the master node (specify kubeconfig)
sudo KUBECONFIG=/etc/rancher/rke2/rke2.yaml /var/lib/rancher/rke2/bin/kubectl get nodes
sudo KUBECONFIG=/etc/rancher/rke2/rke2.yaml /var/lib/rancher/rke2/bin/kubectl get pods --all-namespaces

# Or copy kubeconfig to your local machine for remote access
mkdir ~/.kube
sudo cp /etc/rancher/rke2/rke2.yaml ~/.kube/config
sudo chown proxmox:proxmox ~/.kube/config

# Update server URL to use master's IP instead of localhost
sed -i 's/127.0.0.1/192.168.68.100/g' ~/.kube/config

# Set KUBECONFIG environment variable
export KUBECONFIG=~/.kube/config

# Test cluster access
kubectl get nodes
kubectl get pods --all-namespaces
```

## Configuration

### Inventory Configuration
Edit `inventory/hosts.yml` to customize:
- Proxmox host connectivity
- Group membership for `proxmox`, `rke2_masters`, and `rke2_workers`

### Group Variables
- `group_vars/all.yml`: Global settings (resources, network, etc.)
- `group_vars/rke2_masters.yml`: Master VM definitions (names, VMIDs, IPs)
- `group_vars/rke2_workers.yml`: Worker VM definitions (names, VMIDs, IPs)

### Key Configuration Options

#### VM Resources
```yaml
vm_memory: 4096      # Memory in MB
vm_cores: 2          # CPU cores
vm_disk_size: "32G"  # Disk size
```

#### Network Configuration
```yaml
proxmox_network_bridge: "vmbr0"
vm_network_gateway: "192.168.68.1"
vm_network_dns: "8.8.8.8"
```

## Available Playbooks

### Provisioning Playbooks
- **`provision-vms.yml`** - Create VMs in Proxmox
- **`setup-cloud-init-template.yml`** - Setup Ubuntu cloud-init template

### Deployment Playbooks
- **`deploy-rke2-cluster.yml`** - Complete cluster deployment (VMs + RKE2)
- **`deploy-rke2.yml`** - Deploy RKE2 on existing VMs

### Destruction Playbooks
- **`destroy-everything.yml`** - Complete cluster destruction (VMs + RKE2)
- **`destroy-vms-only.yml`** - Destroy VMs only (keep RKE2)
- **`destroy-cluster.yml`** - Legacy VM destruction
- **`uninstall-rke2.yml`** - Uninstall RKE2 only (keep VMs)

### Utility Playbooks
- **`debug-cluster.yml`** - Debug cluster issues
- **`fix-cluster-issues.yml`** - Fix common cluster problems

## Architecture

### Network Layout (example)
```
Proxmox Host (192.168.68.65)
├── Master Nodes
│   ├── rke2-master-01 (192.168.68.100)
│   ├── rke2-master-02 (192.168.68.101)
│   └── rke2-master-03 (192.168.68.102)
└── Worker Nodes
    ├── rke2-worker-01 (192.168.68.110)
    ├── rke2-worker-02 (192.168.68.111)
    └── rke2-worker-03 (192.168.68.112)
```


## Management Commands

### Destroy Provisioned VMs
```bash
# Destroys all master/worker VMs defined in group_vars
ansible-playbook -i inventory/hosts.yml playbooks/destroy-cluster.yml --ask-vault-pass
```

### Destroy Cluster
```bash
# Destroys all master/worker VMs defined in group_vars
ansible-playbook -i inventory/hosts.yml playbooks/destroy-cluster.yml --ask-vault-pass
```

## Troubleshooting

### Common Issues

#### VM Provisioning Fails
```bash
# Check Proxmox connectivity
ansible proxmox -i inventory/hosts.yml -m ping

# Verify Proxmox credentials
ansible proxmox -i inventory/hosts.yml -m uri -a "url=https://192.168.68.65:8006/api2/json/version"
```

#### Proxmox Python dependency missing
If you see `ModuleNotFoundError: No module named 'proxmoxer'`, ensure the package is installed on the Proxmox host:
```bash
ssh root@<proxmox_ip> "apt-get update && apt-get install -y python3-proxmoxer python3-requests" || \
ssh root@<proxmox_ip> "pip3 install --break-system-packages proxmoxer requests"
```

#### Dry-run / Check Mode
Proxmox KVM operations do not support `--check`. This repo’s provisioning playbook skips VM changes in check mode and prints a plan. To simulate a run:
```bash
ansible-playbook playbooks/provision-vms.yml --ask-vault-pass --check
```

## Ansible Vault Quick Reference

```bash
# Create a new vault file
ansible-vault create vault.yml

# Edit existing vault
ansible-vault edit vault.yml

# View (read-only)
ansible-vault view vault.yml

# Change vault password
ansible-vault rekey vault.yml

# Encrypt / Decrypt any file
ansible-vault encrypt path/to/file.yml
ansible-vault decrypt path/to/file.yml

# Encrypt a single variable (paste result into vars)
ansible-vault encrypt_string 'super-secret' --name 'my_secret_var'

# Use a password file (avoid interactive prompt)
echo "your-password" > .vault-pass && chmod 600 .vault-pass
ansible-vault edit vault.yml --vault-password-file .vault-pass

# Run playbooks with vault
ansible-playbook playbooks/provision-vms.yml --ask-vault-password
```


## Security Considerations

### Network Security
- Firewall rules configured via UFW
- Only necessary ports exposed
- SSH key-based authentication

### Access Control
- SSH key-based authentication
- Vault encryption for sensitive data

## Monitoring and Observability
Out of scope for this repository (provisioning only).

## Backup and Recovery

Backups of provisioned VMs and any clusters built on top of them are out of scope here.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review Ansible and Proxmox module documentation
3. Open an issue in the repository
4. Check Proxmox VE documentation for infrastructure issues
