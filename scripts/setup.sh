#!/bin/bash

# RKE2 Proxmox Setup Script
# This script helps set up the environment for RKE2 cluster deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if running on macOS or Linux
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macOS"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="Linux"
    else
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
    
    print_success "Operating system: $OS"
    
    # Check Python
    if command_exists python3; then
        PYTHON_VERSION=$(python3 --version | cut -d' ' -f2)
        print_success "Python version: $PYTHON_VERSION"
    else
        print_error "Python 3 is required but not installed"
        exit 1
    fi
    
    # Check pip
    if command_exists pip3; then
        print_success "pip3 is available"
    else
        print_error "pip3 is required but not installed"
        exit 1
    fi
    
    # Check if we can connect to Proxmox
    print_status "Testing Proxmox connectivity..."
    if curl -k -s --connect-timeout 5 https://192.168.68.65:8006/api2/json/version >/dev/null; then
        print_success "Proxmox host is reachable"
    else
        print_warning "Cannot reach Proxmox host at 192.168.68.65:8006"
        print_warning "Please ensure Proxmox is running and accessible"
    fi
}

# Function to install Ansible
install_ansible() {
    print_status "Installing Ansible..."
    
    if command_exists ansible; then
        ANSIBLE_VERSION=$(ansible --version | head -n1 | cut -d' ' -f2)
        print_success "Ansible is already installed: $ANSIBLE_VERSION"
    else
        print_status "Installing Ansible via pip..."
        pip3 install ansible
        print_success "Ansible installed successfully"
    fi
}

# Function to install Ansible collections
install_collections() {
    print_status "Installing Ansible collections..."
    
    if [ -f "requirements.yml" ]; then
        ansible-galaxy collection install -r requirements.yml
        print_success "Ansible collections installed"
    else
        print_warning "requirements.yml not found, skipping collection installation"
    fi
}

# Function to setup SSH keys
setup_ssh_keys() {
    print_status "Setting up SSH keys..."
    
    # Check if Proxmox SSH key exists
    if [ -f "$HOME/.ssh/proxmox" ]; then
        print_success "Proxmox SSH key found"
    else
        print_warning "Proxmox SSH key not found at ~/.ssh/proxmox"
        print_warning "Please ensure you have the correct SSH key for Proxmox access"
    fi
    
    # Generate RKE2 SSH key if it doesn't exist
    if [ ! -f "$HOME/.ssh/rke2_key" ]; then
        print_status "Generating RKE2 SSH key..."
        ssh-keygen -t rsa -b 4096 -f "$HOME/.ssh/rke2_key" -N "" -C "RKE2 Cluster Key"
        print_success "RKE2 SSH key generated"
    else
        print_success "RKE2 SSH key already exists"
    fi
    
    # Set proper permissions
    chmod 600 "$HOME/.ssh/proxmox" 2>/dev/null || true
    chmod 600 "$HOME/.ssh/rke2_key" 2>/dev/null || true
    chmod 644 "$HOME/.ssh/rke2_key.pub" 2>/dev/null || true
}

# Function to setup vault
setup_vault() {
    print_status "Setting up Ansible vault..."
    
    if [ -f "vault.yml" ]; then
        if grep -q "your_proxmox_password_here" vault.yml; then
            print_warning "Please edit vault.yml with your actual credentials:"
            print_warning "  - vault_proxmox_password: Your Proxmox root password"
            print_warning "  - vault_ubuntu_password: Password for Ubuntu VMs"
            print_warning ""
            print_warning "To edit: ansible-vault edit vault.yml"
        else
            print_success "Vault file appears to be configured"
        fi
    else
        print_error "vault.yml not found"
        exit 1
    fi
}

# Function to validate inventory
validate_inventory() {
    print_status "Validating inventory..."
    
    if [ -f "inventory/hosts.yml" ]; then
        print_success "Inventory file found"
        
        # Test inventory syntax
        if ansible-inventory -i inventory/hosts.yml --list >/dev/null 2>&1; then
            print_success "Inventory syntax is valid"
        else
            print_error "Inventory syntax is invalid"
            exit 1
        fi
    else
        print_error "inventory/hosts.yml not found"
        exit 1
    fi
}

# Function to run connectivity tests
test_connectivity() {
    print_status "Testing connectivity..."
    
    # Test Proxmox connectivity
    print_status "Testing Proxmox connectivity..."
    if ansible proxmox -i inventory/hosts.yml -m ping --ask-vault-pass >/dev/null 2>&1; then
        print_success "Proxmox connectivity test passed"
    else
        print_warning "Proxmox connectivity test failed"
        print_warning "Please check your Proxmox credentials and network connectivity"
    fi
}

# Function to display next steps
display_next_steps() {
    print_success "Setup completed successfully!"
    echo ""
    print_status "Next steps:"
    echo "1. Edit vault.yml with your credentials:"
    echo "   ansible-vault edit vault.yml"
    echo ""
    echo "2. Provision VMs in Proxmox:"
    echo "   ansible-playbook -i inventory/hosts.yml playbooks/provision-vms.yml --ask-vault-pass"
    echo ""
    echo "3. Deploy RKE2 cluster:"
    echo "   ansible-playbook -i inventory/hosts.yml playbooks/deploy-rke2.yml --ask-vault-pass"
    echo ""
    echo "4. Access the cluster:"
    echo "   ssh -i ~/.ssh/rke2_key ubuntu@192.168.68.100"
    echo ""
    print_status "For more information, see README.md"
}

# Main execution
main() {
    echo "=========================================="
    echo "RKE2 Proxmox Setup Script"
    echo "=========================================="
    echo ""
    
    check_prerequisites
    install_ansible
    install_collections
    setup_ssh_keys
    setup_vault
    validate_inventory
    test_connectivity
    display_next_steps
}

# Run main function
main "$@"
