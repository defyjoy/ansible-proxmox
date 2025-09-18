# RKE2 Proxmox Deployment Makefile

.PHONY: help setup install provision deploy clean test status

# Default target
help:
	@echo "RKE2 Proxmox Deployment Commands"
	@echo "================================="
	@echo ""
	@echo "Setup Commands:"
	@echo "  setup          - Run initial setup script"
	@echo "  install        - Install Ansible dependencies"
	@echo ""
	@echo "Deployment Commands:"
	@echo "  setup-template - Setup Ubuntu Cloud-Init template"
	@echo "  provision      - Provision VMs in Proxmox"
	@echo "  deploy         - Deploy RKE2 cluster"
	@echo "  deploy-cluster - Deploy complete RKE2 cluster (template + provision + deploy)"
	@echo "  full-deploy    - Provision VMs and deploy cluster"
	@echo ""
	@echo "Management Commands:"
	@echo "  status         - Check cluster status"
	@echo "  test           - Test cluster connectivity"
	@echo "  backup         - Create etcd backup"
	@echo ""
	@echo "Cleanup Commands:"
	@echo "  clean          - Run cleanup script"
	@echo "  clean-cluster  - Clean RKE2 cluster only"
	@echo "  clean-vms      - Clean VMs only"
	@echo ""
	@echo "Utility Commands:"
	@echo "  vault-edit     - Edit Ansible vault"
	@echo "  vault-view     - View Ansible vault"
	@echo "  inventory      - Show inventory"
	@echo ""

# Setup commands
setup:
	@echo "Running setup script..."
	@./scripts/setup.sh

install:
	@echo "Installing Ansible dependencies..."
	@ansible-galaxy collection install -r requirements.yml

# Deployment commands
# Setup Cloud-Init Template
setup-template:
	@echo "Setting up Ubuntu Cloud-Init template..."
	@ansible-playbook -i inventory/hosts.yml playbooks/setup-cloud-init-template.yml --ask-vault-password

provision:
	@echo "Provisioning VMs in Proxmox..."
	@ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --ask-vault-password

# Deploy Complete RKE2 Cluster
deploy-cluster:
	@echo "Deploying complete RKE2 cluster..."
	@ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2-cluster.yml --ask-vault-password

deploy:
	@echo "Deploying RKE2 cluster..."
	@ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass

full-deploy: provision deploy
	@echo "Full deployment completed!"

# Management commands
status:
	@echo "Checking cluster status..."
	@ansible rke2_masters -i inventory/hosts.yml -m shell -a "kubectl get nodes" --ask-vault-pass

test:
	@echo "Testing cluster connectivity..."
	@ansible rke2_masters -i inventory/hosts.yml -m shell -a "kubectl get pods --all-namespaces" --ask-vault-pass

backup:
	@echo "Creating etcd backup..."
	@ansible rke2_masters -i inventory/hosts.yml -m shell -a "sudo rke2 etcd-snapshot save --name backup-$(shell date +%Y%m%d-%H%M%S)" --ask-vault-pass

# Cleanup commands
clean:
	@echo "Running cleanup script..."
	@./scripts/cleanup.sh

clean-cluster:
	@echo "Cleaning RKE2 cluster..."
	@ansible rke2_cluster -i inventory/hosts.yml -m systemd -a "name=rke2-server state=stopped enabled=no" --ask-vault-pass || true
	@ansible rke2_cluster -i inventory/hosts.yml -m systemd -a "name=rke2-agent state=stopped enabled=no" --ask-vault-pass || true
	@ansible rke2_cluster -i inventory/hosts.yml -m shell -a "rm -rf /var/lib/rancher/rke2 /etc/rancher/rke2 /usr/local/bin/rke2 /usr/local/bin/kubectl" --ask-vault-pass || true

clean-vms:
	@echo "Cleaning VMs..."
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=100 state=absent" --ask-vault-pass || true
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=101 state=absent" --ask-vault-pass || true
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=102 state=absent" --ask-vault-pass || true
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=110 state=absent" --ask-vault-pass || true
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=111 state=absent" --ask-vault-pass || true
	@ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=112 state=absent" --ask-vault-pass || true

# Utility commands
vault-edit:
	@ansible-vault edit vault.yml

vault-view:
	@ansible-vault view vault.yml

inventory:
	@ansible-inventory -i inventory/hosts.yml --list

# Development commands
lint:
	@echo "Linting Ansible playbooks..."
	@ansible-lint playbooks/

check:
	@echo "Checking Ansible syntax..."
	@ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --syntax-check
	@ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --syntax-check

# Documentation
docs:
	@echo "Generating documentation..."
	@echo "See README.md for detailed documentation"
