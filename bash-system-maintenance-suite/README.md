# Bash System Maintenance Suite

A comprehensive collection of Linux shell scripts designed to automate essential system administration tasks. The project provides automated backup, system updates, log monitoring, and maintenance scheduling through an intuitive, menu-driven interface.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Bash Version](https://img.shields.io/badge/bash-4.0%2B-blue.svg)](https://www.gnu.org/software/bash/)
[![Linux](https://img.shields.io/badge/platform-Linux-lightgrey.svg)](https://www.linux.org/)

## 🚀 Features

### 📦 Automated Backup
- **Full and incremental backups** with customizable compression
- **Multiple compression formats**: gzip, bzip2, xz
- **Backup verification** and integrity checking
- **Configurable retention policies** and automatic cleanup
- **Local and remote storage** support
- **Optional encryption** for sensitive data

### 🔄 System Updates
- **Multi-package manager support** (apt, dnf, yum, pacman, zypper)
- **Security updates prioritization**
- **Automated cleanup** of old packages and cache
- **Pre-update backup** and rollback capabilities
- **Update scheduling** and auto-approval options
- **Comprehensive logging** and reporting

### 🔍 Log Monitoring
- **Real-time log monitoring** with configurable patterns
- **Security event detection** and alerting
- **Performance anomaly identification**
- **Multiple alert channels** (email, desktop, custom scripts)
- **Rate limiting** and duplicate suppression
- **Historical trend analysis**

### 🎯 Unified Interface
- **Interactive command-line menu** system
- **Real-time system status** display
- **Progress indicators** and error handling
- **Help system** and documentation access
- **Configuration management** interface

## 📋 System Requirements

- **Operating System**: Linux (Ubuntu 18.04+, Debian 10+, Fedora 30+, CentOS/RHEL 8+, Arch Linux)
- **Bash Shell**: Version 4.0 or higher
- **Memory**: 512MB RAM (1GB recommended)
- **Disk Space**: 100MB for installation + backup storage
- **Network**: Internet connection for updates and monitoring

### Required Dependencies
- Core utilities: `tar`, `grep`, `awk`, `find`, `sed`
- Compression tools: `gzip`, `bzip2`, `xz` (optional)
- System utilities: `systemd` or `init` system
- Email notifications: `sendmail` or `postfix` (optional)

## 🛠️ Quick Start

### Installation

```bash
# Clone the repository
git clone https://github.com/your-org/bash-system-maintenance-suite.git
cd bash-system-maintenance-suite

# Run the installation script
sudo ./install.sh

# Launch the main interface
maintenance-suite
```

### Basic Usage

```bash
# Launch interactive menu
maintenance-suite

# Quick backup
maintenance-backup --full

# Security updates only
maintenance-update --security

# Start log monitoring
maintenance-monitor --daemon

# Show system status
maintenance-suite --status
```

## 📖 Documentation

- **[Installation Guide](docs/installation.md)** - Detailed installation instructions
- **[Usage Guide](docs/usage.md)** - Comprehensive usage documentation
- **[Cron Examples](docs/cron-examples.md)** - Automation and scheduling examples
- **[Configuration](#configuration)** - Configuration options and customization

## 🏗️ Project Structure

```
bash-system-maintenance-suite/
├── README.md                    # Main project documentation
├── LICENSE                      # MIT License
├── CHANGELOG.md                 # Version history and updates
├── install.sh                   # Installation script
├── bin/                         # Executable scripts
│   ├── backup.sh               # Backup automation module
│   ├── system_update.sh        # System update and cleanup
│   ├── log_monitor.sh          # Log monitoring and alerts
│   └── maintenance_menu.sh     # Main interface menu
├── config/                      # Configuration files
│   ├── backup.conf             # Backup settings and preferences
│   ├── system.conf             # System update configuration
│   └── monitoring.conf         # Log monitoring rules
├── lib/                         # Shared library functions
│   ├── common.sh               # Utility functions
│   ├── logger.sh               # Logging functionality
│   └── ui.sh                   # User interface helpers
├── docs/                        # Documentation
│   ├── installation.md         # Setup and installation guide
│   ├── usage.md                # Usage instructions
│   └── cron-examples.md        # Scheduling examples
└── tests/                       # Test scripts
    ├── test_backup.sh          # Backup functionality tests
    ├── test_system.sh          # System update tests
    └── test_monitoring.sh      # Log monitoring tests
```

## Configuration

### Backup Configuration

Edit `/etc/bash-system-maintenance-suite/backup.conf`:

```bash
# Directories to back up
BACKUP_SOURCES="/etc,/home,/var/www,/opt"

# Backup destination
BACKUP_DESTINATION="/var/backups/maintenance-suite"

# Compression settings
COMPRESSION_TYPE=gzip
COMPRESSION_LEVEL=6

# Retention policy
RETENTION_DAYS=30

# Encryption (optional)
ENCRYPTION_ENABLED=false
```

### System Update Configuration

Edit `/etc/bash-system-maintenance-suite/system.conf`:

```bash
# Update settings
AUTO_APPROVE_UPDATES=false
AUTO_REBOOT=false
BACKUP_BEFORE_UPDATE=true

# Update types
UPDATES_SECURITY=true
UPDATES_STANDARD=true
UPDATES_KERNEL=true

# Cleanup settings
CLEANUP_ENABLED=true
CLEANUP_PACKAGE_CACHE=true
```

### Log Monitoring Configuration

Edit `/etc/bash-system-maintenance-suite/monitoring.conf`:

```bash
# Monitoring settings
MONITORING_ENABLED=true
CHECK_INTERVAL=300

# Log files to monitor
SYSTEM_LOGS="/var/log/syslog,/var/log/messages"
AUTH_LOGS="/var/log/auth.log,/var/log/secure"

# Alert patterns
SECURITY_PATTERNS="Failed password,Invalid user,authentication failure"
ERROR_PATTERNS="error|warning|critical|fatal"

# Notification settings
ALERTS_ENABLED=true
NOTIFICATION_EMAIL="admin@example.com"
```

## 🚀 Usage Examples

### Interactive Mode

```bash
# Launch main interface
maintenance-suite

# Navigate menu options:
# 1 - System Status Overview
# 2 - Backup Operations
# 3 - System Updates
# 4 - Log Monitoring
# 5 - Quick Actions
# 6 - Configuration Management
# 7 - Help and Documentation
```

### Command Line Interface

#### Backup Operations

```bash
# Perform full backup
maintenance-backup --full

# Perform incremental backup
maintenance-backup --incremental

# Verify backup integrity
maintenance-backup --verify /path/to/backup.tar.gz

# Clean old backups
maintenance-backup --cleanup

# Show backup status
maintenance-backup --status
```

#### System Updates

```bash
# Install security updates only
maintenance-update --security

# Install all updates
maintenance-update --all

# Perform system cleanup
maintenance-update --cleanup

# Check for updates without installing
maintenance-update --check

# Show update status
maintenance-update --status
```

#### Log Monitoring

```bash
# Start monitoring daemon
maintenance-monitor --daemon

# Perform one-time analysis
maintenance-monitor --analyze

# Monitor specific log file
maintenance-monitor --file /var/log/auth.log

# Show monitoring status
maintenance-monitor --status

# Test alert system
maintenance-monitor --test-alerts

# Stop monitoring daemon
maintenance-monitor --stop
```

## ⏰ Automation with Cron

### Daily Maintenance Schedule

```bash
# Edit crontab
sudo crontab -e

# Add daily tasks:
# 0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1
# 0 3 * * 1-5 /usr/local/bin/maintenance-update --security >/dev/null 2>&1
# @reboot /usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1
```

### Weekly Maintenance

```bash
# Sunday maintenance:
# 0 2 * * 0 /usr/local/bin/maintenance-update --all >/dev/null 2>&1
# 0 5 * * 0 tar -czf /var/backups/config-backup-$(date +\%Y\%m\%d).tar.gz /etc/bash-system-maintenance-suite/
```

For more cron examples, see the [Cron Examples Guide](docs/cron-examples.md).

## 🧪 Testing

The suite includes comprehensive test scripts:

```bash
# Run all backup tests
./tests/test_backup.sh --all

# Run all system update tests
./tests/test_system.sh --all

# Run all log monitoring tests
./tests/test_monitoring.sh --all

# Run specific test categories
./tests/test_backup.sh --unit
./tests/test_system.sh --safety
./tests/test_monitoring.sh --patterns
```

## 📊 Monitoring and Logging

### Log Files

All maintenance activities are logged to `/var/log/maintenance-suite/`:

- `maintenance.log` - General maintenance activities
- `backup.log` - Backup operations and results
- `system-updates.log` - System update activities
- `alerts.log` - Monitoring alerts and notifications

### System Status

View current system status:

```bash
# Interactive status view
maintenance-suite --status

# Generate status report
maintenance-suite
# Quick Actions -> Generate Status Report
```

### Alert System

The monitoring system can send alerts via:

- **Email notifications** with customizable severity levels
- **Desktop notifications** (when GUI is available)
- **Custom alert scripts** for integration with monitoring systems
- **Log file alerts** for persistent recording

## 🔒 Security Considerations

- **Input validation** and path traversal prevention
- **Privilege escalation controls** and audit logging
- **Secure credential handling** for backup encryption
- **Configuration file validation** and error handling
- **Rollback capabilities** for failed operations
- **Network security** for remote backup operations

## 🛠️ Troubleshooting

### Common Issues

1. **Permission Denied**: Run with `sudo` for most operations
2. **Command Not Found**: Ensure installation completed successfully
3. **Configuration Errors**: Validate configuration files
4. **Module Execution Failures**: Check dependencies and logs

### Debug Information

```bash
# Check installation
which maintenance-suite
maintenance-suite --help

# Check logs
tail -f /var/log/maintenance-suite/maintenance.log

# Run tests
./tests/test_backup.sh --all
```

### Getting Help

1. Check [troubleshooting guide](docs/usage.md#troubleshooting)
2. Run test suite to identify problems
3. Review log files for error messages
4. Visit the project GitHub repository

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues, feature requests, or pull requests.

### Development Setup

```bash
# Clone repository
git clone https://github.com/your-org/bash-system-maintenance-suite.git
cd bash-system-maintenance-suite

# Run tests
./tests/test_backup.sh --all
./tests/test_system.sh --all
./tests/test_monitoring.sh --all

# Test installation
sudo ./install.sh --dry-run
```

### Coding Standards

- Use Bash 4.0+ features where appropriate
- Follow existing code style and conventions
- Include comprehensive error handling
- Add tests for new functionality
- Update documentation for changes

## 📋 Roadmap

### Version 1.1 (Planned)
- [ ] Web-based monitoring dashboard
- [ ] Integration with external monitoring systems (Nagios, Zabbix)
- [ ] Advanced backup encryption options
- [ ] Multi-server management capabilities
- [ ] Performance metrics collection

### Version 1.2 (Future)
- [ ] Mobile companion app
- [ ] Cloud storage integration (AWS S3, Google Cloud)
- [ ] Machine learning for anomaly detection
- [ ] Automated disaster recovery
- [ ] Container and virtualization support

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Inspired by various system administration best practices
- Built with standard Linux/Unix tools and utilities
- Community feedback and contributions welcome
- Documentation structure based on open source best practices

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/your-org/bash-system-maintenance-suite/issues)
- **Documentation**: [Project Wiki](https://github.com/your-org/bash-system-maintenance-suite/wiki)
- **Discussions**: [GitHub Discussions](https://github.com/your-org/bash-system-maintenance-suite/discussions)

---

**Bash System Maintenance Suite** - Streamlining Linux system maintenance, one script at a time. 🐧✨