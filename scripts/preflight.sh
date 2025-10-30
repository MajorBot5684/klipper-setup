#!/bin/bash
# Pre-flight Checks Script
# Validates system requirements before installation

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Load configuration
source "${ROOT_DIR}/config.env"
source "${ROOT_DIR}/lib/utils.sh"

# ============================================================================
# PREFLIGHT CHECKS
# ============================================================================

preflight_checks() {
    print_header "Pre-flight Checks"
    
    local all_passed=true
    
    # Check 1: User verification
    echo -n "Checking user... "
    if [[ "$USER" == "$KLIPPER_USER" ]]; then
        echo -e "${GREEN}✓${NC} Running as correct user ($USER)"
    else
        echo -e "${RED}✗${NC} Must run as user: $KLIPPER_USER (current: $USER)"
        all_passed=false
    fi
    
    # Check 2: Not running as root
    echo -n "Checking privileges... "
    if [[ $EUID -ne 0 ]]; then
        echo -e "${GREEN}✓${NC} Not running as root"
    else
        echo -e "${RED}✗${NC} Should not run as root"
        all_passed=false
    fi
    
    # Check 3: Sudo access
    echo -n "Checking sudo access... "
    if sudo -n true 2>/dev/null; then
        echo -e "${GREEN}✓${NC} Sudo access available"
    else
        # Try to get sudo access
        if sudo -v 2>/dev/null; then
            echo -e "${GREEN}✓${NC} Sudo access granted"
        else
            echo -e "${RED}✗${NC} Cannot obtain sudo access"
            all_passed=false
        fi
    fi
    
    # Check 4: Internet connectivity
    echo -n "Checking internet connection... "
    if ping -c 1 -W 5 8.8.8.8 &> /dev/null || ping -c 1 -W 5 1.1.1.1 &> /dev/null; then
        echo -e "${GREEN}✓${NC} Internet available"
    else
        echo -e "${RED}✗${NC} No internet connection"
        all_passed=false
    fi
    
    # Check 5: Disk space
    local available_mb=$(df -m / | awk 'NR==2 {print $4}')
    echo -n "Checking disk space... "
    if [[ $available_mb -ge $MIN_FREE_DISK_SPACE ]]; then
        echo -e "${GREEN}✓${NC} ${available_mb}MB available (required: ${MIN_FREE_DISK_SPACE}MB)"
    else
        echo -e "${RED}✗${NC} Only ${available_mb}MB available (required: ${MIN_FREE_DISK_SPACE}MB)"
        all_passed=false
    fi
    
    # Check 6: RAM
    local available_ram_mb=$(free -m | awk 'NR==2 {print $2}')
    echo -n "Checking RAM... "
    if [[ $available_ram_mb -ge $MIN_RAM ]]; then
        echo -e "${GREEN}✓${NC} ${available_ram_mb}MB available (required: ${MIN_RAM}MB)"
    else
        echo -e "${YELLOW}⚠${NC} Only ${available_ram_mb}MB available (recommended: ${MIN_RAM}MB)"
        # This is a warning, not a failure
    fi
    
    # Check 7: Required commands
    echo -n "Checking required commands... "
    local missing_commands=()
    for cmd in git python3 pip3 wget curl systemctl; do
        if ! command_exists "$cmd"; then
            missing_commands+=("$cmd")
        fi
    done
    
    if [[ ${#missing_commands[@]} -eq 0 ]]; then
        echo -e "${GREEN}✓${NC} All required commands available"
    else
        echo -e "${RED}✗${NC} Missing commands: ${missing_commands[*]}"
        all_passed=false
    fi
    
    # Check 8: Python version
    echo -n "Checking Python version... "
    if command_exists python3; then
        local python_version=$(python3 --version 2>&1 | awk '{print $2}')
        if version_gte "$python_version" "3.7"; then
            echo -e "${GREEN}✓${NC} Python $python_version"
        else
            echo -e "${RED}✗${NC} Python $python_version (required: 3.7+)"
            all_passed=false
        fi
    else
        echo -e "${RED}✗${NC} Python3 not found"
        all_passed=false
    fi
    
    # Check 9: Git configuration
    echo -n "Checking Git configuration... "
    if command_exists git; then
        local git_version=$(git --version 2>&1 | awk '{print $3}')
        echo -e "${GREEN}✓${NC} Git $git_version"
    else
        echo -e "${RED}✗${NC} Git not found"
        all_passed=false
    fi
    
    # Check 10: Home directory
    echo -n "Checking home directory... "
    if [[ -d "$KLIPPER_HOME" ]] && [[ -w "$KLIPPER_HOME" ]]; then
        echo -e "${GREEN}✓${NC} $KLIPPER_HOME exists and is writable"
    else
        echo -e "${RED}✗${NC} $KLIPPER_HOME not accessible"
        all_passed=false
    fi
    
    # Check 11: Systemd
    echo -n "Checking systemd... "
    if command_exists systemctl && systemctl is-system-running &>/dev/null || [[ $? -le 1 ]]; then
        echo -e "${GREEN}✓${NC} Systemd is running"
    else
        echo -e "${RED}✗${NC} Systemd not available"
        all_passed=false
    fi
    
    # Check 12: Network manager (for hostname setting)
    echo -n "Checking network configuration... "
    if command_exists hostnamectl; then
        echo -e "${GREEN}✓${NC} hostnamectl available"
    else
        echo -e "${YELLOW}⚠${NC} hostnamectl not available (hostname setting may fail)"
    fi
    
    # Check 13: Existing installation detection
    echo ""
    echo "Checking for existing installations:"
    
    local existing_installs=()
    
    if [[ -d "$KALICO_DIR" ]]; then
        echo -e "  ${YELLOW}⚠${NC} Kalico directory exists: $KALICO_DIR"
        existing_installs+=("Kalico")
    fi
    
    if [[ -d "$MOONRAKER_DIR" ]]; then
        echo -e "  ${YELLOW}⚠${NC} Moonraker directory exists: $MOONRAKER_DIR"
        existing_installs+=("Moonraker")
    fi
    
    if [[ -d "$MAINSAIL_DIR" ]]; then
        echo -e "  ${YELLOW}⚠${NC} Mainsail directory exists: $MAINSAIL_DIR"
        existing_installs+=("Mainsail")
    fi
    
    if [[ -d "$HAPPY_HARE_DIR" ]]; then
        echo -e "  ${YELLOW}⚠${NC} Happy Hare directory exists: $HAPPY_HARE_DIR"
        existing_installs+=("Happy Hare")
    fi
    
    if service_exists "klipper" || service_exists "kalico"; then
        echo -e "  ${YELLOW}⚠${NC} Klipper/Kalico service exists"
        existing_installs+=("Klipper service")
    fi
    
    if service_exists "moonraker"; then
        echo -e "  ${YELLOW}⚠${NC} Moonraker service exists"
        existing_installs+=("Moonraker service")
    fi
    
    if [[ ${#existing_installs[@]} -gt 0 ]]; then
        echo ""
        echo -e "${YELLOW}Warning:${NC} Existing installations detected: ${existing_installs[*]}"
        echo "The setup script can work with existing installations, but you may want to"
        echo "back them up first. Set BACKUP_EXISTING=true in config.env for automatic backup."
    else
        echo -e "  ${GREEN}✓${NC} No existing installations detected (clean system)"
    fi
    
    # Check 14: Config directory
    echo ""
    echo -n "Checking printer data directory... "
    if [[ -d "$PRINTER_DATA_DIR" ]]; then
        echo -e "${GREEN}✓${NC} $PRINTER_DATA_DIR exists"
        
        # Check for config files
        if [[ -f "$CONFIG_DIR/printer.cfg" ]]; then
            echo -e "  ${GREEN}✓${NC} printer.cfg found"
        else
            echo -e "  ${YELLOW}⚠${NC} printer.cfg not found (will need to be created)"
        fi
    else
        echo -e "${YELLOW}⚠${NC} $PRINTER_DATA_DIR doesn't exist (will be created)"
    fi
    
    # Summary
    echo ""
    echo "=========================================="
    if [[ "$all_passed" == "true" ]]; then
        echo -e "${GREEN}${BOLD}✓ All critical checks passed!${NC}"
        echo "System is ready for installation."
        return 0
    else
        echo -e "${RED}${BOLD}✗ Some checks failed!${NC}"
        echo "Please resolve the issues above before proceeding."
        return 1
    fi
}

# ============================================================================
# DEPENDENCY CHECK
# ============================================================================

check_system_dependencies() {
    print_header "Checking System Dependencies"
    
    local missing_packages=()
    
    # Essential packages for Klipper ecosystem
    local required_packages=(
        "git"
        "python3"
        "python3-pip"
        "python3-dev"
        "python3-venv"
        "python3-virtualenv"
        "build-essential"
        "libncurses-dev"
        "libffi-dev"
        "libssl-dev"
        "libusb-1.0-0-dev"
        "libnewt-dev"
        "pkg-config"
        "avrdude"
        "gcc-avr"
        "binutils-avr"
        "avr-libc"
        "stm32flash"
        "dfu-util"
        "liblmdb-dev"
        "libopenjp2-7"
        "python3-libgpiod"
        "curl"
        "wget"
        "gzip"
        "tar"
        "systemd"
    )
    
    echo "Checking for required packages..."
    
    for package in "${required_packages[@]}"; do
        if ! dpkg -l | grep -qw "^ii  $package"; then
            missing_packages+=("$package")
            echo -e "  ${RED}✗${NC} $package - not installed"
        else
            echo -e "  ${GREEN}✓${NC} $package"
        fi
    done
    
    if [[ ${#missing_packages[@]} -gt 0 ]]; then
        echo ""
        echo -e "${YELLOW}Missing packages:${NC} ${missing_packages[*]}"
        echo ""
        
        if [[ "$INSTALL_DEPENDENCIES" == "true" ]]; then
            log_info "Will install missing dependencies during setup"
            return 0
        else
            log_error "INSTALL_DEPENDENCIES is disabled. Please install manually:"
            echo "sudo apt-get update && sudo apt-get install -y ${missing_packages[*]}"
            return 1
        fi
    else
        echo ""
        log_success "All system dependencies are installed"
        return 0
    fi
}

# ============================================================================
# CONFIGURATION VALIDATION
# ============================================================================

validate_configuration() {
    print_header "Validating Configuration"
    
    local config_issues=()
    
    # Check GitHub repo format if backup is enabled
    if [[ "$ENABLE_GIT_BACKUP" == "true" ]] && [[ -n "$GITHUB_BACKUP_REPO" ]]; then
        if [[ ! "$GITHUB_BACKUP_REPO" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+$ ]] && \
           [[ ! "$GITHUB_BACKUP_REPO" =~ ^https://github.com/ ]]; then
            config_issues+=("GITHUB_BACKUP_REPO format invalid (should be 'user/repo' or full URL)")
        else
            echo -e "${GREEN}✓${NC} GitHub backup repo format valid"
        fi
    fi
    
    # Check cron schedule format
    if [[ "$ENABLE_GIT_BACKUP" == "true" ]]; then
        # Basic cron format validation (5 fields)
        if [[ $(echo "$BACKUP_CRON_SCHEDULE" | awk '{print NF}') -eq 5 ]]; then
            echo -e "${GREEN}✓${NC} Backup cron schedule format valid"
        else
            config_issues+=("BACKUP_CRON_SCHEDULE format invalid (should be 5 cron fields)")
        fi
    fi
    
    # Check log2ram size format
    if [[ "$ENABLE_LOG2RAM" == "true" ]]; then
        if [[ "$LOG2RAM_SIZE" =~ ^[0-9]+[MG]$ ]]; then
            echo -e "${GREEN}✓${NC} Log2RAM size format valid"
        else
            config_issues+=("LOG2RAM_SIZE format invalid (should be like '128M' or '1G')")
        fi
    fi
    
    # Check journal size format
    if [[ "$ENABLE_VOLATILE_JOURNAL" == "true" ]]; then
        if [[ "$JOURNAL_MAX_SIZE" =~ ^[0-9]+[MG]$ ]]; then
            echo -e "${GREEN}✓${NC} Journal max size format valid"
        else
            config_issues+=("JOURNAL_MAX_SIZE format invalid (should be like '100M' or '1G')")
        fi
    fi
    
    # Validate at least one component is selected for installation
    if [[ "$INSTALL_KALICO" != "true" ]] && \
       [[ "$INSTALL_MOONRAKER" != "true" ]] && \
       [[ "$INSTALL_MAINSAIL" != "true" ]]; then
        config_issues+=("At least one component (Kalico, Moonraker, or Mainsail) must be enabled")
    fi
    
    # Report results
    if [[ ${#config_issues[@]} -gt 0 ]]; then
        echo ""
        log_error "Configuration validation failed:"
        for issue in "${config_issues[@]}"; do
            echo -e "  ${RED}✗${NC} $issue"
        done
        return 1
    else
        echo ""
        log_success "Configuration validation passed"
        return 0
    fi
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    # Initialize logging
    init_logging
    
    # Print system info
    print_system_info
    
    # Run all checks
    local exit_code=0
    
    if ! preflight_checks; then
        exit_code=1
    fi
    
    echo ""
    
    if ! check_system_dependencies; then
        if [[ "$INSTALL_DEPENDENCIES" != "true" ]]; then
            exit_code=1
        fi
    fi
    
    echo ""
    
    if ! validate_configuration; then
        exit_code=1
    fi
    
    # Final summary
    echo ""
    echo "=========================================="
    if [[ $exit_code -eq 0 ]]; then
        echo -e "${GREEN}${BOLD}Pre-flight checks complete!${NC}"
        echo "Ready to proceed with installation."
        echo ""
        echo "Next steps:"
        echo "  1. Review configuration in config.env"
        echo "  2. Run: ./install.sh"
    else
        echo -e "${RED}${BOLD}Pre-flight checks failed!${NC}"
        echo "Please resolve the issues above before proceeding."
    fi
    echo "=========================================="
    
    exit $exit_code
}

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
