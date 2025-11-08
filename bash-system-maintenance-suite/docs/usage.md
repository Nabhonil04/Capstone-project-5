# Usage Guide

This comprehensive guide covers how to use the Bash System Maintenance Suite for automated system maintenance tasks.

## Table of Contents

- [Getting Started](#getting-started)
- [Main Interface](#main-interface)
- [Backup Operations](#backup-operations)
- [System Updates](#system-updates)
- [Log Monitoring](#log-monitoring)
- [Configuration](#configuration)
- [Command Line Interface](#command-line-interface)
- [Automation and Scheduling](#automation-and-scheduling)
- [Best Practices](#best-practices)
- [Troubleshooting](#troubleshooting)

## Getting Started

### Launching the Suite

There are several ways to start the Bash System Maintenance Suite:

```bash
# Main interactive interface (recommended)
maintenance-suite

# Or using full path
/opt/bash-system-maintenance-suite/bin/maintenance_menu.sh
```

### First Time Setup

When you first launch the suite, you'll see the main menu with the following options:

1. **System Status Overview** - View current system health and status
2. **Backup Operations** - Manage backup tasks
3. **System Updates** - Handle package updates and cleanup
4. **Log Monitoring** - Configure log monitoring and alerts
5. **Quick Actions** - Common maintenance tasks
6. **Configuration Management** - Edit settings
7. **Help and Documentation** - Access help resources

### Main Interface Navigation

The interface uses a number-based menu system:

- **Numbers (1-9)**: Select menu options
- **0**: Go back to previous menu
- **q**: Quit the application
- **Enter**: Confirm selections or inputs

## Main Interface

### System Status Overview

The System Status Overview provides a comprehensive view of your system:

```bash
# Launch main interface and select option 1
maintenance-suite
# Select: 1 (System Status Overview)
```

**Information displayed:**
- System information (hostname, distribution, kernel)
- Resource usage (memory, disk space, load average)
- Network connectivity status
- Module status (monitoring daemon, recent updates, backups)

### Quick Actions Menu

The Quick Actions menu provides access to common maintenance tasks:

- **Quick System Backup**: Perform immediate backup
- **Security Updates Only**: Install just security updates
- **Start Log Monitoring**: Enable log monitoring daemon
- **System Cleanup**: Remove temporary files and old packages
- **Check System Health**: Run health check diagnostics
- **Generate Status Report**: Create comprehensive status report

## Backup Operations

### Accessing Backup Module

```bash
# From main menu, select option 2
# Or launch directly:
maintenance-backup

# Or run full backup immediately:
maintenance-backup --full
```

### Backup Types

#### Full Backup
Creates a complete backup of all specified directories:

```bash
# Interactive mode
maintenance-backup
# Select: 1 (Full Backup)

# Command line
maintenance-backup --full
```

#### Incremental Backup
Backs up only files changed since last backup:

```bash
# Interactive mode
maintenance-backup
# Select: 2 (Incremental Backup)

# Command line
maintenance-backup --incremental
```

#### Backup Verification
Verify the integrity of existing backup files:

```bash
# Interactive mode
maintenance-backup
# Select: 3 (Verify Backup)
# Enter backup file path: /var/backups/maintenance-suite/backup.tar.gz

# Command line
maintenance-backup --verify /path/to/backup.tar.gz
```

### Backup Configuration

Edit backup settings:

```bash
# From main menu: Configuration Management -> Edit Backup Configuration
# Or edit directly:
sudo nano /etc/bash-system-maintenance-suite/backup.conf
```

**Key Configuration Options:**

```bash
# Directories to back up
BACKUP_SOURCES="/etc,/home,/var/www,/opt"

# Backup destination
BACKUP_DESTINATION="/var/backups/maintenance-suite"

# Compression type (gzip, bzip2, xz, none)
COMPRESSION_TYPE=gzip

# Retention period
RETENTION_DAYS=30

# Enable encryption
ENCRYPTION_ENABLED=false
```

### Backup Status and History

View backup status and history:

```bash
# Interactive mode
maintenance-backup
# Select: 5 (Backup Status)
```

This shows:
- Current backup configuration
- Recent backup files with sizes and timestamps
- Total disk usage of backups
- Retention policy status

### Backup Best Practices

1. **Regular Schedule**: Set up automatic daily or weekly backups
2. **Test Restores**: Periodically test restoring from backups
3. **Off-site Storage**: Store backups in multiple locations
4. **Encryption**: Enable encryption for sensitive data
5. **Monitor Space**: Keep an eye on backup storage usage

## System Updates

### Accessing System Update Module

```bash
# From main menu, select option 3
# Or launch directly:
maintenance-update

# Or check for updates only:
maintenance-update --check
```

### Update Types

#### All Updates
Install all available updates:

```bash
# Interactive mode
maintenance-update
# Select: 2 (Install All Updates)

# Command line
maintenance-update --all
```

#### Security Updates Only
Install only critical security updates:

```bash
# Interactive mode
maintenance-update
# Select: 2 (Install Security Updates Only)

# Command line
maintenance-update --security
```

#### System Cleanup
Remove old packages and clear caches:

```bash
# Interactive mode
maintenance-update
# Select: 4 (System Cleanup)

# Command line
maintenance-update --cleanup
```

### Update Safety Features

The system update module includes several safety features:

1. **Pre-update Backup**: Creates backup before major updates
2. **Network Verification**: Ensures network connectivity
3. **Disk Space Check**: Verifies sufficient space for updates
4. **Confirmation Prompts**: Asks for approval before proceeding
5. **Rollback Capability**: Can revert failed updates (when configured)

### Update Configuration

Edit system update settings:

```bash
# From main menu: Configuration Management -> Edit System Update Configuration
# Or edit directly:
sudo nano /etc/bash-system-maintenance-suite/system.conf
```

**Key Configuration Options:**

```bash
# Auto-approve updates (be careful with this!)
AUTO_APPROVE_UPDATES=false

# Automatic reboot after kernel updates
AUTO_REBOOT=false

# Enable backup before updates
BACKUP_BEFORE_UPDATE=true

# Package exclusions
EXCLUDE_PACKAGES=""

# Cleanup settings
CLEANUP_ENABLED=true
CLEANUP_PACKAGE_CACHE=true
```

### Update Status

Check current update status:

```bash
# Interactive mode
maintenance-update
# Select: 5 (Update Status)

# Command line
maintenance-update --status
```

This displays:
- Current system information
- Available updates count
- Last update timestamp
- Configuration settings

## Log Monitoring

### Accessing Log Monitor Module

```bash
# From main menu, select option 4
# Or launch directly:
maintenance-monitor
```

### Monitoring Modes

#### Daemon Mode
Start continuous monitoring in the background:

```bash
# Interactive mode
maintenance-monitor
# Select: 1 (Start Monitoring Daemon)

# Command line
maintenance-monitor --daemon
```

#### One-time Analysis
Perform immediate log analysis:

```bash
# Interactive mode
maintenance-monitor
# Select: 2 (Run One-time Analysis)

# Command line
maintenance-monitor --analyze
```

#### Monitor Specific File
Monitor a specific log file:

```bash
# Command line
maintenance-monitor --file /var/log/auth.log
```

### Alert System

The log monitoring system can send alerts for:

#### Security Events
- Failed login attempts
- Privilege escalation attempts
- Sudo usage
- Authentication failures

#### System Errors
- Kernel panics
- Service failures
- Application errors
- Disk space issues

#### Performance Issues
- High memory usage
- High CPU load
- Network connectivity problems

### Alert Configuration

Edit monitoring settings:

```bash
# From main menu: Configuration Management -> Edit Log Monitoring Configuration
# Or edit directly:
sudo nano /etc/bash-system-maintenance-suite/monitoring.conf
```

**Key Configuration Options:**

```bash
# Enable monitoring
MONITORING_ENABLED=true

# Check interval (seconds)
CHECK_INTERVAL=300

# Security patterns
SECURITY_PATTERNS="Failed password,Invalid user,authentication failure"

# Alert severity levels
ALERT_SEVERITY_LEVELS=warning,error,critical

# Email notifications
EMAIL_ALERTS_ENABLED=true
NOTIFICATION_EMAIL="admin@example.com"

# Rate limiting
MAX_ALERTS_PER_HOUR=50
ALERT_COOLDOWN=300
```

### Monitoring Status

View current monitoring status:

```bash
# Interactive mode
maintenance-monitor
# Select: 4 (Monitor Status)
```

This shows:
- Whether monitoring daemon is running
- Configuration settings
- Monitored log files
- Recent alerts

### Test Alert System

Test the alert system to ensure notifications work:

```bash
# Interactive mode
maintenance-monitor
# Select: 5 (Test Alert System)

# Command line
maintenance-monitor --test-alerts
```

## Configuration

### Configuration Management

Access configuration from the main menu:

```bash
maintenance-suite
# Select: 6 (Configuration Management)
```

#### Edit Configuration Files

1. **Backup Configuration** (`/etc/bash-system-maintenance-suite/backup.conf`)
2. **System Update Configuration** (`/etc/bash-system-maintenance-suite/system.conf`)
3. **Log Monitoring Configuration** (`/etc/bash-system-maintenance-suite/monitoring.conf`)

#### Configuration Validation

Test configuration files for validity:

```bash
# Interactive mode
maintenance-suite
# Configuration Management -> Validate Configuration Files
```

#### Backup and Restore Configuration

Save current configuration or restore from backup:

```bash
# Interactive mode
maintenance-suite
# Configuration Management -> Backup Configuration
# Configuration Management -> Restore Configuration
```

### Configuration Format

All configuration files use simple KEY=VALUE format:

```bash
# This is a comment
SETTING_NAME=value
ANOTHER_SETTING="value with spaces"
BOOLEAN_SETTING=true
NUMBER_SETTING=42
```

### Environment Variables

You can override configuration using environment variables:

```bash
# Override backup destination
export BACKUP_DESTINATION="/custom/backup/path"
maintenance-backup --full

# Override notification email
export NOTIFICATION_EMAIL="custom@example.com"
maintenance-monitor --analyze
```

## Command Line Interface

### Maintenance Suite Commands

```bash
# Main interface
maintenance-suite [OPTIONS]

# Direct module access
maintenance-backup [OPTIONS]
maintenance-update [OPTIONS]
maintenance-monitor [OPTIONS]
```

### Backup Module Command Line Options

```bash
maintenance-backup [OPTIONS]

OPTIONS:
  --full                 Perform full backup
  --incremental          Perform incremental backup
  --verify <file>        Verify backup file
  --cleanup              Clean old backups
  --status               Show backup status
  --interactive          Interactive mode (default)
  --help                 Show help message

EXAMPLES:
  maintenance-backup --full
  maintenance-backup --verify /path/to/backup.tar.gz
  maintenance-backup --status
```

### System Update Module Command Line Options

```bash
maintenance-update [OPTIONS]

OPTIONS:
  --security           Install security updates only
  --all                Install all updates
  --cleanup            Perform system cleanup only
  --check              Check for updates without installing
  --status             Show update status
  --interactive        Interactive mode (default)
  --help               Show help message

EXAMPLES:
  maintenance-update --security
  maintenance-update --all
  maintenance-update --check
```

### Log Monitor Module Command Line Options

```bash
maintenance-monitor [OPTIONS]

OPTIONS:
  --daemon             Start monitoring daemon
  --analyze            Perform one-time log analysis
  --stop               Stop monitoring daemon
  --status             Show monitoring status
  --test-alerts        Test alert system
  --file <log_file>    Monitor specific log file
  --interactive        Interactive mode (default)
  --help               Show help message

EXAMPLES:
  maintenance-monitor --daemon
  maintenance-monitor --analyze
  maintenance-monitor --file /var/log/auth.log
```

### Output Formats

#### Verbose Mode
Get detailed output during operations:

```bash
# Enable verbose logging
export DEBUG=true
maintenance-backup --full
```

#### Quiet Mode
Run operations with minimal output:

```bash
# Most operations support quiet mode
maintenance-update --all --quiet
```

#### JSON Output
Some operations support JSON output for automation:

```bash
# Get status in JSON format (when implemented)
maintenance-suite --status --json
```

## Automation and Scheduling

### Cron Job Examples

See [cron-examples.md](cron-examples.md) for detailed scheduling examples.

### Basic Automation Setup

1. **Daily Backup**:
```bash
# Add to crontab: 0 2 * * * /usr/local/bin/maintenance-backup --full
```

2. **Weekly Security Updates**:
```bash
# Add to crontab: 0 3 * * 0 /usr/local/bin/maintenance-update --security
```

3. **Log Monitoring on Boot**:
```bash
# Add to crontab: @reboot /usr/local/bin/maintenance-monitor --daemon
```

### Non-Interactive Mode

For automated scripts, use non-interactive mode:

```bash
# Auto-mode for maintenance
maintenance-suite --auto

# Individual modules with defaults
maintenance-backup --full --yes
maintenance-update --security --yes
```

### Monitoring Automation

Set up automated monitoring:

```bash
# Start monitoring daemon
maintenance-monitor --daemon

# Check if running
maintenance-monitor --status

# Stop if needed
maintenance-monitor --stop
```

## Best Practices

### System Maintenance Schedule

#### Daily Tasks
- Check system status
- Monitor logs for critical errors
- Verify monitoring daemon is running

#### Weekly Tasks
- Perform security updates
- Clean up temporary files
- Review backup status

#### Monthly Tasks
- Perform full system updates
- Verify backup integrity
- Review log trends and patterns

#### Quarterly Tasks
- Audit configuration files
- Test disaster recovery procedures
- Update maintenance procedures

### Security Best Practices

1. **Regular Updates**: Keep system packages current
2. **Security Monitoring**: Monitor authentication and security logs
3. **Backup Verification**: Regularly test backup restoration
4. **Access Control**: Limit access to maintenance tools
5. **Audit Trail**: Keep logs of all maintenance activities

### Performance Optimization

1. **Off-Peak Maintenance**: Schedule heavy operations during low usage times
2. **Resource Monitoring**: Track CPU, memory, and disk usage
3. **Log Rotation**: Prevent log files from consuming too much space
4. **Backup Compression**: Use appropriate compression levels
5. **Network Awareness**: Consider bandwidth for remote operations

### Backup Strategy

1. **3-2-1 Rule**: 3 copies, 2 different media, 1 off-site
2. **Regular Testing**: Periodically test restore procedures
3. **Incremental Backups**: Use incremental backups to save space
4. **Encryption**: Encrypt sensitive backup data
5. **Monitoring**: Monitor backup success/failure rates

## Troubleshooting

### Common Issues

#### Permission Denied

```bash
# Most operations require root privileges
sudo maintenance-suite

# Or ensure user has proper sudo access
sudo -v
```

#### Module Not Found

```bash
# Check if symlinks exist
which maintenance-suite

# Use full path if needed
/opt/bash-system-maintenance-suite/bin/maintenance_menu.sh
```

#### Configuration File Errors

```bash
# Validate configuration files
maintenance-suite
# Configuration Management -> Validate Configuration Files

# Reset to defaults if needed
maintenance-suite
# Configuration Management -> Reset to Defaults
```

#### Backup Failures

```bash
# Check disk space
df -h

# Check source directory permissions
ls -la /path/to/backup/source

# Verify compression tools
which gzip bzip2 xz
```

#### Update Failures

```bash
# Check network connectivity
ping google.com

# Check package manager locks
sudo rm -f /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock
sudo rm -f /var/cache/apt/archives/lock

# Check disk space
df -h /
```

#### Monitoring Issues

```bash
# Check if daemon is running
ps aux | grep maintenance-monitor

# Check log file permissions
ls -la /var/log/

# Test alert system
maintenance-monitor --test-alerts
```

### Log Files

Check these log files for debugging:

- **Main Log**: `/var/log/maintenance-suite/maintenance.log`
- **Backup Log**: `/var/log/maintenance-suite/backup.log`
- **Update Log**: `/var/log/maintenance-suite/system-updates.log`
- **Alert Log**: `/var/log/maintenance-suite/alerts.log`

### Getting Help

If you encounter issues:

1. **Run Tests**: Execute the test suite to identify problems
2. **Check Logs**: Review log files for error messages
3. **Validate Config**: Ensure configuration files are correct
4. **Check Permissions**: Verify proper file permissions
5. **Test Environment**: Try operations in a test environment first

### Recovery Procedures

#### Restoring from Backup

```bash
# Verify backup integrity
maintenance-backup --verify /path/to/backup.tar.gz

# Extract backup (manual process)
tar -xzf /path/to/backup.tar.gz -C /restore/location

# Verify restored files
ls -la /restore/location
```

#### System Update Recovery

If system updates cause issues:

1. **Boot into recovery mode** if available
2. **Check backup** created before update
3. **Review update log** for specific failures
4. **Rollback packages** if using rollback-capable package manager

#### Monitoring Recovery

If monitoring daemon fails:

```bash
# Stop existing daemon
maintenance-monitor --stop

# Check configuration
maintenance-monitor --status

# Restart daemon
maintenance-monitor --daemon
```

---

This usage guide covers the main features and functionality of the Bash System Maintenance Suite. For specific automation examples, see the [cron examples guide](cron-examples.md).