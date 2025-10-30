#!/bin/bash
# System Hardening Script
# Optimizes system for flash storage and power-loss resilience

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Load configuration and utilities
source "${ROOT_DIR}/config.env"
source "${ROOT_DIR}/lib/utils.sh"

# ============================================================================
# LOG2RAM INSTALLATION
# ============================================================================

install_log2ram() {
    if [[ "$ENABLE_LOG2RAM" != "true" ]]; then
        log_info "log2ram installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing log2ram"
    
    log_info "log2ram moves logs to RAM to reduce writes to flash storage"
    
    # Check if log2ram is already installed
    if command_exists log2ram; then
        log_info "log2ram already installed, checking configuration..."
    else
        log_info "Downloading and installing log2ram..."
        
        cd /tmp
        wget -O log2ram.tar.gz https://github.com/azlux/log2ram/archive/master.tar.gz || \
            die "Failed to download log2ram"
        
        tar xf log2ram.tar.gz
        cd log2ram-master
        
        sudo ./install.sh || die "Failed to install log2ram"
        
        cd /tmp
        rm -rf log2ram-master log2ram.tar.gz
    fi
    
    # Configure log2ram
    log_info "Configuring log2ram..."
    
    # Backup original config
    if [[ -f /etc/log2ram.conf ]]; then
        backup_path /etc/log2ram.conf
    fi
    
    # Update configuration
    sudo bash -c "cat > /etc/log2ram.conf" <<EOF
# log2ram configuration
# Size of the tmpfs mount (RAM allocated for logs)
SIZE=${LOG2RAM_SIZE}

# Use rsync for syncing (recommended)
USE_RSYNC=true

# Path to store logs
PATH_DISK="/var/log"

# Path to RAM disk
PATH_RAM="/var/log"

# Enable journald integration
JOURNALD_AWARE=true

# Sync logs every hour
CRON_TIME="hourly"

# Mail notification (disable)
MAIL=false

# Keep /var/log on disk for system crashes
KEEP_DISK_LOG=true
EOF
    
    # Enable and start service
    sudo systemctl enable log2ram
    
    log_success "log2ram installed and configured"
    log_info "log2ram will take effect after next reboot"
    log_info "RAM allocated for logs: $LOG2RAM_SIZE"
}

# ============================================================================
# JOURNALD CONFIGURATION
# ============================================================================

configure_journald() {
    if [[ "$ENABLE_VOLATILE_JOURNAL" != "true" ]]; then
        log_info "Volatile journald configuration disabled, skipping..."
        return 0
    fi
    
    print_header "Configuring systemd-journald for Volatile Storage"
    
    log_info "This stores system logs in RAM instead of on disk"
    
    # Backup original config
    if [[ -f /etc/systemd/journald.conf ]]; then
        backup_path /etc/systemd/journald.conf
    fi
    
    # Update journald configuration
    log_info "Updating journald.conf..."
    
    sudo bash -c "cat > /etc/systemd/journald.conf" <<EOF
[Journal]
# Store logs in RAM only (volatile)
Storage=volatile

# Maximum size of volatile storage
RuntimeMaxUse=${JOURNAL_MAX_SIZE}

# Maximum size of individual journal files
RuntimeMaxFileSize=10M

# Keep logs in RAM for
RuntimeKeepFree=20M

# Maximum time to keep logs
MaxRetentionSec=1week

# Log level
MaxLevelStore=info
MaxLevelSyslog=info
MaxLevelKMsg=notice
MaxLevelConsole=notice
MaxLevelWall=emerg

# Compress logs
Compress=yes

# Forward to syslog (no, we're using volatile)
ForwardToSyslog=no
ForwardToKMsg=no
ForwardToConsole=no
ForwardToWall=no

# Rate limiting
RateLimitIntervalSec=30s
RateLimitBurst=10000
EOF
    
    # Restart journald
    log_info "Restarting systemd-journald..."
    sudo systemctl restart systemd-journald || log_warning "Failed to restart journald (will take effect on reboot)"
    
    log_success "journald configured for volatile (RAM-only) storage"
    log_info "Maximum journal size in RAM: $JOURNAL_MAX_SIZE"
}

# ============================================================================
# SWAP CONFIGURATION
# ============================================================================

disable_swap() {
    if [[ "$DISABLE_SWAP" != "true" ]]; then
        log_info "Swap disabling disabled, skipping..."
        return 0
    fi
    
    print_header "Disabling Swap"
    
    log_info "Disabling swap reduces write operations and improves power-loss resilience"
    
    # Check if swap is active
    if swapon --show | grep -q .; then
        log_info "Swap is currently active, disabling..."
        sudo swapoff -a || log_warning "Failed to disable active swap"
    else
        log_info "No active swap detected"
    fi
    
    # Disable swap in fstab
    if grep -q swap /etc/fstab; then
        log_info "Removing swap entries from /etc/fstab..."
        backup_path /etc/fstab
        sudo sed -i '/swap/d' /etc/fstab
    else
        log_info "No swap entries in /etc/fstab"
    fi
    
    # Disable dphys-swapfile if present (common on Raspberry Pi)
    if [[ -f /etc/dphys-swapfile ]]; then
        log_info "Disabling dphys-swapfile..."
        sudo dphys-swapfile swapoff 2>/dev/null || true
        sudo systemctl disable dphys-swapfile 2>/dev/null || true
    fi
    
    # Remove swap files
    if [[ -f /swapfile ]]; then
        log_info "Removing /swapfile..."
        sudo rm /swapfile
    fi
    
    if [[ -f /var/swap ]]; then
        log_info "Removing /var/swap..."
        sudo rm /var/swap
    fi
    
    log_success "Swap disabled"
}

# ============================================================================
# FILESYSTEM OPTIMIZATIONS
# ============================================================================

optimize_filesystem() {
    if [[ "$ENABLE_FS_OPTIMIZATIONS" != "true" ]]; then
        log_info "Filesystem optimizations disabled, skipping..."
        return 0
    fi
    
    print_header "Optimizing Filesystem for Flash Storage"
    
    # Detect root filesystem type
    local root_fs=$(findmnt -n -o FSTYPE /)
    log_info "Root filesystem type: $root_fs"
    
    # Optimize based on filesystem type
    case "$root_fs" in
        ext4)
            optimize_ext4
            ;;
        btrfs)
            log_info "Btrfs detected - optimizations not needed (copy-on-write)"
            ;;
        f2fs)
            log_info "F2FS detected - already optimized for flash"
            ;;
        *)
            log_warning "Unknown filesystem type: $root_fs - skipping optimizations"
            ;;
    esac
    
    # Reduce commit interval for all filesystems
    log_info "Adjusting filesystem commit interval..."
    backup_path /etc/fstab
    
    # Add noatime,nodiratime to fstab if not present
    if ! grep -q "noatime" /etc/fstab; then
        log_info "Adding noatime mount option to /etc/fstab..."
        sudo sed -i 's/defaults/defaults,noatime,nodiratime/g' /etc/fstab
    fi
    
    # Configure tmpfs for temporary files
    log_info "Configuring tmpfs for temporary files..."
    
    if ! grep -q "/tmp.*tmpfs" /etc/fstab; then
        echo "tmpfs /tmp tmpfs defaults,noatime,mode=1777 0 0" | sudo tee -a /etc/fstab
    fi
    
    if ! grep -q "/var/tmp.*tmpfs" /etc/fstab; then
        echo "tmpfs /var/tmp tmpfs defaults,noatime,mode=1777 0 0" | sudo tee -a /etc/fstab
    fi
    
    log_success "Filesystem optimizations applied"
    log_info "Note: Some optimizations require a reboot to take full effect"
}

optimize_ext4() {
    log_info "Applying ext4 optimizations..."
    
    # Get root partition
    local root_part=$(findmnt -n -o SOURCE /)
    
    # Check current mount options
    local current_opts=$(findmnt -n -o OPTIONS "$root_part")
    log_info "Current mount options: $current_opts"
    
    # Recommended ext4 options for flash storage:
    # - noatime: don't update access times
    # - nodiratime: don't update directory access times
    # - commit=60: flush data every 60 seconds instead of 5
    # - data=writeback: better performance (less safe, but we have other protections)
    
    log_info "Recommended mount options for flash: noatime,nodiratime,commit=60"
    log_warning "Note: data=writeback can be added for better performance at slight cost to data safety"
    log_warning "This script only adds noatime,nodiratime - add commit=60 manually if desired"
}

# ============================================================================
# REDUCE DISK WRITES
# ============================================================================

reduce_disk_writes() {
    print_header "Reducing Unnecessary Disk Writes"
    
    # Disable man-db updates
    if [[ -f /etc/cron.daily/man-db ]]; then
        log_info "Disabling daily man-db updates..."
        sudo chmod -x /etc/cron.daily/man-db
    fi
    
    # Disable apt daily updates (keep weekly)
    if [[ -f /etc/cron.daily/apt-compat ]]; then
        log_info "Disabling daily apt updates..."
        sudo chmod -x /etc/cron.daily/apt-compat 2>/dev/null || true
    fi
    
    # Configure systemd to reduce logging
    log_info "Configuring systemd to reduce logging..."
    
    # Disable some verbose logging services
    sudo systemctl disable systemd-timesyncd 2>/dev/null || true
    
    # Configure logrotate to be less aggressive
    if [[ -f /etc/logrotate.conf ]]; then
        backup_path /etc/logrotate.conf
        log_info "Updating logrotate configuration..."
        
        sudo sed -i 's/^daily$/weekly/' /etc/logrotate.conf 2>/dev/null || true
        sudo sed -i 's/rotate 4/rotate 2/' /etc/logrotate.conf 2>/dev/null || true
    fi
    
    log_success "Disk write reduction configured"
}

# ============================================================================
# SYSTEMD OPTIMIZATIONS
# ============================================================================

optimize_systemd_services() {
    print_header "Optimizing Systemd Services"
    
    # Disable unnecessary services
    local services_to_disable=(
        "apt-daily.timer"
        "apt-daily-upgrade.timer"
        "man-db.timer"
    )
    
    for service in "${services_to_disable[@]}"; do
        if systemctl list-unit-files | grep -q "$service"; then
            log_info "Disabling $service..."
            sudo systemctl disable "$service" 2>/dev/null || true
        fi
    done
    
    # Mask some services we definitely don't need
    local services_to_mask=(
        "systemd-rfkill.service"
        "systemd-rfkill.socket"
    )
    
    for service in "${services_to_mask[@]}"; do
        if systemctl list-unit-files | grep -q "$service"; then
            log_info "Masking $service..."
            sudo systemctl mask "$service" 2>/dev/null || true
        fi
    done
    
    log_success "Systemd services optimized"
}

# ============================================================================
# BOOT OPTIMIZATION
# ============================================================================

optimize_boot() {
    print_header "Optimizing Boot Configuration"
    
    # Check if we're on Raspberry Pi
    if [[ -f /boot/cmdline.txt ]] || [[ -f /boot/firmware/cmdline.txt ]]; then
        log_info "Raspberry Pi detected, optimizing boot parameters..."
        
        local cmdline_file="/boot/cmdline.txt"
        if [[ ! -f "$cmdline_file" ]]; then
            cmdline_file="/boot/firmware/cmdline.txt"
        fi
        
        if [[ -f "$cmdline_file" ]]; then
            backup_path "$cmdline_file"
            
            # Add fsck.mode=skip to reduce boot time
            if ! grep -q "fsck.mode=skip" "$cmdline_file"; then
                log_info "Adding fsck.mode=skip to boot parameters..."
                sudo sed -i 's/$/ fsck.mode=skip/' "$cmdline_file"
            fi
            
            log_success "Boot parameters optimized"
        fi
    else
        log_info "Not a Raspberry Pi, skipping boot optimization"
    fi
}

# ============================================================================
# POWER MANAGEMENT
# ============================================================================

configure_power_management() {
    print_header "Configuring Power Management"
    
    # Disable DPMS (Display Power Management Signaling) if on Raspberry Pi
    if [[ -f /boot/config.txt ]] || [[ -f /boot/firmware/config.txt ]]; then
        log_info "Configuring Raspberry Pi power management..."
        
        local config_file="/boot/config.txt"
        if [[ ! -f "$config_file" ]]; then
            config_file="/boot/firmware/config.txt"
        fi
        
        if [[ -f "$config_file" ]]; then
            backup_path "$config_file"
            
            # Disable HDMI (saves power)
            if ! grep -q "^hdmi_blanking=1" "$config_file"; then
                echo "hdmi_blanking=1" | sudo tee -a "$config_file"
            fi
        fi
    fi
    
    log_success "Power management configured"
}

# ============================================================================
# VERIFY HARDENING
# ============================================================================

verify_hardening() {
    print_header "Verifying System Hardening"
    
    local issues=()
    
    # Check log2ram
    if [[ "$ENABLE_LOG2RAM" == "true" ]]; then
        if command_exists log2ram; then
            echo -e "${GREEN}✓${NC} log2ram is installed"
        else
            echo -e "${RED}✗${NC} log2ram is not installed"
            issues+=("log2ram not installed")
        fi
    fi
    
    # Check journald
    if [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]]; then
        local journal_storage=$(grep "^Storage=" /etc/systemd/journald.conf 2>/dev/null | cut -d'=' -f2)
        if [[ "$journal_storage" == "volatile" ]]; then
            echo -e "${GREEN}✓${NC} journald configured for volatile storage"
        else
            echo -e "${YELLOW}⚠${NC} journald not configured for volatile storage"
            issues+=("journald not volatile")
        fi
    fi
    
    # Check swap
    if [[ "$DISABLE_SWAP" == "true" ]]; then
        if ! swapon --show | grep -q .; then
            echo -e "${GREEN}✓${NC} Swap is disabled"
        else
            echo -e "${YELLOW}⚠${NC} Swap is still active"
            issues+=("swap still active")
        fi
    fi
    
    # Check mount options
    if mount | grep "on / " | grep -q "noatime"; then
        echo -e "${GREEN}✓${NC} Root mounted with noatime"
    else
        echo -e "${YELLOW}⚠${NC} Root not mounted with noatime (will apply on reboot)"
    fi
    
    # Summary
    echo ""
    if [[ ${#issues[@]} -eq 0 ]]; then
        log_success "All hardening measures verified successfully!"
    else
        log_warning "Some hardening measures need attention:"
        for issue in "${issues[@]}"; do
            echo "  - $issue"
        done
        log_info "Many changes require a reboot to take full effect"
    fi
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    init_logging
    
    log_info "Starting system hardening..."
    
    # Confirm with user
    echo ""
    echo "This script will make the following changes:"
    echo "  - Install log2ram (move logs to RAM)"
    echo "  - Configure journald for volatile storage"
    echo "  - Disable swap"
    echo "  - Optimize filesystem mount options"
    echo "  - Reduce unnecessary disk writes"
    echo "  - Optimize boot configuration"
    echo ""
    
    if ! confirm "Do you want to proceed with system hardening?"; then
        log_info "System hardening cancelled by user"
        exit 0
    fi
    
    # Run hardening steps
    install_log2ram
    configure_journald
    disable_swap
    optimize_filesystem
    reduce_disk_writes
    optimize_systemd_services
    optimize_boot
    configure_power_management
    
    # Verify
    verify_hardening
    
    log_success "System hardening complete!"
    
    # Print recommendations
    echo ""
    print_header "Important Notes"
    echo "1. Many changes require a REBOOT to take full effect"
    echo "2. Log2ram will sync logs to disk periodically (hourly)"
    echo "3. Logs are now stored in RAM - they will be lost on power failure"
    echo "4. This is expected behavior for power-loss resilience"
    echo "5. Check /var/log after reboot to verify log2ram is working"
    echo ""
    echo "To verify after reboot:"
    echo "  - Run: df -h | grep log2ram"
    echo "  - Run: swapon --show (should be empty)"
    echo "  - Run: journalctl --verify"
    echo ""
    
    if confirm "Would you like to reboot now to apply all changes?"; then
        log_info "Rebooting system..."
        sudo reboot
    else
        log_warning "Please reboot manually when convenient to apply all changes"
    fi
}

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
