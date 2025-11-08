# Running Instructions - Bash System Maintenance Suite

## Quick Start Guide

### Prerequisites
- **Operating System**: Linux (Ubuntu, Debian, Fedora, CentOS, etc.) or Windows with Git Bash/WSL
- **Bash**: Version 4.0 or higher
- **Required Tools**: `bash`, `tar`, `grep`, `awk`, `find` (usually pre-installed on Linux)
- **Optional Tools**: `gzip`, `bzip2`, `xz` (for compression)

### Installation

#### Option 1: Direct Execution (No Installation)
```bash
# Navigate to the project directory
cd bash-system-maintenance-suite

# Make scripts executable (if needed)
chmod +x bin/*.sh
chmod +x install.sh

# Run directly
bash bin/maintenance_menu.sh
```

#### Option 2: System Installation (Recommended for Linux)
```bash
# Navigate to the project directory
cd bash-system-maintenance-suite

# Run installation script (requires sudo on Linux)
sudo bash install.sh

# After installation, you can run from anywhere:
maintenance-suite
```

## Running the Suite

### 1. Main Menu (Interactive Mode)

The main menu provides a user-friendly interface to access all features:

```bash
# From project directory
bash bin/maintenance_menu.sh

# Or after installation
maintenance-suite
```

**Menu Options:**
1. System Status Overview - View system information and health
2. Backup Operations - Perform backups
3. System Updates - Update system packages
4. Log Monitoring - Monitor system logs
5. Quick Actions - Common maintenance tasks
6. Configuration Management - Edit configuration files
7. Help and Documentation - Access help and documentation
8. Exit - Exit the suite

### 2. Command-Line Interface

#### Main Menu Commands
```bash
# Show system status
bash bin/maintenance_menu.sh --status

# Launch backup module directly
bash bin/maintenance_menu.sh --backup

# Launch system update module directly
bash bin/maintenance_menu.sh --update

# Launch log monitor module directly
bash bin/maintenance_menu.sh --monitor

# Show help
bash bin/maintenance_menu.sh --help
```

#### Backup Module
```bash
# Perform full backup
bash bin/backup.sh --full

# Perform incremental backup
bash bin/backup.sh --incremental

# Verify a backup file
bash bin/backup.sh --verify /path/to/backup.tar.gz

# Clean old backups
bash bin/backup.sh --cleanup

# Show backup status
bash bin/backup.sh --status

# Interactive mode
bash bin/backup.sh --interactive

# Show help
bash bin/backup.sh --help
```

#### System Update Module
```bash
# Install security updates only
bash bin/system_update.sh --security

# Install all updates
bash bin/system_update.sh --all

# Perform system cleanup
bash bin/system_update.sh --cleanup

# Check for updates (without installing)
bash bin/system_update.sh --check

# Show update status
bash bin/system_update.sh --status

# Interactive mode
bash bin/system_update.sh --interactive

# Show help
bash bin/system_update.sh --help
```

#### Log Monitor Module
```bash
# Start monitoring daemon
bash bin/log_monitor.sh --daemon

# Perform one-time log analysis
bash bin/log_monitor.sh --analyze

# Stop monitoring daemon
bash bin/log_monitor.sh --stop

# Show monitoring status
bash bin/log_monitor.sh --status

# Test alert system
bash bin/log_monitor.sh --test-alerts

# Monitor specific log file
bash bin/log_monitor.sh --file /var/log/auth.log

# Generate monitoring report
bash bin/log_monitor.sh --report

# Interactive mode
bash bin/log_monitor.sh --interactive

# Show help
bash bin/log_monitor.sh --help
```

## Configuration

### Configuration Files Location
- Backup: `config/backup.conf`
- System Updates: `config/system.conf`
- Log Monitoring: `config/monitoring.conf`

### Editing Configuration
```bash
# Edit backup configuration
nano config/backup.conf
# or
vi config/backup.conf

# Edit system update configuration
nano config/system.conf

# Edit monitoring configuration
nano config/monitoring.conf
```

### Configuration via Menu
1. Run `bash bin/maintenance_menu.sh`
2. Select option 6: "Configuration Management"
3. Choose the configuration file to edit

## Automation with Cron

### Setting Up Scheduled Tasks

```bash
# Edit crontab
sudo crontab -e

# Add the following examples:

# Daily backup at 2 AM
0 2 * * * /path/to/bash-system-maintenance-suite/bin/backup.sh --full >/dev/null 2>&1

# Weekly security updates on Sunday at 3 AM
0 3 * * 0 /path/to/bash-system-maintenance-suite/bin/system_update.sh --security >/dev/null 2>&1

# Start log monitoring on system boot
@reboot /path/to/bash-system-maintenance-suite/bin/log_monitor.sh --daemon >/dev/null 2>&1

# Weekly system cleanup on Sunday at 4 AM
0 4 * * 0 /path/to/bash-system-maintenance-suite/bin/system_update.sh --cleanup >/dev/null 2>&1
```

**Note:** Replace `/path/to/bash-system-maintenance-suite` with the actual path to your installation.

## Windows/Git Bash Usage

### Running on Windows
```bash
# Open Git Bash
# Navigate to project directory
cd "/c/Users/YourUsername/Path/To/bash-system-maintenance-suite"

# Run the main menu
bash bin/maintenance_menu.sh --status

# Run individual modules
bash bin/backup.sh --help
bash bin/system_update.sh --help
bash bin/log_monitor.sh --help
```

**Note:** Full functionality requires Linux. Some features (system updates, log monitoring) may not work on Windows.

## Troubleshooting

### Permission Denied Errors
```bash
# Make scripts executable
chmod +x bin/*.sh
chmod +x install.sh

# For system operations, use sudo
sudo bash bin/system_update.sh --security
```

### Command Not Found
```bash
# Check if bash is installed
bash --version

# Check if required tools are installed
which tar grep awk find

# Install missing tools (Ubuntu/Debian)
sudo apt-get install tar grep gawk findutils

# Install missing tools (Fedora/CentOS)
sudo dnf install tar grep gawk findutils
```

### Library Loading Errors
```bash
# Ensure you're running from the project root directory
cd bash-system-maintenance-suite

# Check if library files exist
ls -la lib/

# Verify script paths
bash bin/maintenance_menu.sh --help
```

### Configuration Errors
```bash
# Validate configuration files
bash bin/maintenance_menu.sh
# Go to Configuration Management > Validate Configuration Files

# Reset to defaults (if needed)
# Backup your config files first, then edit them manually
```

## Examples

### Example 1: Quick System Check
```bash
# Check system status
bash bin/maintenance_menu.sh --status
```

### Example 2: Perform Backup
```bash
# Full backup
bash bin/backup.sh --full

# Check backup status
bash bin/backup.sh --status
```

### Example 3: Security Updates
```bash
# Check for security updates
bash bin/system_update.sh --check

# Install security updates
sudo bash bin/system_update.sh --security
```

### Example 4: Start Log Monitoring
```bash
# Start monitoring daemon
bash bin/log_monitor.sh --daemon

# Check monitoring status
bash bin/log_monitor.sh --status
```

### Example 5: Interactive Session
```bash
# Launch interactive menu
bash bin/maintenance_menu.sh

# Navigate through menu options:
# 1. Check system status
# 2. Perform backup
# 3. Install updates
# 4. Monitor logs
# 5. Quick actions
# 6. Configure settings
# 7. View help
# 8. Exit
```

## Getting Help

### Built-in Help
```bash
# Main menu help
bash bin/maintenance_menu.sh --help

# Module help
bash bin/backup.sh --help
bash bin/system_update.sh --help
bash bin/log_monitor.sh --help
```

### Documentation
- Read `README.md` for overview
- Read `docs/usage.md` for detailed usage
- Read `docs/installation.md` for installation guide
- Read `docs/cron-examples.md` for automation examples

### Log Files
- Main log: `/var/log/maintenance-suite/maintenance.log`
- Backup log: `/var/log/maintenance-suite/backup.log`
- Update log: `/var/log/maintenance-suite/system-updates.log`
- Alert log: `/var/log/maintenance-suite/alerts.log`

## Best Practices

1. **Regular Backups**: Schedule daily backups
2. **Security Updates**: Install security updates regularly
3. **Log Monitoring**: Keep log monitoring active for security
4. **Configuration**: Review and adjust configuration as needed
5. **Testing**: Test backups and updates in non-production environments first
6. **Documentation**: Keep notes on custom configurations

## Support

For issues, questions, or contributions:
- Check the documentation in the `docs/` directory
- Review log files for error messages
- Run scripts with `--help` for usage information
- Check GitHub repository for issues and updates

