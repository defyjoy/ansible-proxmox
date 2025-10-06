# RKE2 Deploy Role

A custom Ansible role for deploying RKE2 (Rancher Kubernetes Engine v2) clusters.

## Features

- Deploys RKE2 server or agent nodes
- Configures CNI networking (Canal by default)
- Sets up containerd container runtime
- Configures system requirements and kernel modules
- Creates proper systemd services
- Handles both single-node and multi-node deployments

## Requirements

- Ansible 2.9+
- Ubuntu 20.04+, Debian 10+, or RHEL/CentOS 7+
- Minimum 2GB RAM, 2 CPU cores, 20GB disk space
- Root or sudo access

## Role Variables

### Required Variables

- `rke2_type`: Either "server" or "agent"
- `rke2_token`: Cluster token for joining nodes (required for both server and agent)

### Optional Variables

- `rke2_version`: RKE2 version to install (default: "v1.34.1+rke2r1")
- `rke2_cluster_cidr`: Pod network CIDR (default: "10.42.0.0/16")
- `rke2_service_cidr`: Service network CIDR (default: "10.43.0.0/16")
- `rke2_cluster_dns`: Cluster DNS IP (default: "10.43.0.10")
- `rke2_cni`: CNI plugin to use (default: "canal")
- `rke2_node_name`: Node name (default: inventory_hostname)
- `rke2_node_ip`: Node IP address (default: ansible_default_ipv4.address)

## Example Playbook

```yaml
---
- name: Deploy RKE2 Cluster
  hosts: k8s_cluster
  become: true
  vars:
    rke2_type: "server"
    rke2_token: "your-cluster-token-here"
    rke2_version: "v1.34.1+rke2r1"
    rke2_cluster_cidr: "10.42.0.0/16"
    rke2_service_cidr: "10.43.0.0/16"
    rke2_cni: "canal"
  roles:
    - rke2_deploy
```

## Server vs Agent

### Server Nodes
- Runs the Kubernetes control plane components
- Manages the cluster state
- Handles API requests
- Requires more resources

### Agent Nodes
- Runs workloads and pods
- Joins an existing cluster
- Requires `rke2_server_url` to be set

## CNI Configuration

The role supports Canal CNI by default, which provides:
- Pod networking
- Network policies
- Service mesh capabilities

## Security

The role implements several security measures:
- CIS Kubernetes Benchmark compliance
- SELinux support (configurable)
- Proper file permissions
- Secure defaults

## Troubleshooting

### Common Issues

1. **Node not ready**: Check CNI configuration and network connectivity
2. **API server not accessible**: Verify firewall rules and TLS certificates
3. **Container runtime issues**: Check containerd configuration and logs

### Logs

- RKE2 logs: `/var/log/rancher/rke2/`
- Containerd logs: `/var/lib/rancher/rke2/agent/containerd/containerd.log`
- Kubelet logs: `/var/lib/rancher/rke2/agent/logs/kubelet.log`

### Useful Commands

```bash
# Check RKE2 status
systemctl status rke2-server  # or rke2-agent

# View logs
journalctl -u rke2-server -f

# Check node status
kubectl get nodes

# Check pods
kubectl get pods -A
```

## License

MIT

