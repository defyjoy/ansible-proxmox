#!/bin/bash

# RKE2 Proxmox Cleanup Script
# This script helps clean up the RKE2 cluster and VMs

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

# Function to confirm action
confirm() {
    read -p "$(echo -e ${YELLOW}$1${NC}) [y/N]: " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
    else
        return 1
    fi
}

# Function to cleanup RKE2 cluster
cleanup_rke2_cluster() {
    print_status "Cleaning up RKE2 cluster..."
    
    if [ -f "inventory/hosts.yml" ]; then
        print_warning "This will destroy the RKE2 cluster and all data!"
        if confirm "Are you sure you want to proceed?"; then
            print_status "Stopping RKE2 services on all nodes..."
            
            # Stop RKE2 services
            ansible rke2_cluster -i inventory/hosts.yml -m systemd -a "name=rke2-server state=stopped enabled=no" --ask-vault-pass || true
            ansible rke2_cluster -i inventory/hosts.yml -m systemd -a "name=rke2-agent state=stopped enabled=no" --ask-vault-pass || true
            
            # Remove RKE2 files
            ansible rke2_cluster -i inventory/hosts.yml -m shell -a "rm -rf /var/lib/rancher/rke2 /etc/rancher/rke2 /usr/local/bin/rke2 /usr/local/bin/kubectl" --ask-vault-pass || true
            
            print_success "RKE2 cluster cleanup completed"
        else
            print_status "RKE2 cluster cleanup cancelled"
        fi
    else
        print_error "inventory/hosts.yml not found"
    fi
}

# Function to cleanup VMs
cleanup_vms() {
    print_status "Cleaning up VMs..."
    
    if [ -f "inventory/hosts.yml" ]; then
        print_warning "This will destroy all RKE2 VMs in Proxmox!"
        if confirm "Are you sure you want to proceed?"; then
            print_status "Destroying VMs..."
            
            # VM IDs to destroy
            VM_IDS=(100 101 102 110 111 112)
            
            for vmid in "${VM_IDS[@]}"; do
                print_status "Destroying VM ID: $vmid"
                ansible proxmox -i inventory/hosts.yml -m proxmox_kvm -a "vmid=$vmid state=absent" --ask-vault-pass || true
            done
            
            print_success "VMs cleanup completed"
        else
            print_status "VMs cleanup cancelled"
        fi
    else
        print_error "inventory/hosts.yml not found"
    fi
}

# Function to cleanup SSH keys
cleanup_ssh_keys() {
    print_status "Cleaning up SSH keys..."
    
    if confirm "Remove RKE2 SSH key (~/.ssh/rke2_key)?"; then
        rm -f ~/.ssh/rke2_key ~/.ssh/rke2_key.pub
        print_success "RKE2 SSH key removed"
    else
        print_status "SSH key cleanup skipped"
    fi
}

# Function to cleanup local files
cleanup_local_files() {
    print_status "Cleaning up local files..."
    
    if confirm "Remove generated files and logs?"; then
        rm -f /tmp/metallb-ippool.yaml
        rm -f /tmp/cluster-summary.md
        rm -f /tmp/install.sh
        print_success "Local files cleaned up"
    else
        print_status "Local files cleanup skipped"
    fi
}

# Function to show cleanup options
show_menu() {
    echo "=========================================="
    echo "RKE2 Proxmox Cleanup Script"
    echo "=========================================="
    echo ""
    echo "Select cleanup option:"
    echo "1. Cleanup RKE2 cluster only"
    echo "2. Cleanup VMs only"
    echo "3. Full cleanup (cluster + VMs)"
    echo "4. Cleanup SSH keys"
    echo "5. Cleanup local files"
    echo "6. Exit"
    echo ""
}

# Main execution
main() {
    while true; do
        show_menu
        read -p "Enter your choice [1-6]: " choice
        
        case $choice in
            1)
                cleanup_rke2_cluster
                ;;
            2)
                cleanup_vms
                ;;
            3)
                cleanup_rke2_cluster
                cleanup_vms
                ;;
            4)
                cleanup_ssh_keys
                ;;
            5)
                cleanup_local_files
                ;;
            6)
                print_status "Exiting..."
                exit 0
                ;;
            *)
                print_error "Invalid option. Please try again."
                ;;
        esac
        
        echo ""
        read -p "Press Enter to continue..."
        clear
    done
}

# Run main function
main "$@"





