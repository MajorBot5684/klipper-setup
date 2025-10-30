#!/bin/bash
# Quick Git Push Script

cd /home/claude/klipper-setup

# Initialize git if not already
git init

# Add all files
git add .

# Commit
git commit -m "Initial commit: Complete Klipper setup system with Happy Hare Mainsail fork"

# Add your GitHub repo as remote (replace with your actual repo URL)
git remote add origin https://github.com/yourusername/klipper-config.git

# Push to main branch
git branch -M main
git push -u origin main --force

echo "Done! Setup system pushed to GitHub"
