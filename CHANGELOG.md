# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2024-10-30

### Initial Release

#### Software Installation
- ✅ Automated Kalico (Klipper fork) installation
- ✅ Moonraker API server setup with PolicyKit
- ✅ Mainsail web interface (Happy Hare fork) with nginx configuration
- ✅ Happy Hare MMU software integration
- ✅ Cartographer probe support
- ✅ Crowsnest camera streaming
- ✅ Complete dependency management
- ✅ Systemd service configuration

#### System Hardening
- ✅ log2ram installation and configuration
- ✅ Volatile journald (RAM-only logging)
- ✅ Swap disabling for flash longevity
- ✅ Filesystem optimizations (noatime, reduced commits)
- ✅ Boot optimizations
- ✅ Service optimization (reduced writes)
- ✅ Power management configuration

#### Git Backup System
- ✅ Automatic git repository initialization
- ✅ Scheduled cron backups (configurable)
- ✅ GitHub remote integration
- ✅ Manual backup command
- ✅ Restore from any commit
- ✅ Automatic .gitignore generation
- ✅ Status and monitoring

#### Safety & Reliability
- ✅ Comprehensive pre-flight checks
- ✅ System requirements validation
- ✅ Automatic backup before installation
- ✅ Idempotent scripts (safe to re-run)
- ✅ Detailed logging
- ✅ Error handling with graceful failures
- ✅ Progress indicators
- ✅ User confirmation prompts

#### Configuration
- ✅ Centralized config.env file
- ✅ Modular component selection
- ✅ Customizable paths and settings
- ✅ GitHub integration options
- ✅ Backup scheduling
- ✅ System hardening toggles

#### Documentation
- ✅ Comprehensive README.md
- ✅ Quick start guide (QUICKSTART.md)
- ✅ Example configurations
- ✅ Troubleshooting guide
- ✅ Inline code comments
- ✅ Usage examples

#### Scripts & Tools
- ✅ Main installation orchestrator
- ✅ Pre-flight checks script
- ✅ Software installation script
- ✅ System hardening script
- ✅ Git backup management script
- ✅ Quick restore script
- ✅ Utility functions library

#### Features
- ✅ Step-by-step installation with progress
- ✅ Automatic service configuration
- ✅ Permission management
- ✅ Group membership configuration
- ✅ Network configuration
- ✅ Log rotation configuration
- ✅ Verification and validation

### Tested On
- Raspberry Pi OS (Bookworm)
- Raspberry Pi 4 Model B (4GB/8GB)
- NVMe SSD boot
- MainsailOS base

### Known Limitations
- Happy Hare requires manual configuration post-install
- GitHub push requires authentication setup (SSH keys or credentials)
- Some hardening features require reboot
- CAN bus MCU detection not automated

### Future Enhancements
- [ ] Automated MCU detection and configuration
- [ ] Web-based configuration UI
- [ ] Remote backup options (S3, etc.)
- [ ] Health monitoring dashboard
- [ ] Automated updates
- [ ] Multi-printer support in single install
- [ ] Configuration templates library
- [ ] Automated calibration scripts
- [ ] Performance benchmarking
- [ ] Email notifications for backups

---

## Version Naming

- **Major version (X.0.0)**: Breaking changes, major new features
- **Minor version (0.X.0)**: New features, non-breaking changes
- **Patch version (0.0.X)**: Bug fixes, documentation updates

---

## Contributing

Found a bug or have a feature request? Please open an issue!

Want to contribute? Pull requests welcome!

---

## Credits

Developed for the Klipper community with ❤️

Special thanks to:
- Klipper team
- Kalico crew
- Arksine (Moonraker)
- Mainsail crew
- moggieuk (Happy Hare)
- Cartographer3D team
- All beta testers and contributors
