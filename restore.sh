#!/bin/bash
# Quick Restore Script
# For disaster recovery - restores from fresh OS install

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                                                                ║"
echo "║        Klipper Quick Restore Script                           ║"
echo "║        Disaster Recovery from Git Backup                       ║"
echo "║                                                                ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check if running as correct user
EXPECTED_USER="cantainer"
if [[ "$USER" != "$EXPECTED_USER" ]]; then
    echo -e "${RED}Error: This script must be run as user: $EXPECTED_USER${NC}"
    echo "Current user: $USER"
    exit 1
fi

echo "This script will:"
echo "  1. Run the complete setup"
echo "  2. Restore config from GitHub backup"
echo "  3. Start all services"
echo ""

# Get GitHub repo
read -p "GitHub backup repository (username/repo or full URL): " GITHUB_REPO

if [[ -z "$GITHUB_REPO" ]]; then
    echo -e "${RED}Error: GitHub repository required${NC}"
    exit 1
fi

# Parse repository URL
if [[ "$GITHUB_REPO" =~ ^https:// ]]; then
    REPO_URL="$GITHUB_REPO"
else
    REPO_URL="https://github.com/${GITHUB_REPO}.git"
fi

echo ""
echo "Will restore from: $REPO_URL"
echo ""

read -p "Continue? (y/N): " -r CONFIRM
if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Restore cancelled"
    exit 0
fi

echo ""
echo "=========================================="
echo "Step 1: Running setup"
echo "=========================================="
echo ""

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Update config to disable git backup initially
sed -i 's/ENABLE_GIT_BACKUP="true"/ENABLE_GIT_BACKUP="false"/' "${SCRIPT_DIR}/config.env"

# Run main installation
"${SCRIPT_DIR}/install.sh" || {
    echo -e "${RED}Setup failed!${NC}"
    exit 1
}

echo ""
echo "=========================================="
echo "Step 2: Restoring configuration from backup"
echo "=========================================="
echo ""

CONFIG_DIR="/home/${EXPECTED_USER}/printer_data/config"

# Backup any existing configs
if [[ -d "$CONFIG_DIR" ]]; then
    echo "Backing up existing config..."
    mv "$CONFIG_DIR" "${CONFIG_DIR}.pre-restore.$(date +%Y%m%d-%H%M%S)"
fi

# Clone backup repository
echo "Cloning configuration from $REPO_URL..."
git clone "$REPO_URL" "$CONFIG_DIR" || {
    echo -e "${RED}Failed to clone backup repository!${NC}"
    echo "Please check:"
    echo "  - Repository URL is correct"
    echo "  - Repository is accessible (public or you have access)"
    echo "  - Network connection is working"
    exit 1
}

echo -e "${GREEN}Configuration restored successfully!${NC}"

echo ""
echo "=========================================="
echo "Step 3: Setting up automatic backups"
echo "=========================================="
echo ""

# Re-enable git backup in config
sed -i 's/ENABLE_GIT_BACKUP="false"/ENABLE_GIT_BACKUP="true"/' "${SCRIPT_DIR}/config.env"
sed -i "s|GITHUB_BACKUP_REPO=\"\"|GITHUB_BACKUP_REPO=\"${GITHUB_REPO}\"|" "${SCRIPT_DIR}/config.env"

# Setup git backup
"${SCRIPT_DIR}/scripts/git_backup.sh" setup || {
    echo -e "${YELLOW}Warning: Failed to setup automatic backups${NC}"
    echo "You can set this up manually later"
}

echo ""
echo "=========================================="
echo "Step 4: Starting services"
echo "=========================================="
echo ""

sudo systemctl restart klipper moonraker nginx

echo ""
echo "Waiting for services to start..."
sleep 5

# Check service status
if systemctl is-active --quiet klipper; then
    echo -e "${GREEN}✓${NC} Klipper is running"
else
    echo -e "${YELLOW}⚠${NC} Klipper is not running (check logs)"
fi

if systemctl is-active --quiet moonraker; then
    echo -e "${GREEN}✓${NC} Moonraker is running"
else
    echo -e "${YELLOW}⚠${NC} Moonraker is not running (check logs)"
fi

if systemctl is-active --quiet nginx; then
    echo -e "${GREEN}✓${NC} Nginx is running"
else
    echo -e "${YELLOW}⚠${NC} Nginx is not running (check logs)"
fi

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                                                                ║"
echo "║        ✓ Restore Complete!                                    ║"
echo "║                                                                ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Get IP address
IP_ADDRESS=$(hostname -I | awk '{print $1}')

echo "Access Mainsail at:"
echo "  • http://$(hostname).local"
echo "  • http://${IP_ADDRESS}"
echo ""

echo "Check logs:"
echo "  tail -f ~/printer_data/logs/klippy.log"
echo "  journalctl -u klipper -f"
echo ""

echo "If system hardening was enabled, reboot is recommended:"
echo "  sudo reboot"
echo ""
