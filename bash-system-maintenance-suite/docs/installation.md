# Installation Guide

This guide provides detailed instructions for installing the Bash System Maintenance Suite on your Linux system.

## Table of Contents

- [System Requirements](#system-requirements)
- [Installation Methods](#installation-methods)
- [Automated Installation](#automated-installation)
- [Manual Installation](#manual-installation)
- [Post-Installation Configuration](#post-installation-configuration)
- [Verification](#verification)
- [Troubleshooting](#troubleshooting)

## System Requirements

### Supported Operating Systems
- Ubuntu 18.04 LTS or later
- Debian 10 or later
- Fedora 30 or later
- CentOS/RHEL 8 or later
- Arch Linux
- Other Linux distributions with Bash 4.0+

### Minimum System Requirements
- **Processor**: Any modern CPU
- **Memory**: 512MB RAM (1GB recommended)
- **Disk Space**: 100MB for installation + backup storage space
- **Network**: Internet connection for updates and monitoring

### Required Dependencies
- Bash shell (version 4.0 or higher)
- Core utilities: `tar`, `grep`, `awk`, `find`, `sed`
- System utilities: `systemd` or `init` system
- Optional: `gzip`, `bzip2`, `xz` (for compression)
- Optional: `sendmail` or `postfix` (for email notifications)

## Installation Methods

There are two ways to install the Bash System Maintenance Suite:

1. **Automated Installation** (Recommended)
   - Uses the provided installation script
   - Handles all dependencies and permissions automatically
   - Creates proper directory structure and symlinks

2. **Manual Installation**
   - For advanced users or custom environments
   - Provides full control over installation process

## Automated Installation

### Step 1: Download the Suite

Clone the repository or download the source code:

```bash
# Using Git (recommended)
git clone https://github.com/your-org/bash-system-maintenance-suite.git
cd bash-system-maintenance-suite

# Or download and extract
wget https://github.com/your-org/bash-system-maintenance-suite/archive/main.tar.gz
tar -xzf main.tar.gz
cd bash-system-maintenance-suite-main
```

### Step 2: Run the Installation Script

Make the installation script executable and run it:

```bash
chmod +x install.sh

# Interactive installation (recommended)
sudo ./install.sh

# Non-interactive installation with defaults
sudo ./install.sh --non-interactive

# Preview installation without making changes
sudo ./install.sh --dry-run
```

### Step 3: Follow the Prompts

The interactive installation will ask you about:

- **Symbolic Links**: Create symlinks in `/usr/local/bin` for easy access
- **Logrotate Configuration**: Set up automatic log rotation
- **Cron Job Examples**: Create example cron job files
- **System User**: Create dedicated `maintenance` user (optional)

### Installation Locations

The installation script will place files in the following locations:

- **Program Files**: `/opt/bash-system-maintenance-suite/`
- **Configuration**: `/etc/bash-system-maintenance-suite/`
- **Logs**: `/var/log/maintenance-suite/`
- **Backups**: `/var/backups/maintenance-suite/`
- **Command Symlinks**: `/usr/local/bin/`

## Manual Installation

### Step 1: Create Directory Structure

```bash
sudo mkdir -p /opt/bash-system-maintenance-suite/{bin,lib,config,docs}
sudo mkdir -p /etc/bash-system-maintenance-suite
sudo mkdir -p /var/log/maintenance-suite
sudo mkdir -p /var/backups/maintenance-suite
```

### Step 2: Copy Files

```bash
# Copy library files
sudo cp lib/*.sh /opt/bash-system-maintenance-suite/lib/

# Copy script files
sudo cp bin/*.sh /opt/bash-system-maintenance-suite/bin/

# Copy configuration files
sudo cp config/*.conf /etc/bash-system-maintenance-suite/

# Copy documentation
sudo cp -r docs/* /opt/bash-system-maintenance-suite/docs/
```

### Step 3: Set Permissions

```bash
# Set executable permissions for scripts
sudo chmod +x /opt/bash-system-maintenance-suite/bin/*.sh

# Set proper file permissions
sudo chmod 644 /opt/bash-system-maintenance-suite/lib/*.sh
sudo chmod 644 /opt/bash-system-maintenance-suite/config/*.conf

# Set directory permissions
sudo chmod 755 /opt/bash-system-maintenance-suite
sudo chmod 755 /etc/bash-system-maintenance-suite
sudo chmod 750 /var/log/maintenance-suite
sudo chmod 750 /var/backups/maintenance-suite
```

### Step 4: Create Symlinks (Optional)

```bash
# Create command symlinks for easy access
sudo ln -sf /opt/bash-system-maintenance-suite/bin/maintenance_menu.sh /usr/local/bin/maintenance-suite
sudo ln -sf /opt/bash-system-maintenance-suite/bin/backup.sh /usr/local/bin/maintenance-backup
sudo ln -sf /opt/bash-system-maintenance-suite/bin/system_update.sh /usr/local/bin/maintenance-update
sudo ln -sf /opt/bash-system-maintenance-suite/bin/log_monitor.sh /usr/local/bin/maintenance-monitor
```

## Post-Installation Configuration

### Configure Backup Settings

Edit the backup configuration file:

```bash
sudo nano /etc/bash-system-maintenance-suite/backup.conf
```

Key settings to configure:
- `BACKUP_SOURCES`: Directories to back up
- `BACKUP_DESTINATION`: Where to store backups
- `COMPRESSION_TYPE`: gzip, bzip2, xz, or none
- `RETENTION_DAYS`: How long to keep backups

### Configure System Update Settings

Edit the system update configuration:

```bash
sudo nano /etc/bash-system-maintenance-suite/system.conf
```

Key settings to configure:
- `AUTO_APPROVE_UPDATES`: Automatically approve updates
- `AUTO_REBOOT`: Automatically reboot if needed
- `CLEANUP_ENABLED`: Clean up after updates

### Configure Log Monitoring

Edit the log monitoring configuration:

```bash
sudo nano /etc/bash-system-maintenance-suite/monitoring.conf
```

Key settings to configure:
- `MONITORING_ENABLED`: Enable/disable monitoring
- `SYSTEM_LOGS`: Log files to monitor
- `NOTIFICATION_EMAIL`: Email address for alerts

### Set Up Log Rotation (Optional)

Create logrotate configuration:

```bash
sudo tee /etc/logrotate.d/bash-system-maintenance-suite << 'EOF'
# Bash System Maintenance Suite log rotation
/var/log/maintenance-suite/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 640 root root
    postrotate
        # Reload any services that use these logs if needed
    endscript
}
EOF
```

## Verification

### Test the Installation

1. **Check if commands are available**:

```bash
which maintenance-suite
maintenance-suite --help
```

2. **Run the main menu**:

```bash
maintenance-suite
```

3. **Test individual modules**:

```bash
# Test backup module
maintenance-backup --help

# Test system update module
maintenance-update --help

# Test log monitoring module
maintenance-monitor --help
```

### Run Test Suite

Execute the built-in tests to verify functionality:

```bash
# Run all backup tests
./tests/test_backup.sh --all

# Run all system update tests
./tests/test_system.sh --all

# Run all log monitoring tests
./tests/test_monitoring --all
```

### Check System Status

Use the built-in status command to verify everything is working:

```bash
maintenance-suite --status
```

## Troubleshooting

### Common Installation Issues

#### Permission Denied Errors

```bash
# Ensure running as root
sudo ./install.sh

# Check file permissions
ls -la install.sh
```

#### Command Not Found After Installation

```bash
# Check if symlinks were created
ls -la /usr/local/bin/maintenance-*

# Update PATH if needed
echo 'export PATH=$PATH:/usr/local/bin' >> ~/.bashrc
source ~/.bashrc
```

#### Configuration File Not Found

```bash
# Check if configuration files exist
ls -la /etc/bash-system-maintenance-suite/

# Copy default configuration if missing
sudo cp config/*.conf /etc/bash-system-maintenance-suite/
```

#### Module Execution Failures

```bash
# Check script permissions
ls -la /opt/bash-system-maintenance-suite/bin/

# Ensure bash version is 4.0+
bash --version

# Check for missing dependencies
which tar grep awk find
```

### Log Files

Check these log files for debugging information:

- **Installation Log**: `/var/log/maintenance-suite/maintenance.log`
- **Backup Logs**: `/var/log/maintenance-suite/backup.log`
- **System Update Logs**: `/var/log/maintenance-suite/system-updates.log`
- **Alert Log**: `/var/log/maintenance-suite/alerts.log`

### Getting Help

If you encounter issues during installation:

1. Check the [troubleshooting guide](usage.md#troubleshooting)
2. Run the test suite to identify specific problems
3. Check log files for error messages
4. Visit the project GitHub repository for known issues
5. Create an issue with details about your environment

### Uninstallation

To completely remove the Bash System Maintenance Suite:

```bash
# Remove installation directory
sudo rm -rf /opt/bash-system-maintenance-suite

# Remove configuration
sudo rm -rf /etc/bash-system-maintenance-suite

# Remove log directory (be careful - this contains logs)
sudo rm -rf /var/log/maintenance-suite

# Remove command symlinks
sudo rm -f /usr/local/bin/maintenance-*

# Remove logrotate configuration
sudo rm -f /etc/logrotate.d/bash-system-maintenance-suite

# Note: Backup directory is preserved unless manually removed
# sudo rm -rf /var/backups/maintenance-suite
```

### Next Steps

After successful installation:

1. [Read the Usage Guide](usage.md) for detailed usage instructions
2. [Configure cron jobs](cron-examples.md) for automated maintenance
3. Test the suite with non-critical operations first
4. Set up monitoring and notifications
5. Create regular backup schedules

---

**Congratulations!** You have successfully installed the Bash System Maintenance Suite. Enjoy automated system maintenance!