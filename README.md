# Klipper Complete Setup System

A comprehensive, modular setup system for Klipper 3D printers running on Raspberry Pi with automated installation, system hardening, and config backups.

## 🎯 Features

### Software Installation
- **Kalico** (Klipper fork) with full Python environment
- **Moonraker** API server with PolicyKit integration
- **Mainsail** web interface (Happy Hare fork) with nginx configuration
- **Happy Hare** MMU software (Mainsail fork)
- **Cartographer** probe support
- **Crowsnest** camera streaming
- Automated dependency installation
- Systemd service configuration

### System Hardening
- **log2ram** - Moves logs to RAM to reduce flash writes
- **Volatile journald** - RAM-only system logging
- **Swap disabled** - Reduces writes and improves power-loss resilience
- **Filesystem optimizations** - noatime, reduced commit intervals
- **Boot optimizations** - Faster boot, fewer writes

### Automatic Git Backups
- Automatic git repository in config directory
- Scheduled cron backups (default: every 6 hours)
- Optional GitHub integration with remote push
- Easy restore from any previous backup
- Tracks all config files and macros

### Safety Features
- Comprehensive pre-flight checks
- Automatic backup before installation
- Idempotent scripts (safe to run multiple times)
- Detailed logging of all operations
- Error handling with graceful failures

## 📋 Requirements

### Hardware
- Raspberry Pi (3/4/5 or compatible)
- NVMe SSD or quality SD card (SSD strongly recommended)
- 512MB+ RAM (1GB+ recommended)
- 2GB+ free disk space

### Software
- Raspberry Pi OS (Bookworm/Bullseye)
- Internet connection
- Sudo access

## 🚀 Quick Start

### 1. Download the Setup System

```bash
cd ~
git clone <your-repo-url> klipper-setup
cd klipper-setup
```

### 2. Configure Your Installation

Edit `config.env` with your preferences:

```bash
nano config.env
```

**Key settings to review:**
- `KLIPPER_USER` - Your username (default: cantainer)
- `GITHUB_BACKUP_REPO` - Your backup repository (optional)
- `INSTALL_*` - Which components to install
- `ENABLE_*` - Which hardening features to enable

### 3. Run Installation

```bash
chmod +x install.sh
./install.sh
```

The script will:
1. Run pre-flight checks
2. Install all selected software
3. Harden the system
4. Setup automatic backups
5. Configure and start services

**Installation time:** 15-30 minutes

### 4. Configure Your Printer

After installation:

1. **Edit printer.cfg:**
   ```bash
   nano ~/printer_data/config/printer.cfg
   ```

2. **Restart services:**
   ```bash
   sudo systemctl restart klipper moonraker
   ```

3. **Access Mainsail:**
   - Open http://mainsailos.local or http://[your-pi-ip]

**Note:** Happy Hare (if enabled) is configured interactively during installation.

## 📁 Directory Structure

```
klipper-setup/
├── config.env              # Main configuration file
├── install.sh              # Main installation script
├── lib/
│   └── utils.sh           # Utility functions library
├── scripts/
│   ├── preflight.sh       # Pre-flight checks
│   ├── install_software.sh # Software installation
│   ├── harden_system.sh   # System hardening
│   └── git_backup.sh      # Git backup system
└── README.md              # This file
```

**Installed directories:**
```
~/printer_data/
├── config/                # Configuration files
├── logs/                  # Log files
├── gcodes/                # G-code files
└── comms/                 # Communication sockets

~/kalico/                  # Kalico (Klipper)
~/moonraker/               # Moonraker
~/mainsail/                # Mainsail web UI
~/Happy-Hare/              # Happy Hare MMU
~/cartographer-klipper/    # Cartographer probe
~/crowsnest/               # Crowsnest camera
```

## 🔧 Configuration Guide

### config.env Sections

#### User Configuration
```bash
KLIPPER_USER="cantainer"        # Primary user
KLIPPER_HOME="/home/cantainer"  # User home directory
```

#### Software Installation
```bash
INSTALL_KALICO="true"           # Install Kalico
INSTALL_MOONRAKER="true"        # Install Moonraker
INSTALL_MAINSAIL="true"         # Install Mainsail
INSTALL_HAPPY_HARE="true"       # Install Happy Hare
INSTALL_CARTOGRAPHER="true"     # Install Cartographer
INSTALL_CROWSNEST="true"        # Install Crowsnest
```

#### Git Backup
```bash
ENABLE_GIT_BACKUP="true"
GITHUB_BACKUP_REPO="username/repo-name"  # Optional
BACKUP_CRON_SCHEDULE="0 */6 * * *"       # Every 6 hours
GIT_USER_NAME="Klipper Auto-Backup"
GIT_USER_EMAIL="klipper@localhost"
```

#### System Hardening
```bash
ENABLE_LOG2RAM="true"           # Move logs to RAM
LOG2RAM_SIZE="128M"             # RAM allocated for logs
ENABLE_VOLATILE_JOURNAL="true"  # RAM-only journald
JOURNAL_MAX_SIZE="100M"         # Max journal size
DISABLE_SWAP="true"             # Disable swap
ENABLE_FS_OPTIMIZATIONS="true"  # Optimize filesystem
```

## 📝 Usage

### Running Individual Components

**Pre-flight checks only:**
```bash
./install.sh --preflight
```

**Install software only:**
```bash
./install.sh --software
```

**System hardening only:**
```bash
./install.sh --harden
```

**Setup git backup only:**
```bash
./install.sh --backup
```

**Verify installation:**
```bash
./install.sh --verify
```

### Git Backup Commands

**Create manual backup:**
```bash
./scripts/git_backup.sh backup "My backup message"
```

**Show backup status:**
```bash
./scripts/git_backup.sh status
```

**Restore from backup:**
```bash
./scripts/git_backup.sh restore
```

### Service Management

**View service status:**
```bash
sudo systemctl status klipper
sudo systemctl status moonraker
```

**Restart services:**
```bash
sudo systemctl restart klipper moonraker
```

**View logs:**
```bash
tail -f ~/printer_data/logs/klippy.log
journalctl -u klipper -f
```

## 🔄 Updates and Maintenance

### Updating Software

Each component can be updated individually:

```bash
# Update Kalico
cd ~/kalico
git pull
./scripts/install-octopi.sh  # If available

# Update Moonraker
cd ~/moonraker
git pull

# Restart services
sudo systemctl restart klipper moonraker
```

Or use Mainsail's update manager (recommended).

### Re-running Setup

The scripts are idempotent and can be safely re-run:

```bash
./install.sh
```

This will:
- Update existing installations
- Not overwrite your printer.cfg
- Preserve your configurations

### Cleaning Old Logs

Logs are automatically managed by log2ram, but you can manually clean:

```bash
sudo systemctl stop log2ram
sudo rm -rf /var/log/*.log.* /var/log/*.gz
sudo systemctl start log2ram
```

## 🛡️ System Hardening Details

### What Gets Hardened

1. **Log2ram**
   - Moves /var/log to RAM
   - Syncs to disk hourly
   - Reduces writes by ~80%

2. **Volatile Journald**
   - All systemd logs in RAM
   - No persistent journal on disk
   - Logs lost on power failure (by design)

3. **Swap Disabled**
   - Removes swap file/partition
   - Prevents swap writes
   - Improves power-loss resilience

4. **Filesystem Optimizations**
   - noatime mount option (no access time updates)
   - nodiratime (no directory access time updates)
   - tmpfs for /tmp and /var/tmp
   - Reduced commit intervals

5. **Service Optimizations**
   - Disabled daily apt updates
   - Disabled man-db updates
   - Reduced logrotate frequency

### Trade-offs

**Benefits:**
- ✅ Significantly reduced disk writes
- ✅ Better power-loss resilience
- ✅ Longer storage lifespan
- ✅ Faster system performance

**Limitations:**
- ⚠️ Logs lost on unexpected power loss (by design)
- ⚠️ Slightly higher RAM usage (~128-200MB)
- ⚠️ Need to reboot for full effect

## 🔧 Troubleshooting

### Installation Issues

**Problem:** Pre-flight checks fail
```bash
# Check specific issues reported
./scripts/preflight.sh

# Common fixes:
sudo apt-get update
sudo apt-get install git python3 python3-pip
```

**Problem:** Permission denied errors
```bash
# Ensure running as correct user
whoami  # Should show: cantainer

# If running as wrong user:
su - cantainer
cd ~/klipper-setup
./install.sh
```

**Problem:** Out of disk space
```bash
# Check available space
df -h

# Clean up if needed
sudo apt-get clean
sudo apt-get autoremove
```

### Service Issues

**Problem:** Klipper won't start
```bash
# Check logs
journalctl -u klipper -n 50

# Common causes:
# - printer.cfg syntax errors
# - MCU not connected
# - Serial port permissions

# Check MCU connection:
ls -l /dev/serial/by-id/
```

**Problem:** Moonraker won't start
```bash
# Check logs
journalctl -u moonraker -n 50

# Check moonraker.conf
nano ~/printer_data/config/moonraker.conf

# Restart
sudo systemctl restart moonraker
```

**Problem:** Can't access Mainsail
```bash
# Check nginx
sudo systemctl status nginx
sudo nginx -t  # Test config

# Check firewall
sudo ufw status

# Try local IP instead of hostname
hostname -I
```

### Backup Issues

**Problem:** Git push fails
```bash
# Check remote
cd ~/printer_data/config
git remote -v

# Check authentication
ssh -T git@github.com  # For SSH
# Or configure HTTPS credentials

# Test connectivity
git ls-remote origin
```

**Problem:** Automatic backups not running
```bash
# Check crontab
crontab -l | grep backup

# Check backup script
ls -l /usr/local/bin/klipper-config-backup

# Check logs
tail /var/log/klipper-setup/backup.log
```

### System Hardening Issues

**Problem:** Out of RAM with log2ram
```bash
# Check log2ram size
df -h | grep log2ram

# Increase size in config.env:
LOG2RAM_SIZE="256M"

# Re-run hardening
./scripts/harden_system.sh
sudo reboot
```

**Problem:** Need to review logs after power loss
```bash
# Logs are intentionally volatile
# For critical systems, consider:
# - Disabling volatile journald
# - Using remote syslog
# - Setting up log forwarding
```

## 🔐 Security Considerations

### Included Security Features
- Services run as non-root user
- PolicyKit integration for Moonraker
- Nginx reverse proxy configuration
- Firewall-friendly setup

### Additional Recommendations

1. **Change default passwords**
2. **Use SSH keys instead of passwords**
3. **Enable UFW firewall:**
   ```bash
   sudo ufw allow 22/tcp  # SSH
   sudo ufw allow 80/tcp  # Mainsail
   sudo ufw enable
   ```
4. **Keep system updated:**
   ```bash
   sudo apt-get update && sudo apt-get upgrade
   ```
5. **Secure GitHub backup repo** (use private repository)

## 📚 Advanced Usage

### Custom Software Versions

To use specific software versions, edit `config.env`:

```bash
KALICO_BRANCH="master"          # Or specific commit/tag
MOONRAKER_BRANCH="v0.8.0"       # Or specific commit/tag
```

### Disable Components

To skip components:

```bash
INSTALL_HAPPY_HARE="false"
INSTALL_CROWSNEST="false"
```

### Custom Backup Schedule

Cron format (minute hour day month weekday):

```bash
BACKUP_CRON_SCHEDULE="0 */3 * * *"    # Every 3 hours
BACKUP_CRON_SCHEDULE="0 2 * * *"      # Daily at 2 AM
BACKUP_CRON_SCHEDULE="*/30 * * * *"   # Every 30 minutes
```

### Multiple Printers

To set up multiple printers:

1. Clone setup for each printer with different user
2. Adjust `KLIPPER_USER` in each config
3. Use different GitHub repos for backups

## 🤝 Contributing

Issues, suggestions, and improvements welcome!

## 📄 License

This setup system is provided as-is for the Klipper community.

## 🙏 Acknowledgments

- Klipper / Kalico teams
- Arksine (Moonraker)
- Mainsail crew
- moggieuk (Happy Hare)
- Cartographer3D team
- All contributors to the Klipper ecosystem

## 📞 Support

For issues with:
- **This setup system**: Check troubleshooting section
- **Klipper/Kalico**: https://www.klipper3d.org/
- **Moonraker**: https://moonraker.readthedocs.io/
- **Mainsail**: https://docs.mainsail.xyz/
- **Happy Hare**: https://github.com/moggieuk/Happy-Hare

---

**Made with ❤️ for the 3D printing community**
