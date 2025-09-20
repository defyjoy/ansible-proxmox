# RKE2 Token Management Guide

This document explains how RKE2 tokens are managed in this Ansible project and provides troubleshooting guidance.

## Overview

RKE2 requires a shared token for all nodes (masters and workers) to join the cluster. This token must be:
- **Secure**: Long, random string
- **Shared**: Same token across all nodes
- **Available**: Accessible to all deployment tasks

## Token Flow Architecture

```
vault.yml (vault_rke2_token)
    ↓
deploy-rke2.yml (pre_tasks: set_fact rke2_token)
    ↓
install-rke2-master.yml / install-rke2-worker.yml (uses rke2_token)
    ↓
rke2-server-config.yaml.j2 / rke2-agent-config.yaml.j2 ({{ rke2_token }})
    ↓
/etc/rancher/rke2/config.yaml (final config with token)
```

## Token Configuration

### 1. Vault File Setup

The RKE2 token is stored in the encrypted `vault.yml` file:

```yaml
---
vault_rke2_token: "your-secure-64-character-token-here"
```

### 2. Token Generation

Generate a secure token using one of these methods:

**Method 1: Using OpenSSL**
```bash
openssl rand -hex 32
```

**Method 2: Using Python**
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

**Method 3: Using Ansible**
```bash
ansible localhost -m password -a "length=64 chars=ascii_letters,digits"
```

### 3. Adding Token to Vault

```bash
# Edit the vault file
ansible-vault edit vault.yml

# Add the token:
vault_rke2_token: "your-generated-token-here"
```

## Deployment Process

### 1. Token Loading in deploy-rke2.yml

The main deployment playbook handles token loading in pre_tasks:

```yaml
pre_tasks:
  - name: Debug vault token availability
    debug:
      msg: "vault_rke2_token is {{ 'AVAILABLE' if vault_rke2_token is defined else 'MISSING' }}: {{ vault_rke2_token[:10] if vault_rke2_token is defined else 'N/A' }}..."
    run_once: true

  - name: Set RKE2 token from vault
    set_fact:
      rke2_token: "{{ vault_rke2_token }}"
    when: vault_rke2_token is defined

  - name: Verify RKE2 token is available
    fail:
      msg: "RKE2 token is missing! Please ensure vault_rke2_token is defined in vault.yml"
    when: rke2_token is not defined or rke2_token == ""
    run_once: true
```

### 2. Token Usage in Configuration Templates

**Master Configuration** (`templates/rke2-server-config.yaml.j2`):
```yaml
# RKE2 Server Configuration
token: {{ rke2_token }}
cluster-cidr: {{ rke2_cluster_cidr }}
service-cidr: {{ rke2_service_cidr }}
# ... rest of config
```

**Worker Configuration** (`templates/rke2-agent-config.yaml.j2`):
```yaml
# RKE2 Agent Configuration
token: {{ rke2_token }}
server: https://{{ hostvars[groups['rke2_masters'][0]]['ansible_default_ipv4']['address'] }}:6443
# ... rest of config
```

## Troubleshooting

### Common Issues and Solutions

#### 1. "Token is missing in the config.yaml"

**Symptoms:**
- RKE2 services fail to start
- Nodes cannot join the cluster
- Error: "token is missing"

**Diagnosis:**
```bash
# Check if vault token is available
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass --check

# Look for debug output:
# "vault_rke2_token is AVAILABLE: abc1234567..." ✅
# "vault_rke2_token is MISSING: N/A..." ❌
```

**Solutions:**
1. **Verify vault file contains the token:**
   ```bash
   ansible-vault view vault.yml
   ```

2. **Regenerate and add token:**
   ```bash
   # Generate new token
   NEW_TOKEN=$(openssl rand -hex 32)
   echo "New token: $NEW_TOKEN"
   
   # Add to vault
   ansible-vault edit vault.yml
   ```

3. **Check vault file syntax:**
   ```yaml
   # Correct format:
   vault_rke2_token: "abc123..."
   
   # Incorrect formats:
   vault_rke2_token: abc123...  # Missing quotes
   vault_rke2_token: ""         # Empty string
   ```

#### 2. "RKE2 token is missing! Please ensure vault_rke2_token is defined"

**Symptoms:**
- Playbook fails early with token validation error

**Solutions:**
1. **Check vault file is included:**
   ```yaml
   # In deploy-rke2.yml
   vars_files:
     - ../vault.yml  # Must be present
   ```

2. **Verify vault password:**
   ```bash
   # Test vault access
   ansible-vault view vault.yml --ask-vault-pass
   ```

3. **Check variable name:**
   ```yaml
   # Must be exactly:
   vault_rke2_token: "your-token"
   
   # Not:
   rke2_token: "your-token"
   vault_token: "your-token"
   ```

#### 3. Token Available but Not in Config Files

**Symptoms:**
- Debug shows token is available
- But `/etc/rancher/rke2/config.yaml` is missing token

**Diagnosis:**
```bash
# Check config file on VM
sudo cat /etc/rancher/rke2/config.yaml | grep token
```

**Solutions:**
1. **Verify template rendering:**
   ```bash
   # Check if template is being used
   ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass --check --diff
   ```

2. **Check variable scope:**
   - Ensure `rke2_token` is set in `deploy-rke2.yml` pre_tasks
   - Verify it's available in installation tasks

3. **Manual token verification:**
   ```bash
   # On the VM, check if token is in config
   sudo grep "token:" /etc/rancher/rke2/config.yaml
   ```

### Debug Commands

#### 1. Test Token Availability
```bash
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass --check --verbose
```

#### 2. Verify Vault Content
```bash
ansible-vault view vault.yml --ask-vault-pass
```

#### 3. Test Token on Specific Host
```bash
ansible rke2_cluster -i inventory/hosts.yml -m debug -a "var=vault_rke2_token" --ask-vault-pass
```

#### 4. Check Generated Config
```bash
# On master node
sudo cat /etc/rancher/rke2/config.yaml

# On worker node
sudo cat /etc/rancher/rke2/config.yaml
```

## Best Practices

### 1. Token Security
- Use long, random tokens (64+ characters)
- Store only in encrypted vault files
- Rotate tokens periodically
- Never commit tokens to version control

### 2. Token Management
- Use consistent variable names (`vault_rke2_token`)
- Validate tokens early in deployment
- Provide clear error messages for missing tokens
- Test token availability before deployment

### 3. Deployment Process
- Always use `--ask-vault-pass` when running playbooks
- Verify token in debug output before proceeding
- Check generated config files after deployment
- Validate cluster connectivity after deployment

## Quick Reference

### Generate Token
```bash
openssl rand -hex 32
```

### Add to Vault
```bash
ansible-vault edit vault.yml
```

### Deploy with Token
```bash
ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass
```

### Verify Token in Config
```bash
sudo grep "token:" /etc/rancher/rke2/config.yaml
```

### Check Cluster Status
```bash
kubectl get nodes
```

## Support

If you continue to experience token-related issues:

1. Check the debug output for token availability
2. Verify vault file content and syntax
3. Ensure all hosts can access the vault file
4. Validate the token format and length
5. Check RKE2 service logs for specific errors

For additional help, refer to the main [README.md](README.md) or check the RKE2 documentation.
