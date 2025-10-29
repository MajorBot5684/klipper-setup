# QUICKSTART GUIDE

Get your Klipper printer up and running in minutes!

## ⚡ 5-Minute Setup

### 1. Download (1 min)

```bash
cd ~
git clone <your-repo-url> klipper-setup
cd klipper-setup
chmod +x install.sh restore.sh
```

### 2. Configure (1 min)

Edit `config.env`:

```bash
nano config.env
```

**Minimal changes needed:**
- Set `KLIPPER_USER` to your username (default: `cantainer`)
- Optionally set `GITHUB_BACKUP_REPO` for backup (e.g., `yourusername/printer-backup`)

**Save and exit:** Ctrl+X, Y, Enter

### 3. Install (15-30 min)

```bash
./install.sh
```

**Grab a coffee!** ☕ This takes 15-30 minutes.

### 4. Configure Printer (2 min)

```bash
nano ~/printer_data/config/printer.cfg
```

Add your printer configuration, then restart:

```bash
sudo systemctl restart klipper moonraker
```

### 5. Done! 🎉

Access Mainsail:
- http://mainsailos.local
- http://[your-pi-ip]

## 🔧 Common Configurations

### Minimal Config (Kalico + Moonraker + Mainsail only)

In `config.env`:
```bash
INSTALL_KALICO="true"
INSTALL_MOONRAKER="true"
INSTALL_MAINSAIL="true"
INSTALL_HAPPY_HARE="false"
INSTALL_CARTOGRAPHER="false"
INSTALL_CROWSNEST="false"
```

### Full Setup (Everything)

In `config.env`:
```bash
INSTALL_KALICO="true"
INSTALL_MOONRAKER="true"
INSTALL_MAINSAIL="true"          # Happy Hare fork with MMU support
INSTALL_HAPPY_HARE="true"
INSTALL_CARTOGRAPHER="true"
INSTALL_CROWSNEST="true"
```

### Without System Hardening

In `config.env`:
```bash
ENABLE_LOG2RAM="false"
ENABLE_VOLATILE_JOURNAL="false"
DISABLE_SWAP="false"
ENABLE_FS_OPTIMIZATIONS="false"
```

## 🚨 Disaster Recovery

### Fresh Install + Restore from GitHub

```bash
cd ~
git clone <your-repo-url> klipper-setup
cd klipper-setup
chmod +x restore.sh
./restore.sh
```

Enter your GitHub backup repo when prompted.

**Time:** 15-30 minutes (automatic)

## 📋 Essential Commands

### Check Status
```bash
sudo systemctl status klipper moonraker
```

### View Logs
```bash
tail -f ~/printer_data/logs/klippy.log
```

### Restart Services
```bash
sudo systemctl restart klipper moonraker
```

### Manual Backup
```bash
./scripts/git_backup.sh backup "Your message here"
```

### Update Software
Use Mainsail's update manager (recommended), or:
```bash
cd ~/kalico && git pull
cd ~/moonraker && git pull
sudo systemctl restart klipper moonraker
```

## ⚙️ Configuration Examples

### GitHub Backup Setup

1. Create a private GitHub repository
2. Generate a personal access token (Settings → Developer settings → Personal access tokens)
3. Configure git credentials:

```bash
git config --global credential.helper store
cd ~/printer_data/config
git push
# Enter username and token when prompted
```

Or use SSH keys:
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
cat ~/.ssh/id_ed25519.pub  # Add this to GitHub
```

### Custom Backup Schedule

In `config.env`:

```bash
# Every 3 hours
BACKUP_CRON_SCHEDULE="0 */3 * * *"

# Daily at 2 AM
BACKUP_CRON_SCHEDULE="0 2 * * *"

# Every hour
BACKUP_CRON_SCHEDULE="0 * * * *"
```

## 🐛 Quick Troubleshooting

### Problem: Can't access Mainsail

**Solution:**
```bash
sudo systemctl status nginx
sudo systemctl restart nginx
# Try IP address: hostname -I
```

### Problem: Klipper won't start

**Solution:**
```bash
journalctl -u klipper -n 50
# Check for errors in printer.cfg
nano ~/printer_data/config/printer.cfg
```

### Problem: Out of space

**Solution:**
```bash
df -h  # Check space
sudo apt-get clean
sudo apt-get autoremove
```

### Problem: Git push fails

**Solution:**
```bash
cd ~/printer_data/config
git remote -v  # Verify remote
git ls-remote origin  # Test connection
# Setup credentials (see Configuration Examples above)
```

## 📞 Getting Help

1. Check `/var/log/klipper-setup/setup.log`
2. Run: `./install.sh --verify`
3. Check service logs: `journalctl -u klipper -n 50`
4. See main README.md for detailed troubleshooting

## 🎯 Next Steps

After basic setup:

1. **Configure printer.cfg**
   - MCU serial connection
   - Stepper configuration
   - Heater configuration
   - Probe configuration

2. **Setup Happy Hare (if MMU)**
   ```bash
   cd ~/Happy-Hare
   ./install.sh
   ```

3. **Configure camera (if installed)**
   - Edit `~/printer_data/config/crowsnest.conf`
   - Set camera device

4. **Calibrate printer**
   - PID tuning
   - Bed leveling
   - Z offset
   - Pressure advance

5. **Test print!** 🎉

## 💡 Pro Tips

1. **Always backup before major changes**
   ```bash
   ./scripts/git_backup.sh backup "Before XYZ change"
   ```

2. **Use Mainsail's update manager** for software updates

3. **Reboot after system hardening** for full effect

4. **Check backup status regularly**
   ```bash
   ./scripts/git_backup.sh status
   ```

5. **Keep a spare SD card** with fresh install

---

**Need more help?** See README.md for comprehensive documentation!
