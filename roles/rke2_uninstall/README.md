# RKE2 Uninstall Role

This Ansible role provides comprehensive uninstallation of RKE2 Kubernetes clusters, including cleanup of all associated data, configuration, and system components.

## Features

- **Complete Service Cleanup**: Stops and disables all RKE2 services
- **Data Removal**: Removes all RKE2 data directories and files
- **Container Cleanup**: Stops and removes all containers and images
- **Network Cleanup**: Removes CNI configuration and network interfaces
- **Configuration Cleanup**: Removes all configuration files
- **Log Cleanup**: Removes log files and cleans journal logs
- **System Cleanup**: Removes users, groups, and systemd services
- **Backup Support**: Optional backup before uninstall
- **Verification**: Comprehensive verification of cleanup completion

## Requirements

- Ansible 2.9 or higher
- Root or sudo access on target hosts
- Linux operating system (Ubuntu, Debian, CentOS, RHEL)

## Role Variables

### Main Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `rke2_uninstall_force` | `false` | Skip confirmation prompts |
| `rke2_uninstall_cleanup_data` | `true` | Remove RKE2 data directories |
| `rke2_uninstall_cleanup_config` | `true` | Remove configuration files |
| `rke2_uninstall_cleanup_logs` | `true` | Remove log files |
| `rke2_uninstall_cleanup_containers` | `true` | Stop and remove containers |
| `rke2_uninstall_cleanup_networking` | `true` | Clean up CNI and networking |

### Backup Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `rke2_uninstall_backup_enabled` | `false` | Enable backup before uninstall |
| `rke2_uninstall_backup_dir` | `/tmp/rke2-backup-{{ timestamp }}` | Backup directory |
| `rke2_uninstall_backup_items` | `[]` | Items to backup |

### Verification

| Variable | Default | Description |
|----------|---------|-------------|
| `rke2_uninstall_verify_cleanup` | `true` | Verify cleanup completion |
| `rke2_uninstall_verify_services` | `true` | Verify services are stopped |
| `rke2_uninstall_verify_networking` | `true` | Verify network cleanup |

## Usage

### Basic Usage

```yaml
- hosts: k8s_cluster
  become: true
  roles:
    - role: rke2_uninstall
```

### With Custom Configuration

```yaml
- hosts: k8s_cluster
  become: true
  vars:
    rke2_uninstall_force: true
    rke2_uninstall_backup_enabled: true
    rke2_uninstall_backup_items:
      - "/etc/rancher/rke2"
      - "/var/lib/rancher/rke2/server/db"
  roles:
    - role: rke2_uninstall
```

### Using the Playbook

```bash
# Run the uninstall playbook
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml

# Force uninstall without confirmation
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml -e "rke2_uninstall_force=true"

# Enable backup before uninstall
ansible-playbook -i inventory/hosts.yml playbooks/uninstall-rke2.yml -e "rke2_uninstall_backup_enabled=true"
```

## Safety Features

- **Confirmation Prompt**: By default, requires user confirmation before proceeding
- **Backup Support**: Optional backup of critical data before uninstall
- **Verification**: Comprehensive verification of cleanup completion
- **Error Handling**: Graceful handling of missing files and services
- **Dry Run Support**: Can be used with `--check` mode for testing

## What Gets Removed

### Services
- rke2-server
- rke2-agent
- containerd (optional)

### Data Directories
- `/var/lib/rancher/rke2`
- `/var/lib/rancher`
- `/etc/rancher/rke2`
- `/etc/rancher`
- `/opt/rke2`

### Configuration Files
- Systemd service files
- CNI configuration
- Containerd configuration
- Kubernetes configuration

### Network Components
- CNI interfaces (flannel.1, cni0, cali*, canal*)
- CNI configuration directories
- iptables rules
- Firewall rules

### System Components
- RKE2 users and groups
- Binary files
- Log files
- Temporary files

## Dependencies

None.

## License

MIT

## Author Information

Created for Ansible Proxmox Setup project.

