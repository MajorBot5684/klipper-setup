# Installation Instructions

Complete step-by-step guide to install the Klipper setup system on your Raspberry Pi.

## 📋 Prerequisites

### Hardware Requirements
- Raspberry Pi 3/4/5 or compatible SBC
- NVMe SSD (recommended) or quality SD card (16GB minimum)
- 512MB+ RAM (1GB+ recommended)
- Stable power supply (5V 3A minimum)
- Internet connection (Ethernet recommended)

### Software Requirements
- Fresh Raspberry Pi OS install (Bookworm or Bullseye)
- SSH access enabled
- User account created (default: `cantainer`)

### Before You Begin
1. ✅ Flash fresh Raspberry Pi OS to your storage
2. ✅ Boot and complete initial setup (user, network, SSH)
3. ✅ Update system: `sudo apt-get update && sudo apt-get upgrade`
4. ✅ Note your username (will be used as `KLIPPER_USER`)
5. ✅ (Optional) Create GitHub repository for config backup

---

## 🚀 Installation Methods

Choose the method that best fits your needs:

### Method 1: Fresh Full Install (Recommended)
Complete automated setup on fresh OS installation.

**Time:** 15-30 minutes  
**Best for:** New installations, clean slate

### Method 2: Quick Restore
Restore from existing GitHub backup on fresh OS.

**Time:** 15-30 minutes  
**Best for:** Disaster recovery, rebuilding after SD card failure

### Method 3: Existing System Update
Add this setup system to existing Klipper installation.

**Time:** 10-15 minutes  
**Best for:** Adding backup/hardening to working printer

---

## Method 1: Fresh Full Install

Perfect for new installations. Installs everything from scratch.

### Step 1: SSH Into Your Pi

```bash
ssh cantainer@mainsailos.local
# or
ssh cantainer@[your-pi-ip]
```

### Step 2: Download Setup System

```bash
cd ~
git clone https://github.com/yourusername/klipper-setup.git
cd klipper-setup
```

### Step 3: Make Scripts Executable

```bash
chmod +x make_executable.sh
./make_executable.sh
```

### Step 4: Configure Installation

```bash
nano config.env
```

**Essential settings to check:**

```bash
# User Configuration
KLIPPER_USER="cantainer"  # Change to YOUR username

# Components to Install (true/false)
INSTALL_KALICO="true"
INSTALL_MOONRAKER="true"
INSTALL_MAINSAIL="true"
INSTALL_HAPPY_HARE="true"      # Set false if no MMU
INSTALL_CARTOGRAPHER="true"     # Set false if no Cartographer
INSTALL_CROWSNEST="true"        # Set false if no camera

# Git Backup (optional but recommended)
ENABLE_GIT_BACKUP="true"
GITHUB_BACKUP_REPO="yourusername/printer-backup"  # Your GitHub repo

# System Hardening (recommended)
ENABLE_LOG2RAM="true"
ENABLE_VOLATILE_JOURNAL="true"
DISABLE_SWAP="true"
ENABLE_FS_OPTIMIZATIONS="true"
```

**Save:** Ctrl+X, then Y, then Enter

### Step 5: Run Installation

```bash
./install.sh
```

**What happens:**
1. Pre-flight checks validate system
2. System dependencies installed
3. Software components installed
4. System hardening applied
5. Git backup configured
6. Services started

**During installation:**
- Follow any prompts
- Enter sudo password when requested
- Confirm installation steps

### Step 6: Configure Your Printer

After installation completes:

```bash
nano ~/printer_data/config/printer.cfg
```

Use the example in `examples/printer.cfg.example` as reference.

**Minimum required:**
- MCU serial connection
- Stepper configuration
- Heater configuration
- Basic kinematics

### Step 7: Restart Services

```bash
sudo systemctl restart klipper moonraker
```

### Step 8: Verify Installation

```bash
./install.sh --verify
```

Check that all services are running:
```bash
sudo systemctl status klipper moonraker nginx
```

### Step 9: Access Mainsail

Open in browser:
- http://mainsailos.local
- http://[your-pi-ip]

### Step 10: Reboot (if hardening enabled)

```bash
sudo reboot
```

---

## Method 2: Quick Restore from Backup

Fastest way to restore a working system from backup.

### Prerequisites
- Existing GitHub backup repository with configs
- Fresh Raspberry Pi OS installed

### Steps

1. **SSH into Pi:**
   ```bash
   ssh cantainer@mainsailos.local
   ```

2. **Download and run restore:**
   ```bash
   cd ~
   git clone https://github.com/yourusername/klipper-setup.git
   cd klipper-setup
   chmod +x restore.sh
   ./restore.sh
   ```

3. **Enter GitHub repo when prompted:**
   ```
   GitHub backup repository: yourusername/printer-backup
   ```

4. **Wait for completion** (15-30 minutes)

5. **Reboot:**
   ```bash
   sudo reboot
   ```

Done! Your printer is restored to the backed-up state.

---

## Method 3: Add to Existing System

Add backup and hardening to existing Klipper installation.

### Step 1: Backup Existing Installation

```bash
cd ~
tar -czf klipper-backup-$(date +%Y%m%d).tar.gz \
    printer_data/config \
    kalico \
    moonraker \
    mainsail
```

### Step 2: Download Setup System

```bash
cd ~
git clone https://github.com/yourusername/klipper-setup.git
cd klipper-setup
chmod +x make_executable.sh
./make_executable.sh
```

### Step 3: Configure

```bash
nano config.env
```

**Recommended for existing systems:**
```bash
# Disable software installation (already installed)
INSTALL_KALICO="false"
INSTALL_MOONRAKER="false"
INSTALL_MAINSAIL="false"

# Enable backup
ENABLE_GIT_BACKUP="true"
GITHUB_BACKUP_REPO="yourusername/printer-backup"

# Optional: Enable hardening
ENABLE_LOG2RAM="true"
ENABLE_VOLATILE_JOURNAL="true"
DISABLE_SWAP="true"
```

### Step 4: Setup Git Backup Only

```bash
./scripts/git_backup.sh setup
```

### Step 5: Optional System Hardening

```bash
./scripts/harden_system.sh
```

### Step 6: Verify

```bash
./scripts/git_backup.sh status
```

---

## 🔧 Post-Installation Configuration

### Configure Printer

```bash
nano ~/printer_data/config/printer.cfg
```

Use the example in `examples/printer.cfg.example` as reference.

**Minimum required:**
- MCU serial connection
- Stepper configuration
- Heater configuration
- Basic kinematics

**Note:** Happy Hare is already configured if you enabled it during installation.

### Configure Camera (if installed)

```bash
nano ~/printer_data/config/crowsnest.conf
```

Set your camera device (usually `/dev/video0`).

### Setup GitHub Authentication

**For HTTPS:**
```bash
cd ~/printer_data/config
git config credential.helper store
git push
# Enter username and Personal Access Token
```

**For SSH:**
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
cat ~/.ssh/id_ed25519.pub
# Add public key to GitHub
```

Test:
```bash
ssh -T git@github.com
```

### Verify Automatic Backups

```bash
crontab -l | grep backup
tail /var/log/klipper-setup/backup.log
```

---

## ✅ Verification Checklist

After installation, verify everything works:

- [ ] Klipper service running: `systemctl status klipper`
- [ ] Moonraker service running: `systemctl status moonraker`
- [ ] Nginx service running: `systemctl status nginx`
- [ ] Can access Mainsail web interface
- [ ] printer.cfg is configured
- [ ] MCU connected (check Mainsail)
- [ ] Git repository initialized in config directory
- [ ] Automatic backups scheduled (check crontab)
- [ ] log2ram active (if enabled): `df -h | grep log2ram`
- [ ] Swap disabled (if enabled): `swapon --show` (should be empty)

---

## 🐛 Common Issues & Solutions

### Issue: Pre-flight checks fail

**Solution:**
```bash
./scripts/preflight.sh
# Address issues listed
sudo apt-get update
sudo apt-get install git python3 python3-pip
```

### Issue: Permission denied

**Solution:**
```bash
# Make sure you're the correct user
whoami

# If wrong user, switch:
su - cantainer
cd ~/klipper-setup
```

### Issue: Can't push to GitHub

**Solution:**
```bash
# Setup authentication (see Post-Installation Configuration above)
cd ~/printer_data/config
git remote -v
git ls-remote origin  # Test connection
```

### Issue: Services won't start

**Solution:**
```bash
# Check logs
journalctl -u klipper -n 50
journalctl -u moonraker -n 50

# Common fixes:
# - Check printer.cfg syntax
# - Verify MCU serial connection
# - Check file permissions
```

### Issue: Out of disk space

**Solution:**
```bash
df -h
sudo apt-get clean
sudo apt-get autoremove
# Remove old logs manually if needed
```

---

## 🔄 Updating the System

### Update Klipper/Kalico

Use Mainsail's update manager (recommended), or:

```bash
cd ~/kalico
git pull
sudo systemctl restart klipper
```

### Update Moonraker

```bash
cd ~/moonraker
git pull
sudo systemctl restart moonraker
```

### Update Setup Scripts

```bash
cd ~/klipper-setup
git pull
```

---

## 🆘 Emergency Recovery

### If System Becomes Unstable

1. **Boot from backup SD card**
2. **Or restore from git backup:**
   ```bash
   cd ~/printer_data/config
   git log --oneline  # Find good commit
   git checkout <commit-hash>
   sudo systemctl restart klipper moonraker
   ```

### If Storage Fails

1. **Flash fresh OS to new storage**
2. **Run restore script:**
   ```bash
   ./restore.sh
   ```
3. **Enter your GitHub backup repo**

---

## 📞 Getting Help

1. Check logs: `tail -f ~/printer_data/logs/klippy.log`
2. Check setup logs: `cat /var/log/klipper-setup/setup.log`
3. Run verification: `./install.sh --verify`
4. Check service status: `systemctl status klipper moonraker`
5. Review README.md troubleshooting section

---

## 📚 Additional Resources

- **Klipper Documentation:** https://www.klipper3d.org/
- **Mainsail Documentation:** https://docs.mainsail.xyz/
- **Moonraker Documentation:** https://moonraker.readthedocs.io/
- **Happy Hare Documentation:** https://github.com/moggieuk/Happy-Hare

---

**Installation complete! Happy printing! 🎉**
