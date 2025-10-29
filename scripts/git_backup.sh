#!/bin/bash
# Git Backup System Script
# Automatic backup of Klipper configuration files

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Load configuration and utilities
source "${ROOT_DIR}/config.env"
source "${ROOT_DIR}/lib/utils.sh"

# ============================================================================
# GIT INITIALIZATION
# ============================================================================

initialize_git_repo() {
    print_header "Initializing Git Repository"
    
    # Check if config directory exists
    if [[ ! -d "$CONFIG_DIR" ]]; then
        die "Config directory does not exist: $CONFIG_DIR"
    fi
    
    cd "$CONFIG_DIR"
    
    # Initialize git if not already initialized
    if [[ ! -d ".git" ]]; then
        log_info "Initializing new git repository..."
        git init || die "Failed to initialize git repository"
    else
        log_info "Git repository already initialized"
    fi
    
    # Configure git user
    log_info "Configuring git user..."
    git config user.name "$GIT_USER_NAME" || log_warning "Failed to set git user.name"
    git config user.email "$GIT_USER_EMAIL" || log_warning "Failed to set git user.email"
    
    # Create .gitignore if it doesn't exist
    if [[ ! -f ".gitignore" ]]; then
        log_info "Creating .gitignore..."
        cat > .gitignore <<'EOF'
# Ignore log files
*.log
*.log.*

# Ignore backup files
*.bak
*.backup
*.tmp
*~

# Ignore generated files
.moonraker_database/
.moonraker_database_lock
.theme/
printer-*.cfg
*.swp
*.swo

# Ignore sensitive files
*.pem
*.key
secrets.cfg

# Keep important configs
!printer.cfg
!moonraker.conf
!crowsnest.conf
!*.cfg
!*.conf
EOF
    else
        log_info ".gitignore already exists"
    fi
    
    # Create README if it doesn't exist
    if [[ ! -f "README.md" ]]; then
        log_info "Creating README.md..."
        cat > README.md <<EOF
# Klipper Configuration Backup

This repository contains automatic backups of Klipper configuration files.

## System Information
- Hostname: $(hostname)
- User: $KLIPPER_USER
- Config Path: $CONFIG_DIR

## Backup Information
- Auto-backup enabled: $ENABLE_GIT_BACKUP
- Backup schedule: $BACKUP_CRON_SCHEDULE
- Last update: $(date)

## Files Included
- printer.cfg - Main printer configuration
- moonraker.conf - Moonraker API server configuration
- *.cfg - All configuration files
- macros/ - Custom G-code macros

## Restore Instructions
To restore these configurations:
1. Clone this repository to your config directory
2. Review and adjust paths if needed
3. Restart Klipper services

## Notes
- This backup is automated via cron
- Sensitive files (keys, secrets) are excluded via .gitignore
- Generated files and databases are excluded
EOF
    else
        log_info "README.md already exists"
    fi
    
    # Initial commit if no commits exist
    if ! git rev-parse HEAD &>/dev/null; then
        log_info "Creating initial commit..."
        git add .gitignore README.md
        git commit -m "Initial commit: Setup git backup system" || log_warning "Initial commit failed"
    fi
    
    log_success "Git repository initialized"
}

# ============================================================================
# GITHUB REMOTE SETUP
# ============================================================================

setup_github_remote() {
    if [[ -z "$GITHUB_BACKUP_REPO" ]]; then
        log_info "No GitHub repository configured, skipping remote setup"
        return 0
    fi
    
    print_header "Setting Up GitHub Remote"
    
    cd "$CONFIG_DIR"
    
    # Parse repository URL
    local repo_url
    if [[ "$GITHUB_BACKUP_REPO" =~ ^https:// ]]; then
        repo_url="$GITHUB_BACKUP_REPO"
    else
        repo_url="https://github.com/${GITHUB_BACKUP_REPO}.git"
    fi
    
    log_info "GitHub repository: $repo_url"
    
    # Check if remote exists
    if git remote | grep -q "^origin$"; then
        log_info "Remote 'origin' already exists"
        local current_url=$(git remote get-url origin)
        
        if [[ "$current_url" != "$repo_url" ]]; then
            log_warning "Remote URL mismatch. Current: $current_url, Expected: $repo_url"
            
            if confirm "Update remote URL?"; then
                git remote set-url origin "$repo_url"
                log_success "Remote URL updated"
            fi
        fi
    else
        log_info "Adding remote 'origin'..."
        git remote add origin "$repo_url" || die "Failed to add remote"
        log_success "Remote added"
    fi
    
    # Test GitHub connectivity
    log_info "Testing GitHub connectivity..."
    if git ls-remote origin &>/dev/null; then
        log_success "GitHub remote is accessible"
    else
        log_error "Cannot access GitHub remote"
        log_info "Make sure:"
        log_info "  1. The repository exists on GitHub"
        log_info "  2. You have SSH keys set up OR use HTTPS with credentials"
        log_info "  3. Your network allows GitHub access"
        
        if confirm "Continue without remote push capability?"; then
            log_warning "Proceeding with local backups only"
        else
            die "GitHub remote setup failed"
        fi
    fi
}

# ============================================================================
# BACKUP FUNCTIONS
# ============================================================================

create_backup() {
    local message="${1:-Automatic backup: $(date '+%Y-%m-%d %H:%M:%S')}"
    
    cd "$CONFIG_DIR"
    
    log_info "Creating backup commit..."
    
    # Add all tracked and new config files
    git add *.cfg *.conf 2>/dev/null || true
    git add macros/*.cfg 2>/dev/null || true
    git add README.md .gitignore 2>/dev/null || true
    
    # Check if there are changes to commit
    if git diff --cached --quiet; then
        log_info "No changes to commit"
        return 0
    fi
    
    # Create commit
    git commit -m "$message" || die "Failed to create commit"
    log_success "Backup commit created"
    
    # Show what was backed up
    log_info "Files backed up:"
    git diff --name-only HEAD~1 HEAD | while read file; do
        log_info "  - $file"
    done
    
    # Push to remote if configured
    if [[ -n "$GITHUB_BACKUP_REPO" ]]; then
        push_to_remote
    fi
    
    return 0
}

push_to_remote() {
    log_info "Pushing to remote repository..."
    
    cd "$CONFIG_DIR"
    
    # Check if remote exists
    if ! git remote | grep -q "^origin$"; then
        log_warning "No remote configured, skipping push"
        return 0
    fi
    
    # Try to push
    if git push -u origin master 2>/dev/null || git push -u origin main 2>/dev/null; then
        log_success "Pushed to remote repository"
    else
        log_error "Failed to push to remote repository"
        log_warning "Backup is still saved locally"
        
        # Check for common issues
        if ! git ls-remote origin &>/dev/null; then
            log_error "Cannot access remote repository"
            log_info "This might be due to:"
            log_info "  - Network connectivity issues"
            log_info "  - Authentication problems (SSH keys or credentials)"
            log_info "  - Repository doesn't exist or is private"
        fi
    fi
}

# ============================================================================
# BACKUP SCRIPT CREATION
# ============================================================================

create_backup_script() {
    print_header "Creating Backup Script"
    
    local backup_script="/usr/local/bin/klipper-config-backup"
    
    log_info "Creating backup script: $backup_script"
    
    sudo bash -c "cat > $backup_script" <<'BACKUP_SCRIPT'
#!/bin/bash
# Klipper Configuration Backup Script
# This script is run automatically by cron

# Load configuration
CONFIG_ENV="/home/cantainer/klipper-setup/config.env"
if [[ -f "$CONFIG_ENV" ]]; then
    source "$CONFIG_ENV"
else
    # Fallback values
    CONFIG_DIR="/home/cantainer/printer_data/config"
    GITHUB_BACKUP_REPO=""
    SETUP_LOG_FILE="/var/log/klipper-setup/backup.log"
fi

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$SETUP_LOG_FILE"
}

# Change to config directory
cd "$CONFIG_DIR" || exit 1

# Check if git is initialized
if [[ ! -d ".git" ]]; then
    log "ERROR: Git repository not initialized in $CONFIG_DIR"
    exit 1
fi

# Add changes
git add *.cfg *.conf 2>/dev/null || true
git add macros/*.cfg 2>/dev/null || true
git add README.md .gitignore 2>/dev/null || true

# Check if there are changes
if git diff --cached --quiet; then
    log "No changes to backup"
    exit 0
fi

# Create commit
COMMIT_MSG="Automatic backup: $(date '+%Y-%m-%d %H:%M:%S')"
if git commit -m "$COMMIT_MSG"; then
    log "Backup commit created: $COMMIT_MSG"
    
    # Push to remote if configured
    if [[ -n "$GITHUB_BACKUP_REPO" ]] && git remote | grep -q "^origin$"; then
        if git push origin master 2>/dev/null || git push origin main 2>/dev/null; then
            log "Pushed to remote repository"
        else
            log "WARNING: Failed to push to remote (local backup saved)"
        fi
    fi
else
    log "ERROR: Failed to create backup commit"
    exit 1
fi
BACKUP_SCRIPT
    
    # Make executable
    sudo chmod +x "$backup_script"
    
    log_success "Backup script created"
}

# ============================================================================
# CRON JOB SETUP
# ============================================================================

setup_cron_job() {
    print_header "Setting Up Automatic Backups"
    
    log_info "Schedule: $BACKUP_CRON_SCHEDULE"
    
    # Create cron job
    local cron_command="/usr/local/bin/klipper-config-backup"
    local cron_entry="$BACKUP_CRON_SCHEDULE $cron_command >> /var/log/klipper-setup/backup.log 2>&1"
    
    # Check if cron job already exists
    if crontab -l 2>/dev/null | grep -q "klipper-config-backup"; then
        log_info "Cron job already exists, updating..."
        
        # Remove old entry
        crontab -l 2>/dev/null | grep -v "klipper-config-backup" | crontab -
    fi
    
    # Add new entry
    log_info "Adding cron job..."
    (crontab -l 2>/dev/null; echo "$cron_entry") | crontab -
    
    log_success "Automatic backup scheduled"
    log_info "Backups will run: $BACKUP_CRON_SCHEDULE"
    
    # Show current crontab
    log_info "Current crontab:"
    crontab -l | grep "klipper-config-backup" || log_warning "Cron job not found in crontab"
}

# ============================================================================
# MANUAL BACKUP
# ============================================================================

manual_backup() {
    print_header "Creating Manual Backup"
    
    local message="$1"
    if [[ -z "$message" ]]; then
        prompt_input "Enter backup message (or press enter for default)" \
            "Manual backup: $(date '+%Y-%m-%d %H:%M:%S')" message
    fi
    
    create_backup "$message"
    
    log_success "Manual backup complete"
}

# ============================================================================
# RESTORE FUNCTIONS
# ============================================================================

restore_from_backup() {
    print_header "Restore from Backup"
    
    cd "$CONFIG_DIR"
    
    # Check if git repo exists
    if [[ ! -d ".git" ]]; then
        die "No git repository found in $CONFIG_DIR"
    fi
    
    # Show available commits
    echo "Recent backups:"
    git log --oneline -10
    echo ""
    
    # Get commit hash
    local commit_hash
    prompt_input "Enter commit hash to restore (or 'HEAD' for latest)" "HEAD" commit_hash
    
    # Confirm
    echo ""
    log_warning "This will restore files to the state of commit: $commit_hash"
    log_warning "Current changes will be backed up before restore"
    
    if ! confirm "Continue with restore?"; then
        log_info "Restore cancelled"
        return 0
    fi
    
    # Create safety backup
    log_info "Creating safety backup of current state..."
    create_backup "Pre-restore backup: $(date '+%Y-%m-%d %H:%M:%S')"
    
    # Restore files
    log_info "Restoring files from commit $commit_hash..."
    git checkout "$commit_hash" -- . || die "Failed to restore files"
    
    log_success "Files restored from backup"
    log_warning "Remember to restart Klipper services after restore"
    
    if confirm "Restart Klipper and Moonraker now?"; then
        sudo systemctl restart klipper moonraker
        log_success "Services restarted"
    fi
}

# ============================================================================
# STATUS AND INFO
# ============================================================================

show_backup_status() {
    print_header "Backup Status"
    
    cd "$CONFIG_DIR"
    
    # Check if git is initialized
    if [[ ! -d ".git" ]]; then
        log_error "Git repository not initialized"
        return 1
    fi
    
    echo "Repository Location: $CONFIG_DIR"
    echo ""
    
    # Show git status
    echo "Git Status:"
    git status --short
    echo ""
    
    # Show recent commits
    echo "Recent Backups:"
    git log --oneline -10 --pretty=format:"%h - %s (%cr)" || log_warning "No commits yet"
    echo ""
    echo ""
    
    # Show remote info
    if git remote | grep -q "^origin$"; then
        echo "Remote Repository:"
        git remote get-url origin
        echo ""
        
        # Check if remote is accessible
        if git ls-remote origin &>/dev/null; then
            echo -e "${GREEN}✓${NC} Remote is accessible"
            
            # Check if local is up to date with remote
            git fetch origin &>/dev/null || true
            local local_commit=$(git rev-parse @)
            local remote_commit=$(git rev-parse @{u} 2>/dev/null || echo "")
            
            if [[ -n "$remote_commit" ]]; then
                if [[ "$local_commit" == "$remote_commit" ]]; then
                    echo -e "${GREEN}✓${NC} Local is up to date with remote"
                else
                    echo -e "${YELLOW}⚠${NC} Local differs from remote"
                fi
            fi
        else
            echo -e "${RED}✗${NC} Remote is not accessible"
        fi
    else
        echo "No remote repository configured"
    fi
    echo ""
    
    # Show cron status
    echo "Automatic Backup Schedule:"
    if crontab -l 2>/dev/null | grep -q "klipper-config-backup"; then
        crontab -l | grep "klipper-config-backup"
        echo -e "${GREEN}✓${NC} Automatic backups enabled"
    else
        echo -e "${RED}✗${NC} Automatic backups not configured"
    fi
    echo ""
    
    # Show last backup time
    if [[ -f "$SETUP_LOG_FILE" ]]; then
        echo "Last Backup Activity:"
        tail -5 "$SETUP_LOG_FILE" 2>/dev/null || echo "No backup log found"
    fi
}

# ============================================================================
# MAIN SETUP
# ============================================================================

setup_git_backup() {
    if [[ "$ENABLE_GIT_BACKUP" != "true" ]]; then
        log_info "Git backup is disabled in configuration"
        return 0
    fi
    
    init_logging
    
    log_info "Setting up git backup system..."
    
    # Initialize repository
    initialize_git_repo
    
    # Setup GitHub remote if configured
    setup_github_remote
    
    # Create initial backup
    log_info "Creating initial backup..."
    create_backup "Initial setup backup: $(date '+%Y-%m-%d %H:%M:%S')"
    
    # Create backup script
    create_backup_script
    
    # Setup cron job
    setup_cron_job
    
    log_success "Git backup system setup complete!"
    
    echo ""
    print_header "Backup System Information"
    echo "Config directory: $CONFIG_DIR"
    echo "Backup schedule: $BACKUP_CRON_SCHEDULE"
    if [[ -n "$GITHUB_BACKUP_REPO" ]]; then
        echo "Remote repository: $GITHUB_BACKUP_REPO"
    else
        echo "Remote repository: None (local backups only)"
    fi
    echo ""
    echo "Manual backup command: $0 backup"
    echo "Show status: $0 status"
    echo "Restore: $0 restore"
    echo ""
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    local action="${1:-setup}"
    
    case "$action" in
        setup)
            setup_git_backup
            ;;
        backup)
            init_logging
            manual_backup "$2"
            ;;
        status)
            show_backup_status
            ;;
        restore)
            init_logging
            restore_from_backup
            ;;
        *)
            echo "Usage: $0 {setup|backup|status|restore}"
            echo ""
            echo "Commands:"
            echo "  setup   - Initialize and configure git backup system"
            echo "  backup  - Create manual backup now"
            echo "  status  - Show backup status and information"
            echo "  restore - Restore from a previous backup"
            exit 1
            ;;
    esac
}

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
