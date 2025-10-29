#!/bin/bash
# Utility Functions Library
# Common functions used across all setup scripts

# ============================================================================
# COLOR CODES FOR OUTPUT
# ============================================================================

# Check if terminal supports colors
if [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    MAGENTA='\033[0;35m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    NC='\033[0m' # No Color
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    MAGENTA=''
    CYAN=''
    BOLD=''
    NC=''
fi

# ============================================================================
# LOGGING FUNCTIONS
# ============================================================================

# Initialize logging
init_logging() {
    # Create log directory if it doesn't exist
    if [[ ! -d "$SETUP_LOG_DIR" ]]; then
        sudo mkdir -p "$SETUP_LOG_DIR"
        sudo chown "$KLIPPER_USER:$KLIPPER_USER" "$SETUP_LOG_DIR"
    fi
    
    # Create log file
    touch "$SETUP_LOG_FILE" 2>/dev/null || sudo touch "$SETUP_LOG_FILE"
    
    # Set permissions
    sudo chown "$KLIPPER_USER:$KLIPPER_USER" "$SETUP_LOG_FILE" 2>/dev/null || true
    
    # Log session start
    log_info "========== Setup Session Started: $(date) =========="
}

# Log with timestamp
log_message() {
    local level=$1
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[${timestamp}] [${level}] ${message}" | tee -a "$SETUP_LOG_FILE"
}

# Log info message
log_info() {
    echo -e "${BLUE}[INFO]${NC} $*" | tee -a "$SETUP_LOG_FILE"
}

# Log success message
log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $*" | tee -a "$SETUP_LOG_FILE"
}

# Log warning message
log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $*" | tee -a "$SETUP_LOG_FILE"
}

# Log error message
log_error() {
    echo -e "${RED}[ERROR]${NC} $*" | tee -a "$SETUP_LOG_FILE"
}

# Log debug message (only if DEBUG=true)
log_debug() {
    if [[ "$DEBUG" == "true" ]]; then
        echo -e "${MAGENTA}[DEBUG]${NC} $*" | tee -a "$SETUP_LOG_FILE"
    fi
}

# Print section header
print_header() {
    local title="$1"
    local width=70
    local padding=$(( (width - ${#title} - 2) / 2 ))
    
    echo ""
    echo -e "${CYAN}$(printf '=%.0s' {1..70})${NC}"
    printf "${CYAN}%*s${BOLD}%s${NC}${CYAN}%*s${NC}\n" $padding "" "$title" $padding ""
    echo -e "${CYAN}$(printf '=%.0s' {1..70})${NC}"
    echo ""
}

# ============================================================================
# ERROR HANDLING
# ============================================================================

# Exit with error message
die() {
    log_error "$*"
    exit 1
}

# Check if last command succeeded
check_success() {
    local exit_code=$?
    local error_msg="${1:-Command failed}"
    
    if [[ $exit_code -ne 0 ]]; then
        log_error "$error_msg (exit code: $exit_code)"
        return 1
    fi
    return 0
}

# Trap errors and exit gracefully
set_error_trap() {
    set -e
    trap 'handle_error $? $LINENO' ERR
}

# Handle trapped errors
handle_error() {
    local exit_code=$1
    local line_number=$2
    log_error "Script failed at line $line_number with exit code $exit_code"
    log_error "Check $SETUP_LOG_FILE for details"
    exit $exit_code
}

# ============================================================================
# USER INTERACTION
# ============================================================================

# Ask for user confirmation
confirm() {
    local prompt="${1:-Are you sure?}"
    
    # Skip confirmation if auto-confirm is enabled
    if [[ "$AUTO_CONFIRM" == "true" ]]; then
        log_debug "Auto-confirm enabled, skipping prompt: $prompt"
        return 0
    fi
    
    while true; do
        read -p "$(echo -e ${YELLOW}${prompt}${NC} [y/N]: )" -r response
        case "$response" in
            [yY][eE][sS]|[yY]) 
                return 0
                ;;
            [nN][oO]|[nN]|"")
                return 1
                ;;
            *)
                echo "Please answer yes or no."
                ;;
        esac
    done
}

# Prompt for input with default value
prompt_input() {
    local prompt="$1"
    local default="$2"
    local varname="$3"
    
    if [[ -n "$default" ]]; then
        read -p "$(echo -e ${CYAN}${prompt}${NC} [${default}]: )" -r input
        eval "$varname=\"${input:-$default}\""
    else
        read -p "$(echo -e ${CYAN}${prompt}${NC}: )" -r input
        eval "$varname=\"$input\""
    fi
}

# ============================================================================
# SYSTEM CHECKS
# ============================================================================

# Check if running as root
check_not_root() {
    if [[ $EUID -eq 0 ]]; then
        die "This script should not be run as root. Please run as user: $KLIPPER_USER"
    fi
}

# Check if running as correct user
check_correct_user() {
    if [[ "$USER" != "$KLIPPER_USER" ]]; then
        die "This script must be run as user: $KLIPPER_USER (current user: $USER)"
    fi
}

# Check if sudo is available
check_sudo() {
    if ! sudo -n true 2>/dev/null; then
        log_warning "This script requires sudo access. You may be prompted for your password."
        sudo -v || die "Failed to obtain sudo access"
    fi
}

# Check internet connectivity
check_internet() {
    log_info "Checking internet connectivity..."
    
    if ping -c 1 -W 5 8.8.8.8 &> /dev/null; then
        log_success "Internet connection available"
        return 0
    elif ping -c 1 -W 5 1.1.1.1 &> /dev/null; then
        log_success "Internet connection available"
        return 0
    else
        log_error "No internet connection detected"
        return 1
    fi
}

# Check free disk space
check_disk_space() {
    local required_mb=${1:-$MIN_FREE_DISK_SPACE}
    local available_mb=$(df -m / | awk 'NR==2 {print $4}')
    
    log_info "Checking disk space (required: ${required_mb}MB, available: ${available_mb}MB)..."
    
    if [[ $available_mb -lt $required_mb ]]; then
        log_error "Insufficient disk space. Required: ${required_mb}MB, Available: ${available_mb}MB"
        return 1
    fi
    
    log_success "Sufficient disk space available"
    return 0
}

# Check RAM
check_ram() {
    local required_mb=${1:-$MIN_RAM}
    local available_mb=$(free -m | awk 'NR==2 {print $2}')
    
    log_info "Checking RAM (required: ${required_mb}MB, available: ${available_mb}MB)..."
    
    if [[ $available_mb -lt $required_mb ]]; then
        log_warning "Low RAM detected. Required: ${required_mb}MB, Available: ${available_mb}MB"
        return 1
    fi
    
    log_success "Sufficient RAM available"
    return 0
}

# Check if directory exists
check_dir_exists() {
    local dir="$1"
    local create_if_missing="${2:-false}"
    
    if [[ ! -d "$dir" ]]; then
        if [[ "$create_if_missing" == "true" ]]; then
            log_info "Creating directory: $dir"
            mkdir -p "$dir" || die "Failed to create directory: $dir"
        else
            log_error "Directory does not exist: $dir"
            return 1
        fi
    fi
    return 0
}

# Check if command exists
command_exists() {
    command -v "$1" &> /dev/null
}

# ============================================================================
# SERVICE MANAGEMENT
# ============================================================================

# Check if systemd service exists
service_exists() {
    local service_name="$1"
    systemctl list-unit-files | grep -q "^${service_name}.service"
}

# Check if service is running
service_is_running() {
    local service_name="$1"
    systemctl is-active --quiet "$service_name"
}

# Stop service safely
stop_service() {
    local service_name="$1"
    
    if service_exists "$service_name"; then
        if service_is_running "$service_name"; then
            log_info "Stopping service: $service_name"
            sudo systemctl stop "$service_name" || log_warning "Failed to stop $service_name"
        else
            log_debug "Service $service_name is not running"
        fi
    else
        log_debug "Service $service_name does not exist"
    fi
}

# Start service
start_service() {
    local service_name="$1"
    
    if service_exists "$service_name"; then
        log_info "Starting service: $service_name"
        sudo systemctl start "$service_name" || die "Failed to start $service_name"
        log_success "Service $service_name started"
    else
        log_warning "Service $service_name does not exist"
    fi
}

# Restart service
restart_service() {
    local service_name="$1"
    
    if service_exists "$service_name"; then
        log_info "Restarting service: $service_name"
        sudo systemctl restart "$service_name" || die "Failed to restart $service_name"
        log_success "Service $service_name restarted"
    else
        log_warning "Service $service_name does not exist"
    fi
}

# Enable service
enable_service() {
    local service_name="$1"
    
    if service_exists "$service_name"; then
        log_info "Enabling service: $service_name"
        sudo systemctl enable "$service_name" || die "Failed to enable $service_name"
        log_success "Service $service_name enabled"
    else
        log_warning "Service $service_name does not exist"
    fi
}

# ============================================================================
# GIT OPERATIONS
# ============================================================================

# Clone or update git repository
git_clone_or_update() {
    local repo_url="$1"
    local target_dir="$2"
    local branch="${3:-master}"
    
    if [[ -d "$target_dir/.git" ]]; then
        log_info "Updating existing repository: $target_dir"
        cd "$target_dir"
        git fetch origin || log_warning "Failed to fetch updates"
        git checkout "$branch" || log_warning "Failed to checkout branch: $branch"
        git pull origin "$branch" || log_warning "Failed to pull updates"
        cd - > /dev/null
    else
        log_info "Cloning repository: $repo_url"
        git clone --branch "$branch" "$repo_url" "$target_dir" || die "Failed to clone repository"
    fi
}

# ============================================================================
# FILE OPERATIONS
# ============================================================================

# Create backup of file or directory
backup_path() {
    local path="$1"
    local backup_suffix="${2:-.backup.$(date +%Y%m%d-%H%M%S)}"
    
    if [[ -e "$path" ]]; then
        local backup_path="${path}${backup_suffix}"
        log_info "Creating backup: $backup_path"
        cp -a "$path" "$backup_path" || log_warning "Failed to create backup of $path"
    fi
}

# Safe file write (atomic write with backup)
safe_write_file() {
    local file="$1"
    local content="$2"
    local backup="${3:-true}"
    
    # Create backup if file exists and backup is requested
    if [[ -f "$file" ]] && [[ "$backup" == "true" ]]; then
        backup_path "$file"
    fi
    
    # Write to temporary file first
    local temp_file="${file}.tmp.$$"
    echo "$content" > "$temp_file" || die "Failed to write to temporary file"
    
    # Move temporary file to target (atomic operation)
    mv "$temp_file" "$file" || die "Failed to move temporary file to target"
}

# Append to file if line doesn't exist
append_unique_line() {
    local file="$1"
    local line="$2"
    
    if [[ ! -f "$file" ]]; then
        echo "$line" > "$file"
    elif ! grep -Fxq "$line" "$file"; then
        echo "$line" >> "$file"
    fi
}

# ============================================================================
# PYTHON VIRTUAL ENVIRONMENT
# ============================================================================

# Create Python virtual environment
create_virtualenv() {
    local venv_path="$1"
    local python_version="${2:-python3}"
    
    if [[ ! -d "$venv_path" ]]; then
        log_info "Creating Python virtual environment: $venv_path"
        "$python_version" -m venv "$venv_path" || die "Failed to create virtual environment"
    else
        log_debug "Virtual environment already exists: $venv_path"
    fi
}

# Install Python package in virtual environment
pip_install() {
    local venv_path="$1"
    shift
    local packages="$*"
    
    log_info "Installing Python packages: $packages"
    "$venv_path/bin/pip" install --upgrade $packages || die "Failed to install packages: $packages"
}

# ============================================================================
# PROGRESS INDICATORS
# ============================================================================

# Show spinner while command runs
with_spinner() {
    local pid=$!
    local delay=0.1
    local spinstr='|/-\'
    
    while kill -0 $pid 2>/dev/null; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

# ============================================================================
# VERSION COMPARISON
# ============================================================================

# Compare version numbers (returns 0 if v1 >= v2)
version_gte() {
    local v1="$1"
    local v2="$2"
    
    [ "$(printf '%s\n' "$v2" "$v1" | sort -V | head -n1)" = "$v2" ]
}

# ============================================================================
# CLEANUP
# ============================================================================

# Clean up old logs
cleanup_old_logs() {
    local log_dir="$1"
    local days="${2:-$LOG_RETENTION_DAYS}"
    
    if [[ -d "$log_dir" ]]; then
        log_info "Cleaning up logs older than $days days in $log_dir"
        find "$log_dir" -name "*.log" -type f -mtime +$days -delete 2>/dev/null || true
    fi
}

# ============================================================================
# SYSTEM INFO
# ============================================================================

# Print system information
print_system_info() {
    print_header "System Information"
    
    log_info "Hostname: $(hostname)"
    log_info "OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)"
    log_info "Kernel: $(uname -r)"
    log_info "Architecture: $(uname -m)"
    log_info "User: $USER"
    log_info "Home: $HOME"
    log_info "RAM: $(free -h | awk 'NR==2 {print $2}')"
    log_info "Disk Space: $(df -h / | awk 'NR==2 {print $4}') free"
    log_info "Python: $(python3 --version 2>&1)"
    log_info "Git: $(git --version 2>&1)"
    
    echo ""
}

# ============================================================================
# EXPORT FUNCTIONS
# ============================================================================

# Make functions available to other scripts
export -f log_message log_info log_success log_warning log_error log_debug
export -f print_header die check_success
export -f confirm prompt_input
export -f check_not_root check_correct_user check_sudo check_internet
export -f check_disk_space check_ram check_dir_exists command_exists
export -f service_exists service_is_running stop_service start_service restart_service enable_service
export -f git_clone_or_update backup_path safe_write_file append_unique_line
export -f create_virtualenv pip_install version_gte
export -f cleanup_old_logs print_system_info
