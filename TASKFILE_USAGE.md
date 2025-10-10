# Taskfile Usage Guide

This project uses [Task](https://taskfile.dev/) for managing common operations. All playbooks now use `--ask-vault-pass` for secure credential management.

## Prerequisites

1. **Install Task**: https://taskfile.dev/installation/
2. **Install Ansible**: `pip install ansible`
3. **Install Ansible Collections**: `task install-deps`
4. **Set Proxmox Password**: Edit `group_vars/all.yml` and set `proxmox_password`

## Quick Start

```bash
# Show all available tasks
task list

# Show help
task help

# Full deployment (provision VMs + deploy RKE2)
task deploy-full

# Check cluster status
task get-nodes
task get-pods
```

## Common Workflows

### Initial Setup

```bash
# Install dependencies
task install-deps

# Setup cloud-init template (one-time)
task setup-template

# Provision VMs
task provision

# Deploy RKE2
task deploy
```

### Full Deployment

```bash
# Provision VMs and deploy RKE2 in one command
task deploy-full
```

### Redeploy Everything

```bash
# Destroy cluster, provision VMs, and deploy RKE2
task redeploy
```

### Destroy Operations

```bash
# Destroy cluster VMs (interactive confirmation)
task destroy-cluster

# Destroy everything (interactive confirmation)
task destroy-all

# Uninstall RKE2 only (keep VMs)
task destroy-rke2
```

## Available Tasks

### VM Management

- `task provision` - Provision all RKE2 VMs on Proxmox
- `task destroy-cluster` - Destroy all RKE2 cluster VMs
- `task destroy-everything` - Destroy everything (VMs and all data)

### RKE2 Deployment

- `task deploy-rke2` - Deploy RKE2 cluster using lablabs.rke2 role
- `task deploy-rke2-cluster` - Deploy complete RKE2 cluster (alternative playbook)
- `task uninstall-rke2` - Uninstall RKE2 from all nodes

### Full Workflows

- `task deploy-full` - Provision VMs and deploy RKE2
- `task redeploy` - Destroy and redeploy everything

### Debugging

- `task debug-cluster` - Debug RKE2 cluster status
- `task check-nodes` - Check if all nodes are reachable
- `task check-rke2-status` - Check RKE2 service status on all nodes

### Cluster Status

- `task get-nodes` - Get Kubernetes nodes status
- `task get-pods` - Get all pods status

### Utilities

- `task install-roles` - Install required Ansible roles from Galaxy
- `task install-collections` - Install required Ansible collections
- `task install-deps` - Install all Ansible dependencies
- `task clean-kubeconfig` - Remove downloaded kubeconfig files
- `task clean-logs` - Remove log files
- `task clean-all` - Clean all generated files

## Vault Password

All playbooks now use `--ask-vault-pass` to prompt for the vault password when needed. This is more secure than storing the password in a file.

When running tasks, you'll be prompted for the vault password if the playbook requires encrypted variables.

### Setting Up Vault

If you need to encrypt sensitive data:

```bash
# Create/edit vault file
ansible-vault create vault.yml

# Edit existing vault
ansible-vault edit vault.yml

# View vault contents
ansible-vault view vault.yml
```

## Configuration Files

### Required Configuration

1. **`group_vars/all.yml`** - Global variables including:
   - Proxmox API settings
   - RKE2 version and configuration
   - Network settings
   - **proxmox_password** (set this!)

2. **`inventory/hosts.yml`** - Inventory file with all hosts

3. **`vault.yml`** (optional) - Encrypted sensitive data

### Important Variables

Edit `group_vars/all.yml` and set:

```yaml
# Proxmox Configuration
proxmox_password: "YOUR_PROXMOX_PASSWORD"  # CHANGE THIS!

# RKE2 Configuration
rke2_version: v1.34.1+rke2r1
rke2_token: "YOUR_CLUSTER_TOKEN"  # CHANGE THIS!
```

## Examples

### Example 1: Fresh Deployment

```bash
# 1. Install dependencies
task install-deps

# 2. Setup template (one-time)
task setup-template

# 3. Deploy everything
task deploy-full

# 4. Check status
task get-nodes
task get-pods
```

### Example 2: Redeploy After Changes

```bash
# Destroy and redeploy
task redeploy

# Or manually:
task destroy-cluster
task provision
task deploy
```

### Example 3: Debug Issues

```bash
# Check if nodes are reachable
task check-nodes

# Check RKE2 status
task check-rke2-status

# Run debug playbook
task debug-cluster

# Check cluster status
task get-nodes
task get-pods
```

### Example 4: Clean Slate

```bash
# Destroy everything
task destroy-everything

# Clean generated files
task clean-all

# Start fresh
task deploy-full
```

## Troubleshooting

### Vault Password Errors

If you get vault password errors:

1. Make sure you have a `vault.yml` file or remove vault references
2. Use `--ask-vault-pass` when running playbooks manually
3. All tasks in the Taskfile already include `--ask-vault-pass`

### Connection Errors

If you can't connect to VMs:

```bash
# Check if nodes are reachable
task check-nodes

# Check SSH key permissions
ls -la ~/.ssh/proxmox*
chmod 600 ~/.ssh/proxmox
```

### RKE2 Not Starting

```bash
# Check RKE2 status
task check-rke2-status

# Debug cluster
task debug-cluster

# Check logs on a specific node
ansible 'rke2-master-01' -i inventory/hosts.yml -m shell -a "sudo journalctl -xeu rke2-server.service --no-pager | tail -100" -b
```

## Manual Playbook Execution

If you need to run playbooks manually:

```bash
# With vault password prompt
ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --ask-vault-pass

# With extra variables
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass -e "rke2_version=v1.34.1+rke2r1"

# Syntax check
ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --syntax-check
```

## Tips

1. **Always use Task commands** instead of running playbooks directly - they include proper flags
2. **Set proxmox_password** in `group_vars/all.yml` before running any tasks
3. **Use `task list`** to see all available tasks
4. **Use `task help`** for quick reference
5. **Check logs** in `/tmp/` for detailed output from deployments

## Support

For issues or questions:
1. Check the logs in `/tmp/`
2. Run `task debug-cluster`
3. Check the playbook documentation in `playbooks/`
4. Review the README.md

