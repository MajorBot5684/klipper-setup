#!/bin/bash
# Make all scripts executable
# Run this after cloning the repository

echo "Making scripts executable..."

chmod +x install.sh
chmod +x restore.sh
chmod +x lib/utils.sh
chmod +x scripts/preflight.sh
chmod +x scripts/install_software.sh
chmod +x scripts/harden_system.sh
chmod +x scripts/git_backup.sh

echo "✓ All scripts are now executable"
echo ""
echo "Ready to install!"
echo "Run: ./install.sh"
