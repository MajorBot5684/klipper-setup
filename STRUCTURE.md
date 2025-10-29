# Project Structure

Complete overview of the Klipper setup system file organization.

```
klipper-setup/
│
├── 📄 README.md                    # Main documentation
├── 📄 QUICKSTART.md                # Quick start guide
├── 📄 INSTALL.md                   # Detailed installation guide
├── 📄 CHANGELOG.md                 # Version history
│
├── ⚙️ config.env                   # Main configuration file
│
├── 🚀 install.sh                   # Main installation orchestrator
├── 🔄 restore.sh                   # Quick disaster recovery script
├── 🔧 make_executable.sh           # Makes all scripts executable
│
├── 📁 lib/
│   └── utils.sh                    # Shared utility functions
│       ├── Logging functions
│       ├── Error handling
│       ├── Service management
│       ├── Git operations
│       ├── File operations
│       └── System checks
│
├── 📁 scripts/
│   ├── preflight.sh                # Pre-installation checks
│   │   ├── User verification
│   │   ├── System requirements
│   │   ├── Dependency checks
│   │   └── Configuration validation
│   │
│   ├── install_software.sh         # Software installation
│   │   ├── System dependencies
│   │   ├── Kalico (Klipper)
│   │   ├── Moonraker
│   │   ├── Mainsail
│   │   ├── Happy Hare
│   │   ├── Cartographer
│   │   ├── Crowsnest
│   │   └── Service configuration
│   │
│   ├── harden_system.sh            # System hardening
│   │   ├── log2ram installation
│   │   ├── Volatile journald
│   │   ├── Swap disabling
│   │   ├── Filesystem optimization
│   │   ├── Boot optimization
│   │   └── Power management
│   │
│   └── git_backup.sh               # Git backup system
│       ├── Repository initialization
│       ├── GitHub remote setup
│       ├── Automatic backups
│       ├── Manual backup
│       ├── Restore functionality
│       └── Status monitoring
│
└── 📁 examples/
    └── printer.cfg.example         # Example printer configuration
        ├── MCU configuration
        ├── Stepper settings
        ├── Heater configuration
        ├── Cartographer setup
        └── Happy Hare integration
```

## 📦 Generated Files and Directories

After installation, additional files are created:

```
klipper-setup/
└── /var/log/klipper-setup/         # Setup logs
    ├── setup.log                    # Main installation log
    └── backup.log                   # Git backup log

/home/cantainer/
├── 📁 printer_data/                 # Main printer data directory
│   ├── config/                      # Configuration files
│   │   ├── .git/                    # Git repository
│   │   ├── .gitignore               # Git ignore rules
│   │   ├── README.md                # Config repo readme
│   │   ├── printer.cfg              # Main config (user creates)
│   │   ├── moonraker.conf           # Moonraker config (auto-created)
│   │   ├── crowsnest.conf           # Camera config (auto-created)
│   │   └── macros/                  # Custom macros directory
│   ├── logs/                        # Log files
│   │   ├── klippy.log               # Klipper log
│   │   └── moonraker.log            # Moonraker log
│   ├── gcodes/                      # G-code files
│   └── comms/                       # Communication sockets
│       └── klippy.sock              # Klipper socket
│
├── 📁 kalico/                       # Kalico (Klipper fork)
│   ├── klippy/                      # Python source
│   ├── klippy-env/                  # Virtual environment
│   └── scripts/                     # Utility scripts
│
├── 📁 moonraker/                    # Moonraker API server
│   ├── moonraker/                   # Python source
│   ├── moonraker-env/               # Virtual environment
│   └── scripts/                     # Utility scripts
│
├── 📁 mainsail/                     # Mainsail web interface
│   ├── index.html                   # Main page
│   ├── css/                         # Styles
│   └── js/                          # JavaScript
│
├── 📁 Happy-Hare/                   # MMU software (if installed)
│   ├── install.sh                   # MMU installer
│   ├── extras/                      # Klipper extensions
│   └── config/                      # MMU configs
│
├── 📁 cartographer-klipper/         # Cartographer probe (if installed)
│   └── cartographer.py              # Probe module
│
└── 📁 crowsnest/                    # Camera streaming (if installed)
    ├── crowsnest                    # Main executable
    └── tools/                       # Utility tools
```

## 🔧 System Files Modified/Created

```
/etc/
├── systemd/system/
│   ├── klipper.service              # Klipper systemd service
│   ├── moonraker.service            # Moonraker systemd service
│   └── crowsnest.service            # Crowsnest service (if installed)
│
├── nginx/
│   └── sites-available/
│       └── mainsail                 # Nginx config for Mainsail
│
├── log2ram.conf                     # log2ram config (if enabled)
├── systemd/journald.conf            # journald config (if hardened)
├── fstab                            # Filesystem table (if optimized)
└── crontab                          # Cron jobs (for backups)

/usr/local/bin/
└── klipper-config-backup            # Backup script (auto-created)
```

## 📊 File Sizes (Approximate)

| Component | Size |
|-----------|------|
| Setup Scripts | ~200 KB |
| Kalico Installation | ~50 MB |
| Moonraker Installation | ~30 MB |
| Mainsail Installation | ~5 MB |
| Happy Hare | ~10 MB |
| Cartographer | ~1 MB |
| Crowsnest | ~20 MB |
| **Total** | **~120 MB** |

## 🔐 File Permissions

After installation:

```bash
# Scripts
-rwxr-xr-x  install.sh
-rwxr-xr-x  restore.sh
-rwxr-xr-x  scripts/*.sh
-rwxr-xr-x  lib/utils.sh

# Configuration
-rw-r--r--  config.env
-rw-r--r--  README.md
-rw-r--r--  QUICKSTART.md

# Generated files
-rwxr-xr-x  /usr/local/bin/klipper-config-backup
drwxr-xr-x  ~/printer_data/
drwxr-xr-x  ~/printer_data/config/
```

## 🗂️ Configuration Files Hierarchy

```
config.env (Master Configuration)
    ├── User settings
    │   ├── KLIPPER_USER
    │   └── Directory paths
    │
    ├── Installation options
    │   ├── INSTALL_* flags
    │   └── Repository URLs
    │
    ├── Git backup settings
    │   ├── ENABLE_GIT_BACKUP
    │   ├── GITHUB_BACKUP_REPO
    │   └── Backup schedule
    │
    └── System hardening settings
        ├── ENABLE_LOG2RAM
        ├── ENABLE_VOLATILE_JOURNAL
        ├── DISABLE_SWAP
        └── Optimization flags
```

## 📝 Script Dependencies

```
install.sh (Main Orchestrator)
    │
    ├── config.env
    ├── lib/utils.sh
    │
    ├── scripts/preflight.sh
    │   ├── config.env
    │   └── lib/utils.sh
    │
    ├── scripts/install_software.sh
    │   ├── config.env
    │   └── lib/utils.sh
    │
    ├── scripts/harden_system.sh
    │   ├── config.env
    │   └── lib/utils.sh
    │
    └── scripts/git_backup.sh
        ├── config.env
        └── lib/utils.sh
```

## 🔄 Execution Flow

```
1. User runs: ./install.sh
   ↓
2. Load config.env and lib/utils.sh
   ↓
3. Show welcome and installation plan
   ↓
4. User confirmation
   ↓
5. Backup existing installation (if any)
   ↓
6. Run preflight.sh
   ├── Check user
   ├── Check sudo
   ├── Check internet
   ├── Check disk space
   ├── Check dependencies
   └── Validate configuration
   ↓
7. Run install_software.sh
   ├── Install system dependencies
   ├── Install Kalico
   ├── Install Moonraker
   ├── Install Mainsail
   ├── Install Happy Hare
   ├── Install Cartographer
   └── Install Crowsnest
   ↓
8. Run harden_system.sh
   ├── Install log2ram
   ├── Configure journald
   ├── Disable swap
   ├── Optimize filesystem
   └── Configure power management
   ↓
9. Run git_backup.sh setup
   ├── Initialize git repo
   ├── Setup GitHub remote
   ├── Create initial backup
   └── Setup cron job
   ↓
10. Configure and start services
    ↓
11. Verify installation
    ↓
12. Show completion summary
```

## 📚 Documentation Files

| File | Purpose | Audience |
|------|---------|----------|
| README.md | Complete reference documentation | All users |
| QUICKSTART.md | Fast setup guide | New users |
| INSTALL.md | Detailed installation steps | Installing users |
| CHANGELOG.md | Version history | All users |
| examples/printer.cfg.example | Configuration reference | Advanced users |

## 🎯 Key Features by File

### install.sh
- Orchestrates entire installation
- User-friendly interface
- Progress indicators
- Error handling
- Verification checks

### scripts/preflight.sh
- System validation
- Requirements checking
- Configuration validation
- Existing installation detection

### scripts/install_software.sh
- Dependency management
- Software compilation
- Service creation
- Virtual environment setup

### scripts/harden_system.sh
- Flash storage protection
- Performance optimization
- Power-loss resilience
- System security

### scripts/git_backup.sh
- Automatic backups
- GitHub integration
- Restore functionality
- Backup monitoring

### lib/utils.sh
- 50+ utility functions
- Logging system
- Error handling
- Service management
- File operations
- Git operations

---

**Total Lines of Code: ~4,000+**  
**Total Documentation: ~5,000+ words**  
**Languages: Bash, Markdown**
