#!/bin/bash
# Main Klipper Setup Script
# Orchestrates complete installation and configuration

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load configuration and utilities
source "${SCRIPT_DIR}/config.env"
source "${SCRIPT_DIR}/lib/utils.sh"

# ============================================================================
# WELCOME AND INTRODUCTION
# ============================================================================

show_welcome() {
    clear
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                                                                ║"
    echo "║        Klipper/Kalico Complete Setup Script                   ║"
    echo "║                                                                ║"
    echo "║     Automated installation and configuration for:              ║"
    echo "║     • Kalico (Klipper fork)                                    ║"
    echo "║     • Moonraker                                                ║"
    echo "║     • Mainsail                                                 ║"
    echo "║     • Happy Hare MMU                                           ║"
    echo "║     • Cartographer Probe                                       ║"
    echo "║     • Crowsnest Camera                                         ║"
    echo "║     • System Hardening                                         ║"
    echo "║     • Automatic Git Backups                                    ║"
    echo "║                                                                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
}

show_installation_plan() {
    print_header "Installation Plan"
    
    echo "This script will perform the following steps:"
    echo ""
    
    echo "1. Pre-flight Checks"
    echo "   - Verify system requirements"
    echo "   - Check disk space and RAM"
    echo "   - Validate configuration"
    echo ""
    
    if [[ "$INSTALL_DEPENDENCIES" == "true" ]]; then
        echo "2. Install System Dependencies"
        echo "   - Update package lists"
        echo "   - Install required packages"
        echo ""
    fi
    
    if [[ "$INSTALL_KALICO" == "true" ]] || \
       [[ "$INSTALL_MOONRAKER" == "true" ]] || \
       [[ "$INSTALL_MAINSAIL" == "true" ]]; then
        echo "3. Install Software Components"
        if [[ "$INSTALL_KALICO" == "true" ]]; then
            echo "   - Kalico (Klipper fork)"
        fi
        if [[ "$INSTALL_MOONRAKER" == "true" ]]; then
            echo "   - Moonraker API server"
        fi
        if [[ "$INSTALL_MAINSAIL" == "true" ]]; then
            echo "   - Mainsail web interface"
        fi
        if [[ "$INSTALL_HAPPY_HARE" == "true" ]]; then
            echo "   - Happy Hare MMU software"
        fi
        if [[ "$INSTALL_CARTOGRAPHER" == "true" ]]; then
            echo "   - Cartographer probe support"
        fi
        if [[ "$INSTALL_CROWSNEST" == "true" ]]; then
            echo "   - Crowsnest camera streaming"
        fi
        echo ""
    fi
    
    if [[ "$ENABLE_LOG2RAM" == "true" ]] || \
       [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]] || \
       [[ "$DISABLE_SWAP" == "true" ]]; then
        echo "4. System Hardening"
        if [[ "$ENABLE_LOG2RAM" == "true" ]]; then
            echo "   - Install and configure log2ram"
        fi
        if [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]]; then
            echo "   - Configure volatile journald"
        fi
        if [[ "$DISABLE_SWAP" == "true" ]]; then
            echo "   - Disable swap"
        fi
        if [[ "$ENABLE_FS_OPTIMIZATIONS" == "true" ]]; then
            echo "   - Optimize filesystem"
        fi
        echo ""
    fi
    
    if [[ "$ENABLE_GIT_BACKUP" == "true" ]]; then
        echo "5. Setup Git Backup System"
        echo "   - Initialize git repository"
        echo "   - Configure automatic backups"
        if [[ -n "$GITHUB_BACKUP_REPO" ]]; then
            echo "   - Setup GitHub remote: $GITHUB_BACKUP_REPO"
        fi
        echo ""
    fi
    
    echo "6. Final Configuration"
    echo "   - Set permissions"
    echo "   - Configure services"
    echo "   - Verify installation"
    echo ""
    
    echo "Estimated time: 15-30 minutes"
    echo "Internet connection required"
    echo ""
}

# ============================================================================
# BACKUP EXISTING INSTALLATION
# ============================================================================

backup_existing_installation() {
    if [[ "$BACKUP_EXISTING" != "true" ]]; then
        return 0
    fi
    
    print_header "Backing Up Existing Installation"
    
    local backup_needed=false
    
    # Check what needs backing up
    if [[ -d "$KALICO_DIR" ]] || \
       [[ -d "$MOONRAKER_DIR" ]] || \
       [[ -d "$MAINSAIL_DIR" ]] || \
       [[ -d "$CONFIG_DIR" ]]; then
        backup_needed=true
    fi
    
    if [[ "$backup_needed" == "false" ]]; then
        log_info "No existing installation found, skipping backup"
        return 0
    fi
    
    log_info "Creating backup of existing installation..."
    log_info "Backup location: $BACKUP_DIR"
    
    mkdir -p "$BACKUP_DIR"
    
    # Backup directories
    for dir in "$KALICO_DIR" "$MOONRAKER_DIR" "$MAINSAIL_DIR" "$CONFIG_DIR"; do
        if [[ -d "$dir" ]]; then
            local dirname=$(basename "$dir")
            log_info "Backing up: $dirname"
            cp -a "$dir" "$BACKUP_DIR/" || log_warning "Failed to backup $dirname"
        fi
    done
    
    # Backup service files
    log_info "Backing up service files..."
    sudo cp /etc/systemd/system/klipper.service "$BACKUP_DIR/" 2>/dev/null || true
    sudo cp /etc/systemd/system/moonraker.service "$BACKUP_DIR/" 2>/dev/null || true
    sudo cp /etc/nginx/sites-available/mainsail "$BACKUP_DIR/" 2>/dev/null || true
    
    log_success "Backup created: $BACKUP_DIR"
}

# ============================================================================
# INSTALLATION STEPS
# ============================================================================

run_preflight_checks() {
    print_header "Step 1: Pre-flight Checks"
    
    bash "${SCRIPT_DIR}/scripts/preflight.sh" || die "Pre-flight checks failed"
    
    log_success "Pre-flight checks passed"
}

run_software_installation() {
    print_header "Step 2: Software Installation"
    
    bash "${SCRIPT_DIR}/scripts/install_software.sh" || die "Software installation failed"
    
    log_success "Software installation complete"
}

run_system_hardening() {
    if [[ "$ENABLE_LOG2RAM" != "true" ]] && \
       [[ "$ENABLE_VOLATILE_JOURNAL" != "true" ]] && \
       [[ "$DISABLE_SWAP" != "true" ]]; then
        log_info "System hardening disabled, skipping..."
        return 0
    fi
    
    print_header "Step 3: System Hardening"
    
    bash "${SCRIPT_DIR}/scripts/harden_system.sh" || die "System hardening failed"
    
    log_success "System hardening complete"
}

run_git_backup_setup() {
    if [[ "$ENABLE_GIT_BACKUP" != "true" ]]; then
        log_info "Git backup disabled, skipping..."
        return 0
    fi
    
    print_header "Step 4: Git Backup Setup"
    
    bash "${SCRIPT_DIR}/scripts/git_backup.sh" setup || die "Git backup setup failed"
    
    log_success "Git backup setup complete"
}

# ============================================================================
# POST-INSTALLATION
# ============================================================================

configure_services() {
    print_header "Configuring Services"
    
    # Enable services
    if service_exists "klipper"; then
        enable_service "klipper"
    fi
    
    if service_exists "moonraker"; then
        enable_service "moonraker"
    fi
    
    if service_exists "nginx"; then
        enable_service "nginx"
    fi
    
    if service_exists "crowsnest"; then
        enable_service "crowsnest"
    fi
    
    log_success "Services configured"
}

start_services() {
    print_header "Starting Services"
    
    if [[ "$AUTO_RESTART_SERVICES" == "true" ]]; then
        log_info "Starting Klipper services..."
        
        # Start services in order
        if service_exists "klipper"; then
            start_service "klipper" || log_warning "Klipper failed to start (may need printer.cfg configuration)"
        fi
        
        sleep 2
        
        if service_exists "moonraker"; then
            start_service "moonraker" || log_warning "Moonraker failed to start"
        fi
        
        if service_exists "nginx"; then
            restart_service "nginx"
        fi
        
        if service_exists "crowsnest"; then
            start_service "crowsnest" || log_warning "Crowsnest failed to start"
        fi
        
        log_success "Services started"
    else
        log_info "Automatic service start disabled"
        log_info "Start services manually when ready"
    fi
}

verify_installation() {
    print_header "Verifying Installation"
    
    local issues=()
    
    # Check if directories exist
    echo "Checking directories..."
    for dir in "$KALICO_DIR" "$MOONRAKER_DIR" "$CONFIG_DIR" "$LOGS_DIR"; do
        if [[ -d "$dir" ]]; then
            echo -e "  ${GREEN}✓${NC} $(basename $dir)"
        else
            echo -e "  ${RED}✗${NC} $(basename $dir) - missing"
            issues+=("Missing directory: $dir")
        fi
    done
    
    # Check services
    echo ""
    echo "Checking services..."
    for service in klipper moonraker nginx; do
        if service_exists "$service"; then
            if service_is_running "$service"; then
                echo -e "  ${GREEN}✓${NC} $service - running"
            else
                echo -e "  ${YELLOW}⚠${NC} $service - not running"
            fi
        else
            echo -e "  ${RED}✗${NC} $service - not installed"
            issues+=("Service not found: $service")
        fi
    done
    
    # Check important files
    echo ""
    echo "Checking configuration files..."
    if [[ -f "${CONFIG_DIR}/moonraker.conf" ]]; then
        echo -e "  ${GREEN}✓${NC} moonraker.conf"
    else
        echo -e "  ${YELLOW}⚠${NC} moonraker.conf - missing (created default)"
    fi
    
    if [[ -f "${CONFIG_DIR}/printer.cfg" ]]; then
        echo -e "  ${GREEN}✓${NC} printer.cfg"
    else
        echo -e "  ${YELLOW}⚠${NC} printer.cfg - needs to be created"
        issues+=("printer.cfg needs to be configured")
    fi
    
    # Check git backup
    if [[ "$ENABLE_GIT_BACKUP" == "true" ]]; then
        echo ""
        echo "Checking git backup..."
        if [[ -d "${CONFIG_DIR}/.git" ]]; then
            echo -e "  ${GREEN}✓${NC} Git repository initialized"
            
            if crontab -l 2>/dev/null | grep -q "klipper-config-backup"; then
                echo -e "  ${GREEN}✓${NC} Automatic backups configured"
            else
                echo -e "  ${YELLOW}⚠${NC} Automatic backups not configured"
            fi
        else
            echo -e "  ${RED}✗${NC} Git repository not initialized"
            issues+=("Git backup not configured")
        fi
    fi
    
    # Summary
    echo ""
    echo "=========================================="
    if [[ ${#issues[@]} -eq 0 ]]; then
        echo -e "${GREEN}${BOLD}✓ Installation verified successfully!${NC}"
    else
        echo -e "${YELLOW}${BOLD}⚠ Installation complete with warnings:${NC}"
        for issue in "${issues[@]}"; do
            echo "  - $issue"
        done
    fi
    echo "=========================================="
}

# ============================================================================
# COMPLETION SUMMARY
# ============================================================================

show_completion_summary() {
    clear
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                                                                ║"
    echo "║        🎉 Installation Complete! 🎉                            ║"
    echo "║                                                                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    
    print_header "Access Your Printer"
    
    # Get IP addresses
    local ip_address=$(hostname -I | awk '{print $1}')
    local hostname=$(hostname)
    
    echo "Mainsail Web Interface:"
    echo "  • http://${hostname}.local"
    echo "  • http://${ip_address}"
    echo ""
    
    print_header "Important Next Steps"
    
    echo "1. Configure printer.cfg:"
    echo "   • Location: ${CONFIG_DIR}/printer.cfg"
    echo "   • Add your printer configuration"
    echo "   • Configure MCU serial connections"
    echo ""
    
    echo "2. Verify Services:"
    echo "   sudo systemctl status klipper"
    echo "   sudo systemctl status moonraker"
    echo ""
    
    if [[ "$ENABLE_LOG2RAM" == "true" ]] || \
       [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]] || \
       [[ "$DISABLE_SWAP" == "true" ]]; then
        echo "3. Reboot for System Hardening:"
        echo "   System hardening changes require a reboot"
        echo "   sudo reboot"
        echo ""
    fi
    
    print_header "Useful Commands"
    
    echo "View Klipper logs:"
    echo "  tail -f ${LOGS_DIR}/klippy.log"
    echo ""
    
    echo "Restart services:"
    echo "  sudo systemctl restart klipper moonraker"
    echo ""
    
    if [[ "$ENABLE_GIT_BACKUP" == "true" ]]; then
        echo "Manual backup:"
        echo "  ${SCRIPT_DIR}/scripts/git_backup.sh backup"
        echo ""
        
        echo "Backup status:"
        echo "  ${SCRIPT_DIR}/scripts/git_backup.sh status"
        echo ""
    fi
    
    print_header "Documentation"
    
    echo "Klipper Documentation:"
    echo "  • https://www.klipper3d.org/Overview.html"
    echo ""
    
    echo "Mainsail Documentation:"
    echo "  • https://docs.mainsail.xyz/"
    echo ""
    
    echo "Happy Hare Documentation:"
    echo "  • https://github.com/moggieuk/Happy-Hare"
    echo ""
    
    echo "Setup logs saved to: ${SETUP_LOG_FILE}"
    echo ""
}

# ============================================================================
# MAIN INSTALLATION FLOW
# ============================================================================

main() {
    # Initialize logging
    init_logging
    
    # Show welcome
    show_welcome
    
    # Show installation plan
    show_installation_plan
    
    # Confirm before proceeding
    if ! confirm "Do you want to proceed with installation?"; then
        log_info "Installation cancelled by user"
        exit 0
    fi
    
    echo ""
    log_info "Starting installation..."
    log_info "This may take 15-30 minutes depending on your system"
    echo ""
    
    # Backup existing installation
    backup_existing_installation
    
    # Run installation steps
    run_preflight_checks
    echo ""
    
    run_software_installation
    echo ""
    
    run_system_hardening
    echo ""
    
    run_git_backup_setup
    echo ""
    
    # Post-installation
    configure_services
    echo ""
    
    start_services
    echo ""
    
    verify_installation
    echo ""
    
    # Show completion summary
    show_completion_summary
    
    # Ask about reboot if hardening was enabled
    if [[ "$ENABLE_LOG2RAM" == "true" ]] || \
       [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]] || \
       [[ "$DISABLE_SWAP" == "true" ]]; then
        echo ""
        if confirm "System hardening requires a reboot. Reboot now?"; then
            log_info "Rebooting system..."
            sudo reboot
        else
            log_warning "Please reboot manually when convenient"
        fi
    fi
}

# ============================================================================
# COMMAND LINE OPTIONS
# ============================================================================

show_help() {
    echo "Klipper Setup Script"
    echo ""
    echo "Usage: $0 [OPTION]"
    echo ""
    echo "Options:"
    echo "  (no option)  Run complete installation"
    echo "  --help       Show this help message"
    echo "  --preflight  Run pre-flight checks only"
    echo "  --software   Install software only"
    echo "  --harden     Run system hardening only"
    echo "  --backup     Setup git backup only"
    echo "  --verify     Verify installation only"
    echo ""
    echo "Configuration:"
    echo "  Edit config.env to customize installation"
    echo ""
}

# Parse command line arguments
case "${1:-}" in
    --help|-h)
        show_help
        exit 0
        ;;
    --preflight)
        init_logging
        run_preflight_checks
        exit 0
        ;;
    --software)
        init_logging
        run_software_installation
        exit 0
        ;;
    --harden)
        init_logging
        run_system_hardening
        exit 0
        ;;
    --backup)
        init_logging
        run_git_backup_setup
        exit 0
        ;;
    --verify)
        init_logging
        verify_installation
        exit 0
        ;;
    "")
        main
        ;;
    *)
        echo "Unknown option: $1"
        echo "Use --help for usage information"
        exit 1
        ;;
esac
