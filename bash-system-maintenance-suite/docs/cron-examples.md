# Cron Examples and Automation

This guide provides comprehensive examples for automating the Bash System Maintenance Suite using cron jobs and other scheduling methods.

## Table of Contents

- [Cron Basics](#cron-basics)
- [Daily Maintenance Schedule](#daily-maintenance-schedule)
- [Weekly Maintenance Schedule](#weekly-maintenance-schedule)
- [Monthly Maintenance Schedule](#monthly-maintenance-schedule)
- [Backup Automation](#backup-automation)
- [Update Automation](#update-automation)
- [Monitoring Automation](#monitoring-automation)
- [Advanced Scheduling](#advanced-scheduling)
- [Security Considerations](#security-considerations)
- [Monitoring and Logging](#monitoring-and-logging)
- [Troubleshooting](#troubleshooting)

## Cron Basics

### Understanding Cron Format

Cron uses a specific format for scheduling:

```
┌───────────── minute (0 - 59)
│ ┌───────────── hour (0 - 23)
│ │ ┌───────────── day of month (1 - 31)
│ │ │ ┌───────────── month (1 - 12)
│ │ │ │ ┌───────────── day of week (0 - 6) (Sunday to Saturday)
│ │ │ │ │
│ │ │ │ │
* * * * *  command to execute
```

### Special Characters

- `*` - Any value
- `,` - Value list separator
- `-` - Range of values
- `/` - Step values

### Common Cron Operators

```bash
# At minute 0 past every hour
0 * * * * command

# At 02:00 every day
0 2 * * * command

# At 02:00 on Sunday
0 2 * * 0 command

# Every 5 minutes
*/5 * * * * command

# At minute 0 past hour 2 and 4
0 2,4 * * * command

# At minute 0 past hour 2 on every day-of-week from Monday through Friday
0 2 * * 1-5 command
```

### Editing Crontab

```bash
# Edit current user's crontab
crontab -e

# List current crontab
crontab -l

# Remove current crontab
crontab -r

# Edit root's crontab
sudo crontab -e
```

### System-wide Cron Files

```bash
# System crontab
/etc/crontab

# Hourly cron jobs
/etc/cron.hourly/

# Daily cron jobs
/etc/cron.daily/

# Weekly cron jobs
/etc/cron.weekly/

# Monthly cron jobs
/etc/cron.monthly/
```

## Daily Maintenance Schedule

### Basic Daily Backup

```bash
# Daily backup at 2:00 AM
0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1
```

### Daily Security Updates

```bash
# Daily security updates at 3:00 AM
0 3 * * * /usr/local/bin/maintenance-update --security >/dev/null 2>&1
```

### Daily Log Monitoring Check

```bash
# Check log monitoring daemon every hour at minute 5
5 * * * * /usr/local/bin/maintenance-monitor --status >/dev/null 2>&1
```

### Daily System Cleanup

```bash
# Daily cleanup at 4:00 AM
0 4 * * * /usr/local/bin/maintenance-update --cleanup >/dev/null 2>&1
```

### Complete Daily Schedule

```bash
# Bash System Maintenance Suite - Daily Schedule
# -------------------------------------------------

# Start log monitoring daemon on system boot
@reboot /usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1

# Full backup at 2:00 AM
0 2 * * * /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/cron-backup.log 2>&1

# Security updates at 3:00 AM on weekdays
0 3 * * 1-5 /usr/local/bin/maintenance-update --security >/var/log/maintenance-suite/cron-updates.log 2>&1

# System cleanup at 4:00 AM
0 4 * * * /usr/local/bin/maintenance-update --cleanup >/var/log/maintenance-suite/cron-cleanup.log 2>&1

# Verify monitoring daemon is running every hour
5 * * * * /usr/local/bin/maintenance-monitor --status >/dev/null 2>&1 || /usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1

# Generate daily status report at 8:00 AM
0 8 * * * /usr/local/bin/maintenance-suite --status > /var/log/maintenance-suite/daily-status-$(date +\%Y\%m\%d).log 2>&1
```

## Weekly Maintenance Schedule

### Weekly Full System Updates

```bash
# Every Sunday at 3:00 AM - Full system updates
0 3 * * 0 /usr/local/bin/maintenance-update --all >/var/log/maintenance-suite/weekly-updates.log 2>&1
```

### Weekly Configuration Backup

```bash
# Every Sunday at 5:00 AM - Backup configuration files
0 5 * * 0 tar -czf /var/backups/maintenance-suite/config-backup-$(date +\%Y\%m\%d).tar.gz /etc/bash-system-maintenance-suite/ >/dev/null 2>&1
```

### Weekly Log Analysis

```bash
# Every Monday at 9:00 AM - Analyze logs from previous week
0 9 * * 1 /usr/local/bin/maintenance-monitor --analyze >/var/log/maintenance-suite/weekly-analysis.log 2>&1
```

### Weekly Maintenance Summary

```bash
# Every Sunday at 6:00 PM - Generate weekly maintenance summary
0 18 * * 0 /usr/local/bin/maintenance-suite --status >/var/log/maintenance-suite/weekly-summary-$(date +\%Y\%m\%d).log 2>&1
```

### Complete Weekly Schedule

```bash
# Bash System Maintenance Suite - Weekly Schedule
# -------------------------------------------------

# Weekly full system updates (Sunday 3:00 AM)
0 3 * * 0 /usr/local/bin/maintenance-update --all >/var/log/maintenance-suite/weekly-updates.log 2>&1

# Configuration backup (Sunday 5:00 AM)
0 5 * * 0 tar -czf /var/backups/maintenance-suite/config-backup-$(date +\%Y\%m\%d).tar.gz /etc/bash-system-maintenance-suite/ >/dev/null 2>&1

# Log analysis (Monday 9:00 AM)
0 9 * * 1 /usr/local/bin/maintenance-monitor --analyze >/var/log/maintenance-suite/weekly-analysis.log 2>&1

# Weekly maintenance summary (Sunday 6:00 PM)
0 18 * * 0 /usr/local/bin/maintenance-suite --status >/var/log/maintenance-suite/weekly-summary-$(date +\%Y\%m\%d).log 2>&1

# Weekly backup cleanup (Sunday 7:00 PM)
0 19 * * 0 /usr/local/bin/maintenance-backup --cleanup >/dev/null 2>&1
```

## Monthly Maintenance Schedule

### Monthly Full System Backup

```bash
# On the 1st of every month at 1:00 AM
0 1 1 * * /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/monthly-backup.log 2>&1
```

### Monthly System Update

```bash
# On the 1st of every month at 2:00 AM
0 2 1 * * /usr/local/bin/maintenance-update --all >/var/log/maintenance-suite/monthly-update.log 2>&1
```

### Monthly Backup Rotation

```bash
# On the 1st of every month at 3:00 AM - Remove old backups
0 3 1 * * find /var/backups/maintenance-suite -name "*.tar.gz" -mtime +90 -delete >/dev/null 2>&1
```

### Monthly System Report

```bash
# On the 1st of every month at 8:00 AM
0 8 1 * * /usr/local/bin/maintenance-suite --status > /var/log/maintenance-suite/monthly-report-$(date +\%Y\%m).log 2>&1
```

### Complete Monthly Schedule

```bash
# Bash System Maintenance Suite - Monthly Schedule
# -------------------------------------------------

# Monthly full backup (1st of month, 1:00 AM)
0 1 1 * * /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/monthly-backup.log 2>&1

# Monthly system update (1st of month, 2:00 AM)
0 2 1 * * /usr/local/bin/maintenance-update --all >/var/log/maintenance-suite/monthly-update.log 2>&1

# Backup rotation (1st of month, 3:00 AM)
0 3 1 * * find /var/backups/maintenance-suite -name "*.tar.gz" -mtime +90 -delete >/dev/null 2>&1

# Monthly system report (1st of month, 8:00 AM)
0 8 1 * * /usr/local/bin/maintenance-suite --status > /var/log/maintenance-suite/monthly-report-$(date +\%Y\%m).log 2>&1
```

## Backup Automation

### Incremental Backup Schedule

```bash
# Incremental backups every 6 hours
0 */6 * * * /usr/local/bin/maintenance-backup --incremental >/var/log/maintenance-suite/incremental-backup.log 2>&1

# Full backup every Sunday at 2:00 AM
0 2 * * 0 /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/full-backup.log 2>&1
```

### Remote Backup Automation

```bash
# Local backup first, then remote copy
0 2 * * * /usr/local/bin/maintenance-backup --full && scp /var/backups/maintenance-suite/latest.tar.gz user@backup-server:/backups/ >/dev/null 2>&1
```

### Backup Verification

```bash
# Verify most recent backup every day at 6:00 AM
0 6 * * * LATEST_BACKUP=$(ls -t /var/backups/maintenance-suite/*.tar.gz | head -1) && /usr/local/bin/maintenance-backup --verify "$LATEST_BACKUP" >/var/log/maintenance-suite/backup-verification.log 2>&1
```

### Backup Cleanup

```bash
# Remove backups older than 30 days every Sunday at 11:00 PM
0 23 * * 0 find /var/backups/maintenance-suite -name "*.tar.gz" -mtime +30 -delete >/var/log/maintenance-suite/backup-cleanup.log 2>&1
```

## Update Automation

### Staggered Update Schedule

```bash
# Security updates - Different times for different server groups
# Group A servers (production)
0 2 * * 1-5 /usr/local/bin/maintenance-update --security >/var/log/maintenance-suite/security-updates.log 2>&1

# Group B servers (staging)
0 4 * * 1-5 /usr/local/bin/maintenance-update --security >/var/log/maintenance-suite/security-updates.log 2>&1

# Group C servers (development)
0 6 * * 1-5 /usr/local/bin/maintenance-update --security >/var/log/maintenance-suite/security-updates.log 2>&1
```

### Update with Pre-Backup

```bash
# Backup before updates, then update if backup succeeded
0 3 * * 0 /usr/local/bin/maintenance-backup --full >/dev/null 2>&1 && /usr/local/bin/maintenance-update --all >/var/log/maintenance-suite/sunday-updates.log 2>&1
```

### Update Verification

```bash
# Check if updates were successful
30 3 * * 0 /usr/local/bin/maintenance-update --check >/var/log/maintenance-suite/update-verification.log 2>&1
```

### Update with Notifications

```bash
# Updates with email notification
0 3 * * 0 /usr/local/bin/maintenance-update --security | mail -s "Security Updates - $(hostname)" admin@example.com 2>/dev/null
```

## Monitoring Automation

### Monitoring Daemon Management

```bash
# Start monitoring daemon on system boot
@reboot /usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1

# Check if daemon is running every 30 minutes and restart if needed
*/30 * * * /usr/local/bin/maintenance-monitor --status >/dev/null 2>&1 || (/usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1 && echo "Monitoring daemon restarted at $(date)" >> /var/log/maintenance-suite/daemon-restarts.log)
```

### Log Analysis Schedule

```bash
# Analyze logs every hour at minute 15
15 * * * * /usr/local/bin/maintenance-monitor --analyze >/var/log/maintenance-suite/hourly-analysis.log 2>&1

# Comprehensive log analysis every day at 6:00 AM
0 6 * * * /usr/local/bin/maintenance-monitor --analyze --detailed >/var/log/maintenance-suite/daily-analysis.log 2>&1
```

### Alert Testing

```bash
# Test alert system every day at 9:00 AM
0 9 * * * /usr/local/bin/maintenance-monitor --test-alerts >/var/log/maintenance-suite/alert-test.log 2>&1
```

### Log Rotation for Monitoring

```bash
# Rotate monitoring logs every Sunday at 4:00 AM
0 4 * * 0 /usr/sbin/logrotate /etc/logrotate.d/bash-system-maintenance-suite >/var/log/maintenance-suite/log-rotation.log 2>&1
```

## Advanced Scheduling

### Business Hours Only

```bash
# Only run updates during business hours (9 AM - 5 PM, Monday-Friday)
0 9-17 * * 1-5 /usr/local/bin/maintenance-update --check >/dev/null 2>&1

# Avoid updates during business hours for maintenance
0 2 * * 1-5 /usr/local/bin/maintenance-update --security >/dev/null 2>&1
```

### Conditional Scheduling

```bash
# Only run backup on weekdays if system load is low
*/10 * * * 1-5 [ $(awk '{print $1}' /proc/loadavg) -lt 1.0 ] && /usr/local/bin/maintenance-backup --incremental >/dev/null 2>&1
```

### Load-Based Scheduling

```bash
# High load monitoring - only during high system usage
*/5 * * * * [ $(awk '{print $1}' /proc/loadavg) -gt 2.0 ] && /usr/local/bin/maintenance-monitor --analyze --high-load >/var/log/maintenance-suite/high-load-monitoring.log 2>&1
```

### Network-Aware Scheduling

```bash
# Only run updates if network is available
0 */2 * * * ping -c 1 8.8.8.8 >/dev/null 2>&1 && /usr/local/bin/maintenance-update --check >/dev/null 2>&1
```

### Randomized Scheduling

```bash
# Random delay between 0-59 minutes to distribute load
0 2 * * * sleep $((RANDOM % 60)) && /usr/local/bin/maintenance-backup --full >/dev/null 2>&1
```

## Security Considerations

### Secure Cron Job Setup

```bash
# Use absolute paths
0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1

# Redirect output to log files
0 2 * * * /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/backup.log 2>&1

# Use PATH environment variable
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
0 2 * * * maintenance-backup --full >/dev/null 2>&1
```

### Limited User Cron Jobs

```bash
# Run cron jobs as dedicated maintenance user
sudo crontab -u maintenance -e

# Maintenance user crontab:
0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1
0 3 * * * /usr/local/bin/maintenance-update --security >/dev/null 2>&1
```

### Secure Backup with Encryption

```bash
# Encrypted backup with key management
0 2 * * * /usr/local/bin/maintenance-backup --full --encrypt --key-file /etc/maintenance/backup.key >/dev/null 2>&1
```

### Audit Trail

```bash
# Log all cron job executions
0 2 * * * echo "$(date): Starting backup" >> /var/log/maintenance-suite/cron-audit.log && /usr/local/bin/maintenance-backup --full >/dev/null 2>&1 && echo "$(date): Backup completed" >> /var/log/maintenance-suite/cron-audit.log
```

## Monitoring and Logging

### Cron Job Logging

```bash
# Create wrapper script for logging
#!/bin/bash
# /usr/local/bin/maintenance-wrapper.sh

LOG_FILE="/var/log/maintenance-suite/maintenance.log"
COMMAND="$1"
MESSAGE="$2"

echo "$(date): $MESSAGE" >> "$LOG_FILE"
$COMMAND >> "$LOG_FILE" 2>&1
if [ $? -eq 0 ]; then
    echo "$(date): $MESSAGE completed successfully" >> "$LOG_FILE"
else
    echo "$(date): $MESSAGE failed with exit code $?" >> "$LOG_FILE"
fi

# Usage in crontab:
0 2 * * * /usr/local/bin/maintenance-wrapper.sh "/usr/local/bin/maintenance-backup --full" "Daily backup"
```

### Email Notifications

```bash
# Email notification on failure
0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1 || echo "Backup failed on $(hostname)" | mail -s "Backup Failure" admin@example.com

# Email notification with output
0 3 * * * /usr/local/bin/maintenance-update --security 2>&1 | mail -s "Security Updates - $(hostname)" admin@example.com
```

### Performance Monitoring

```bash
# Monitor execution time
0 2 * * * /usr/bin/time -f "Backup took %e seconds" /usr/local/bin/maintenance-backup --full >/var/log/maintenance-suite/backup-performance.log 2>&1
```

### System Health Checks

```bash
# Daily system health check
0 7 * * * /usr/local/bin/maintenance-suite --status > /var/log/maintenance-suite/health-check-$(date +\%Y\%m\%d).log 2>&1

# Alert on health check failures
0 8 * * * [ ! -f /var/log/maintenance-suite/health-check-$(date +\%Y\%m\%d).log ] || grep -q "error\|failed" /var/log/maintenance-suite/health-check-$(date +\%Y\%m\%d).log && echo "Health check failed" | mail -s "System Health Alert" admin@example.com
```

## Troubleshooting

### Common Cron Issues

1. **Environment Variables**: Cron has minimal environment
```bash
# Bad example (might not work)
0 2 * * * maintenance-backup --full

# Good example (full path)
0 2 * * * /usr/local/bin/maintenance-backup --full
```

2. **Permission Issues**: Ensure proper permissions
```bash
# Check script permissions
ls -la /usr/local/bin/maintenance-*

# Check log directory permissions
ls -la /var/log/maintenance-suite/
```

3. **Path Issues**: Use absolute paths
```bash
# Use absolute paths in scripts
FULL_PATH="/usr/local/bin/maintenance-backup"
LOG_PATH="/var/log/maintenance-suite"
```

### Debugging Cron Jobs

```bash
# Add debugging to cron job
0 2 * * * /usr/local/bin/maintenance-backup --full >>/var/log/maintenance-suite/debug.log 2>&1

# Test cron job manually
/usr/local/bin/maintenance-backup --full

# Check cron service status
systemctl status cron
```

### Testing Cron Schedules

```bash
# Test cron timing with dry run
# This command shows when the next run will be
echo "0 2 * * *" | crontab -l | cut -d' ' -f1-5 | xargs -I {} date -d "{}" +"%Y-%m-%d %H:%M:%S"
```

### Monitoring Cron Execution

```bash
# Monitor cron.log for execution details
tail -f /var/log/cron.log

# Check user-specific cron logs
tail -f /var/log/cron.log | grep maintenance
```

### Recovery Procedures

```bash
# Backup crontab before making changes
crontab -l > /root/crontab-backup-$(date +\%Y\%m\%d)

# Restore crontab from backup
crontab /root/crontab-backup-YYYYMMDD

# Temporarily disable cron jobs
crontab -e
# Comment out lines with #
```

---

This cron examples guide provides comprehensive automation scenarios for the Bash System Maintenance Suite. Adjust the schedules and commands according to your specific system requirements and maintenance policies.