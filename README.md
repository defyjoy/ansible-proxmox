# RKE2 Cluster Deployment on Proxmox with Ansible

This repository contains Ansible playbooks and configurations to deploy a complete RKE2 Kubernetes cluster on Proxmox VE infrastructure.

## Overview

The deployment creates:
- **3 Master nodes** (High Availability control plane)
- **3 Worker nodes** (Application workloads)
- **Complete RKE2 cluster** with all necessary components
- **CNI**: Calico for networking
- **Load Balancer**: MetalLB
- **Ingress**: NGINX Ingress Controller
- **Certificate Management**: cert-manager
- **Monitoring**: Prometheus + Grafana (optional)

## Prerequisites

### System Requirements
- Proxmox VE 7.0 or later
- Ansible 2.12 or later
- Python 3.8 or later
- SSH access to Proxmox host
- Ubuntu 22.04 cloud image template in Proxmox

### Network Requirements
- Proxmox host accessible at `192.168.68.65:8006`
- Available IP range: `192.168.68.100-112`
- Load balancer IP: `192.168.68.99`

### SSH Keys
- Proxmox SSH key: `~/.ssh/proxmox`
- RKE2 cluster SSH key: `~/.ssh/rke2_key` (auto-generated)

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

### 4. Deploy the Cluster
```bash
# Provision VMs in Proxmox
ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --ask-vault-pass

# Deploy RKE2 cluster
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass
```

Or using Task (if installed):
```bash
task provision
task deploy
```

### 5. Access the Cluster
```bash
# SSH to first master node
ssh -i ~/.ssh/rke2_key ubuntu@192.168.68.100

# Copy kubeconfig
sudo cp /etc/rancher/rke2/rke2.yaml ~/.kube/config
sudo chown ubuntu:ubuntu ~/.kube/config

# Update server URL
sed -i 's/127.0.0.1/192.168.68.100/g' ~/.kube/config

# Test cluster
kubectl get nodes
kubectl get pods --all-namespaces
```

## Configuration

### Inventory Configuration
Edit `inventory/hosts.yml` to customize:
- VM IP addresses
- Resource allocation (CPU, memory, disk)
- Network settings
- RKE2 configuration

### Group Variables
- `group_vars/all.yml`: Global settings
- `group_vars/rke2_masters.yml`: Master node specific settings
- `group_vars/rke2_workers.yml`: Worker node specific settings

### Key Configuration Options

#### VM Resources
```yaml
vm_memory: 4096      # Memory in MB
vm_cores: 2          # CPU cores
vm_disk_size: "32G"  # Disk size
```

#### RKE2 Settings
```yaml
rke2_version: "v1.34.1+rke2r1"
rke2_cluster_cidr: "10.42.0.0/16"
rke2_service_cidr: "10.43.0.0/16"
rke2_cluster_dns: "10.43.0.10"
```

#### Network Configuration
```yaml
proxmox_network_bridge: "vmbr0"
vm_network_gateway: "192.168.68.1"
vm_network_dns: "8.8.8.8"
```

## Architecture

### Network Layout
```
Proxmox Host (192.168.68.65)
├── Load Balancer (192.168.68.99)
├── Master Nodes
│   ├── rke2-master-01 (192.168.68.100)
│   ├── rke2-master-02 (192.168.68.101)
│   └── rke2-master-03 (192.168.68.102)
└── Worker Nodes
    ├── rke2-worker-01 (192.168.68.110)
    ├── rke2-worker-02 (192.168.68.111)
    └── rke2-worker-03 (192.168.68.112)
```

### Component Stack
```
┌─────────────────────────────────────┐
│           Applications              │
├─────────────────────────────────────┤
│         NGINX Ingress              │
├─────────────────────────────────────┤
│         cert-manager                │
├─────────────────────────────────────┤
│         Prometheus/Grafana          │
├─────────────────────────────────────┤
│         MetalLB LoadBalancer        │
├─────────────────────────────────────┤
│         Calico CNI                  │
├─────────────────────────────────────┤
│         RKE2 Kubernetes             │
├─────────────────────────────────────┤
│         Ubuntu 22.04 VMs            │
└─────────────────────────────────────┘
```

## Management Commands

### Cluster Operations
```bash
# Check cluster status
kubectl get nodes
kubectl get pods --all-namespaces

# Scale deployments
kubectl scale deployment <deployment> --replicas=3

# View logs
kubectl logs -f deployment/<deployment>
```

### Backup Operations
```bash
# Backup etcd (on master nodes)
sudo rke2 etcd-snapshot save --name backup-$(date +%Y%m%d-%H%M%S)

# List snapshots
sudo rke2 etcd-snapshot list
```

### Maintenance
```bash
# Update RKE2 version
# Edit group_vars/all.yml: rke2_version
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass

# Add new worker node
# Add to inventory/hosts.yml
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --limit rke2_workers --ask-vault-pass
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

#### RKE2 Installation Fails
```bash
# Check system requirements
ansible rke2_cluster -i inventory/hosts.yml -m shell -a "cat /proc/sys/net/bridge/bridge-nf-call-iptables"

# Verify network connectivity
ansible rke2_cluster -i inventory/hosts.yml -m shell -a "ping -c 3 8.8.8.8"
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
ansible-playbook playbooks/deploy-rke2.yml --vault-password-file .vault-pass
```

#### Cluster Not Ready
```bash
# Check RKE2 service status
ansible rke2_masters -i inventory/hosts.yml -m systemd -a "name=rke2-server state=started"

# View RKE2 logs
ansible rke2_masters -i inventory/hosts.yml -m shell -a "journalctl -u rke2-server -f"
```

### Log Locations
- RKE2 Server: `/var/log/rke2-server.log`
- RKE2 Agent: `/var/log/rke2-agent.log`
- System logs: `journalctl -u rke2-server` or `journalctl -u rke2-agent`

## Security Considerations

### Network Security
- Firewall rules configured via UFW
- Only necessary ports exposed
- SSH key-based authentication

### Cluster Security
- RBAC enabled by default
- Pod Security Standards enforced
- Network policies with Calico
- TLS encryption for all communications

### Access Control
- Separate SSH keys for cluster access
- Kubeconfig with proper permissions
- Vault encryption for sensitive data

## Monitoring and Observability

### Built-in Monitoring
- Prometheus for metrics collection
- Grafana for visualization
- Node Exporter for system metrics
- kube-state-metrics for cluster state

### Access Monitoring
```bash
# Grafana UI
http://192.168.68.99:3000
# Default credentials: admin/admin

# Prometheus UI
http://192.168.68.99:9090
```

## Backup and Recovery

### Automated Backups
- etcd snapshots every 6 hours
- 10 snapshots retained
- Stored in `/var/lib/rancher/rke2/server/db/snapshots`

### Manual Backup
```bash
# Create snapshot
sudo rke2 etcd-snapshot save --name manual-backup-$(date +%Y%m%d)

# Restore from snapshot
sudo rke2 etcd-snapshot restore /var/lib/rancher/rke2/server/db/snapshots/snapshot-<name>
```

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
2. Review Ansible and RKE2 documentation
3. Open an issue in the repository
4. Check Proxmox VE documentation for infrastructure issues
