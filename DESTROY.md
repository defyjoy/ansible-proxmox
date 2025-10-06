# RKE2 Cluster Destruction Guide

This guide covers all the different ways to destroy and clean up your RKE2 cluster using the provided Ansible playbooks.

## 🚨 Important Warning

**DESTRUCTION IS PERMANENT!** All data, configurations, and resources will be permanently deleted and cannot be recovered.

## Available Destruction Playbooks

### 1. Complete Cluster Destruction (`destroy-everything.yml`)

**Most comprehensive destruction** - Removes everything including VMs and RKE2 installations.

```bash
# Interactive destruction (with confirmations)
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml

# Force destruction (skip confirmations)
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml -e "destroy_force=true"
```

**What it destroys:**
- ✅ Stops and uninstalls RKE2 from all nodes
- ✅ Removes all RKE2 data and configurations
- ✅ Destroys all VMs in Proxmox
- ✅ Cleans up networking and system components
- ✅ Removes users, groups, and services

### 2. VM-Only Destruction (`destroy-vms-only.yml`)

**Destroys only VMs** - Keeps RKE2 installations intact (useful for testing).

```bash
# Interactive VM destruction
ansible-playbook -i inventory/hosts.yml playbooks/destroy-vms-only.yml

# Force VM destruction
ansible-playbook -i inventory/hosts.yml playbooks/destroy-vms-only.yml -e "destroy_force=true"
```

**What it destroys:**
- ✅ Destroys all VMs in Proxmox
- ✅ Removes VM storage and configurations

**What it preserves:**
- ✅ RKE2 installations (if nodes still accessible)
- ✅ RKE2 configurations and data
- ✅ Network settings on Proxmox host

### 3. RKE2-Only Uninstall (`uninstall-rke2.yml`)

**Uninstalls only RKE2** - Keeps VMs running but removes RKE2 software.

```bash
# Interactive RKE2 uninstall
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml

# Force RKE2 uninstall
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml -e "rke2_uninstall_force=true"
```

**What it destroys:**
- ✅ Stops RKE2 services
- ✅ Removes RKE2 data and configurations
- ✅ Cleans up containers and networking
- ✅ Removes system users and groups

**What it preserves:**
- ✅ VMs remain running
- ✅ Base operating system
- ✅ Network configurations

### 4. Legacy VM Destruction (`destroy-cluster.yml`)

**Original VM destruction playbook** - Enhanced version of the original.

```bash
# Interactive VM destruction
ansible-playbook -i inventory/hosts.yml playbooks/destroy-cluster.yml

# Force VM destruction
ansible-playbook -i inventory/hosts.yml playbooks/destroy-cluster.yml -e "destroy_force=true"
```

## Destruction Options

### Force Mode

All playbooks support force mode to skip interactive confirmations:

```bash
# Skip all confirmations
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml -e "destroy_force=true"
```

### Backup Before Destruction

Enable backup before destruction (available in `destroy-everything.yml`):

```bash
# Create backup before destruction
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml -e "destroy_backup=true"
```

## Safety Features

### Confirmation Prompts

All destruction playbooks include multiple confirmation prompts:

1. **Initial Warning** - Displays what will be destroyed
2. **First Confirmation** - Requires typing specific text (e.g., "DESTROY")
3. **Final Confirmation** - Requires typing "YES" for final confirmation

### Verification

The playbooks verify destruction completion:

- ✅ VM deletion verification
- ✅ Service stop verification
- ✅ File removal verification
- ✅ Network cleanup verification

### Error Handling

- Graceful handling of missing files/services
- Continues execution even if some components fail
- Detailed error reporting and logging

## What Gets Destroyed

### Complete Destruction (`destroy-everything.yml`)

#### RKE2 Components
- RKE2 server and agent services
- All Kubernetes data and configurations
- Container runtime (containerd)
- CNI networking components
- All containers and pods
- RKE2 binary files and scripts

#### VM Components
- All RKE2 master VMs (rke2-master-*)
- All RKE2 worker VMs (rke2-worker-*)
- VM storage and disk images
- VM network configurations
- VM snapshots and backups

#### System Components
- RKE2 system users and groups
- Systemd service files
- Configuration directories
- Log files and temporary data
- Network interfaces and rules
- Firewall rules (reset to defaults)

### VM-Only Destruction (`destroy-vms-only.yml`)

#### VM Components
- All RKE2 VMs in Proxmox
- VM storage and configurations
- VM network settings

#### Preserved Components
- RKE2 software installations
- RKE2 data and configurations
- Network settings on Proxmox host

### RKE2-Only Uninstall (`uninstall-rke2.yml`)

#### RKE2 Components
- RKE2 services and binaries
- Kubernetes data and configurations
- Container runtime and containers
- CNI networking components
- System users and groups
- Configuration files and logs

#### Preserved Components
- VMs remain running
- Base operating system
- Network configurations on Proxmox

## Recovery After Destruction

### Complete Recreation

To recreate everything from scratch:

```bash
# Provision new VMs
ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml

# Deploy complete cluster
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2-cluster.yml
```

### Partial Recreation

To recreate only destroyed components:

```bash
# After VM-only destruction - redeploy RKE2
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml

# After RKE2-only uninstall - reinstall RKE2
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml
```

## Troubleshooting

### Common Issues

#### VMs Won't Stop
```bash
# Check VM status in Proxmox web interface
# Manually stop VMs if needed
# Re-run destruction playbook
```

#### RKE2 Services Won't Stop
```bash
# Check service status
sudo systemctl status rke2-server
sudo systemctl status rke2-agent

# Force stop services
sudo systemctl stop rke2-server
sudo systemctl stop rke2-agent

# Re-run uninstall playbook
```

#### Network Cleanup Issues
```bash
# Check network interfaces
ip link show

# Manual cleanup if needed
sudo ip link delete flannel.1
sudo ip link delete cni0

# Reset iptables
sudo iptables -F
sudo iptables -t nat -F
```

### Verification Commands

#### Check VM Status
```bash
# List VMs in Proxmox
qm list

# Check specific VM
qm status <vmid>
```

#### Check RKE2 Status
```bash
# Check services
sudo systemctl status rke2-server
sudo systemctl status rke2-agent

# Check processes
ps aux | grep rke2
ps aux | grep containerd
```

#### Check Network Status
```bash
# Check interfaces
ip link show

# Check iptables
sudo iptables -L
sudo iptables -t nat -L
```

## Best Practices

### Before Destruction

1. **Create Backups** - Enable backup mode if needed
2. **Document Configurations** - Save important configurations
3. **Check Dependencies** - Ensure no critical workloads are running
4. **Verify Inventory** - Confirm correct hosts are targeted

### During Destruction

1. **Monitor Progress** - Watch for errors and warnings
2. **Check Logs** - Review Ansible logs for issues
3. **Verify Steps** - Confirm each destruction phase completes
4. **Handle Errors** - Address any failures before proceeding

### After Destruction

1. **Verify Cleanup** - Confirm all components are removed
2. **Check Proxmox** - Verify VMs are deleted from Proxmox
3. **Clean Local Files** - Remove any local cache or temporary files
4. **Document Changes** - Record what was destroyed for future reference

## Advanced Usage

### Custom Destruction

Create custom destruction playbooks by combining components:

```yaml
---
- name: Custom Destruction
  hosts: localhost
  gather_facts: false
  tasks:
    - name: Include RKE2 uninstall
      include_tasks: uninstall-rke2.yml
      when: uninstall_rke2 | default(true)
    
    - name: Include VM destruction
      include_tasks: destroy-cluster.yml
      when: destroy_vms | default(true)
```

### Destruction with Conditions

```bash
# Destroy only if certain conditions are met
ansible-playbook -i inventory/hosts.yml playbooks/destroy-everything.yml \
  -e "destroy_vms=true" \
  -e "destroy_rke2=false" \
  -e "destroy_backup=true"
```

## Security Considerations

### Data Protection

- **Backup Important Data** before destruction
- **Verify Backup Integrity** before proceeding
- **Use Secure Connections** for all operations
- **Protect Vault Files** containing sensitive information

### Access Control

- **Limit Destruction Access** to authorized personnel only
- **Use Role-Based Access** for different destruction levels
- **Audit Destruction Actions** for compliance
- **Secure Credentials** in vault files

### Network Security

- **Verify Network Isolation** before destruction
- **Check Firewall Rules** after destruction
- **Validate Network Cleanup** completion
- **Monitor Network Changes** during destruction

---

## Summary

The destruction playbooks provide comprehensive cleanup capabilities for RKE2 clusters:

- **`destroy-everything.yml`** - Complete cluster destruction
- **`destroy-vms-only.yml`** - VM-only destruction
- **`uninstall-rke2.yml`** - RKE2-only uninstall
- **`destroy-cluster.yml`** - Legacy VM destruction

Choose the appropriate playbook based on your needs, and always use caution when destroying production resources.
