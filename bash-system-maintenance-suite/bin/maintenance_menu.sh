#!/bin/bash

# bin/maintenance_menu.sh - Main Interface Menu for Bash System Maintenance Suite
# Provides unified command-line interface for all maintenance functions

# Get script directory and source libraries
BIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAINTENANCE_PROJECT_ROOT="$(dirname "$BIN_DIR")"
MAINTENANCE_LIB_DIR="$MAINTENANCE_PROJECT_ROOT/lib"
CONFIG_DIR="$MAINTENANCE_PROJECT_ROOT/config"

# Source required libraries (these will redefine SCRIPT_DIR, LIB_DIR, etc.)
source "$MAINTENANCE_LIB_DIR/common.sh"
# After sourcing common.sh, use explicit paths for remaining libraries
source "$MAINTENANCE_LIB_DIR/logger.sh"
source "$MAINTENANCE_LIB_DIR/ui.sh"

# Module paths (use BIN_DIR which we saved before sourcing libraries)
readonly BACKUP_SCRIPT="$BIN_DIR/backup.sh"
readonly SYSTEM_UPDATE_SCRIPT="$BIN_DIR/system_update.sh"
readonly LOG_MONITOR_SCRIPT="$BIN_DIR/log_monitor.sh"

# Global state
MAIN_MENU_RUNNING=true
AUTO_MODE=false

# Function: validate_dependencies
# Description: Validate that all required modules are available
validate_dependencies() {
    local missing_modules=()

    # Check if all module scripts exist and are executable
    if [[ ! -x "$BACKUP_SCRIPT" ]]; then
        missing_modules+=("backup.sh")
    fi

    if [[ ! -x "$SYSTEM_UPDATE_SCRIPT" ]]; then
        missing_modules+=("system_update.sh")
    fi

    if [[ ! -x "$LOG_MONITOR_SCRIPT" ]]; then
        missing_modules+=("log_monitor.sh")
    fi

    # Check for required commands
    require_commands tar find grep awk

    if [[ ${#missing_modules[@]} -gt 0 ]]; then
        echo -e "${RED}Error: Missing required modules: ${missing_modules[*]}${NC}" >&2
        echo -e "${YELLOW}Please ensure all modules are properly installed and executable.${NC}" >&2
        return $EXIT_CONFIG_ERROR
    fi

    return 0
}

# Function: get_system_overview
# Description: Get comprehensive system status information
get_system_overview() {
    local overview=""

    # System information
    overview+="System Information:\n"
    overview+="  Hostname: $(hostname 2>/dev/null || echo 'unknown')\n"
    overview+="  Distribution: $(detect_distro | cut -d: -f1)\n"
    overview+="  Package Manager: $(detect_distro | cut -d: -f2)\n"
    overview+="  Kernel: $(uname -r 2>/dev/null || echo 'unknown')\n"
    overview+="  Architecture: $(uname -m 2>/dev/null || echo 'unknown')\n"
    if command -v uptime >/dev/null 2>&1; then
        overview+="  Uptime: $(uptime -p 2>/dev/null || uptime 2>/dev/null || echo 'unknown')\n\n"
    else
        overview+="  Uptime: N/A (uptime command not available)\n\n"
    fi

    # Resource usage
    overview+="Resource Usage:\n"
    if command -v free >/dev/null 2>&1; then
        local memory_info=$(free -h | awk 'NR==2{printf "%.1fGB/%.1fGB (%.0f%% used)", $3,$2,$3*100/$2}')
        overview+="  Memory: $memory_info\n"
    fi

    if command -v df >/dev/null 2>&1; then
        local disk_info=$(df -h / | awk 'NR==2{printf "%s/%s (%s)", $3,$2,$5}')
        overview+="  Root Disk: $disk_info\n"
    fi

    if command -v uptime >/dev/null 2>&1; then
        local load_avg=$(uptime | awk -F'load average:' '{print $2}')
        overview+="  Load Average:$load_avg\n"
    fi
    overview+="\n"

    # Network status
    overview+="Network Status:\n"
    if check_network_connectivity; then
        overview+="  Connection: ${GREEN}Connected${NC}\n"
    else
        overview+="  Connection: ${RED}Disconnected${NC}\n"
    fi
    overview+="\n"

    # Module status
    overview+="Module Status:\n"

    # Check monitoring daemon
    if is_monitoring_running; then
        overview+="  Log Monitor: ${GREEN}Running${NC}\n"
    else
        overview+="  Log Monitor: ${RED}Stopped${NC}\n"
    fi

    # Check recent updates
    local update_log="/var/log/maintenance-suite/system-updates.log"
    if [[ -f "$update_log" ]]; then
        local last_update=$(tail -n 1 "$update_log" 2>/dev/null | grep -o '\[.*\]' | head -1)
        overview+="  Last Update: ${CYAN}${last_update:1:-1}${NC}\n"
    else
        overview+="  Last Update: ${YELLOW}Unknown${NC}\n"
    fi

    # Check recent backups
    local backup_dir="/var/backups/maintenance-suite"
    if [[ -d "$backup_dir" ]]; then
        local backup_count=$(find "$backup_dir" -name "*.tar*" -mtime -7 | wc -l)
        overview+="  Recent Backups (7 days): ${CYAN}$backup_count${NC}\n"
    else
        overview+="  Recent Backups: ${YELLOW}No backup directory${NC}\n"
    fi

    echo -e "$overview"
}

# Function: main_menu
# Description: Display main maintenance menu
main_menu() {
    while [[ "$MAIN_MENU_RUNNING" == "true" ]]; do
        local choice
        show_menu "Bash System Maintenance Suite" \
            "System Status Overview" \
            "Backup Operations" \
            "System Updates" \
            "Log Monitoring" \
            "Quick Actions" \
            "Configuration Management" \
            "Help and Documentation" \
            "Exit" \
            --no-back

        choice=$?

        case $choice in
            1) show_system_status ;;
            2) launch_backup_module ;;
            3) launch_system_update_module ;;
            4) launch_log_monitor_module ;;
            5) show_quick_actions ;;
            6) show_configuration_management ;;
            7) show_help_menu ;;
            0|999)
                if confirm_action "Exit Maintenance Suite?"; then
                    MAIN_MENU_RUNNING=false
                fi
                ;;
        esac
    done
}

# Function: show_system_status
# Description: Display comprehensive system status
show_system_status() {
    clear_screen
    show_header "System Status Overview"

    get_system_overview

    echo
    wait_for_key "Press any key to return to menu"
}

# Function: launch_backup_module
# Description: Launch backup operations module
launch_backup_module() {
    log_info "Launching backup module"
    set_menu_context "backup"
    push_menu_history

    # Check if running as root for backup operations
    if ! check_root; then
        show_status "Backup operations may require root privileges" "warning"
        if ! confirm_action "Continue without root privileges?"; then
            return 0
        fi
    fi

    # Launch backup module
    "$BACKUP_SCRIPT" --interactive

    pop_menu_history
    set_menu_context "main"
}

# Function: launch_system_update_module
# Description: Launch system update module
launch_system_update_module() {
    log_info "Launching system update module"
    set_menu_context "system-update"
    push_menu_history

    # Check if running as root for system updates
    if ! check_root; then
        show_status "System updates require root privileges" "error"
        if ! confirm_action "Continue anyway (updates may fail)?"; then
            return 0
        fi
    fi

    # Launch system update module
    "$SYSTEM_UPDATE_SCRIPT" --interactive

    pop_menu_history
    set_menu_context "main"
}

# Function: launch_log_monitor_module
# Description: Launch log monitoring module
launch_log_monitor_module() {
    log_info "Launching log monitor module"
    set_menu_context "log-monitor"
    push_menu_history

    # Launch log monitor module
    "$LOG_MONITOR_SCRIPT" --interactive

    pop_menu_history
    set_menu_context "main"
}

# Function: show_quick_actions
# Description: Show quick action menu
show_quick_actions() {
    while true; do
        local choice
        show_menu "Quick Actions" \
            "Quick System Backup" \
            "Security Updates Only" \
            "Start Log Monitoring" \
            "System Cleanup" \
            "Check System Health" \
            "Generate Status Report" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1)
                if confirm_action "Perform quick system backup?"; then
                    "$BACKUP_SCRIPT" --full
                    show_status "Quick backup completed" "success"
                fi
                ;;
            2)
                if confirm_action "Install security updates only?"; then
                    "$SYSTEM_UPDATE_SCRIPT" --security
                fi
                ;;
            3)
                if is_monitoring_running; then
                    show_status "Log monitoring is already running" "warning"
                else
                    "$LOG_MONITOR_SCRIPT" --daemon &
                    show_status "Log monitoring started" "success"
                fi
                ;;
            4)
                if confirm_action "Perform system cleanup?"; then
                    "$SYSTEM_UPDATE_SCRIPT" --cleanup
                    show_status "System cleanup completed" "success"
                fi
                ;;
            5)
                show_system_health_check
                ;;
            6)
                generate_status_report
                ;;
            0|999) break ;;
        esac
    done
}

# Function: show_system_health_check
# Description: Perform quick system health check
show_system_health_check() {
    clear_screen
    show_header "System Health Check"

    echo -e "${WHITE}${BOLD}Checking System Health...${NC}\n"

    # Check critical system components
    echo -e "${CYAN}System Components:${NC}"

    # Check disk space
    local disk_usage=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')
    if [[ $disk_usage -gt 90 ]]; then
        echo -e "  ${RED}✗ Disk usage: ${disk_usage}% (critical)${NC}"
    elif [[ $disk_usage -gt 80 ]]; then
        echo -e "  ${YELLOW}⚠ Disk usage: ${disk_usage}% (warning)${NC}"
    else
        echo -e "  ${GREEN}✓ Disk usage: ${disk_usage}%${NC}"
    fi

    # Check memory usage
    if command -v free >/dev/null 2>&1; then
        local memory_usage=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
        if [[ $memory_usage -gt 90 ]]; then
            echo -e "  ${RED}✗ Memory usage: ${memory_usage}% (critical)${NC}"
        elif [[ $memory_usage -gt 80 ]]; then
            echo -e "  ${YELLOW}⚠ Memory usage: ${memory_usage}% (warning)${NC}"
        else
            echo -e "  ${GREEN}✓ Memory usage: ${memory_usage}%${NC}"
        fi
    fi

    # Check load average
    if command -v uptime >/dev/null 2>&1 && command -v nproc >/dev/null 2>&1; then
        local load_avg=$(uptime 2>/dev/null | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//' || echo "0")
        local cpu_count=$(nproc 2>/dev/null || echo "1")
        if command -v bc >/dev/null 2>&1; then
            if (( $(echo "$load_avg > $cpu_count" | bc -l 2>/dev/null || echo "0") )); then
                echo -e "  ${RED}✗ Load average: $load_avg (high)${NC}"
            elif (( $(echo "$load_avg > $((cpu_count * 0.8))" | bc -l 2>/dev/null || echo "0") )); then
                echo -e "  ${YELLOW}⚠ Load average: $load_avg (moderate)${NC}"
            else
                echo -e "  ${GREEN}✓ Load average: $load_avg${NC}"
            fi
        else
            echo -e "  ${CYAN}ℹ Load average: $load_avg${NC}"
        fi
    else
        echo -e "  ${CYAN}ℹ Load average: N/A${NC}"
    fi

    # Check network connectivity
    if check_network_connectivity; then
        echo -e "  ${GREEN}✓ Network connectivity${NC}"
    else
        echo -e "  ${RED}✗ Network connectivity${NC}"
    fi

    # Check for available updates
    if check_root && check_network_connectivity; then
        local pkg_manager=$(detect_distro | cut -d: -f2)
        if [[ -n "$pkg_manager" ]]; then
            case "$pkg_manager" in
                "apt"|"apt-get")
                    local updates=$(apt list --upgradable 2>/dev/null | grep -v "WARNING" | wc -l)
                    if [[ $updates -gt 0 ]]; then
                        echo -e "  ${YELLOW}⚠ $((updates - 1)) updates available${NC}"
                    else
                        echo -e "  ${GREEN}✓ System up to date${NC}"
                    fi
                    ;;
            esac
        fi
    fi

    # Check log monitoring
    if is_monitoring_running; then
        echo -e "  ${GREEN}✓ Log monitoring active${NC}"
    else
        echo -e "  ${YELLOW}⚠ Log monitoring inactive${NC}"
    fi

    echo
    wait_for_key "Press any key to return to menu"
}

# Function: generate_status_report
# Description: Generate comprehensive status report
generate_status_report() {
    clear_screen
    show_header "Status Report Generation"

    local report_file="/tmp/maintenance-suite-status-report-$(get_timestamp filename).txt"
    local timestamp=$(get_timestamp log)

    {
        echo "Bash System Maintenance Suite - Status Report"
        echo "Generated on: $timestamp"
        echo "Hostname: $(hostname)"
        echo "=================================================="
        echo

        get_system_overview

        echo
        echo "Recent System Activity:"
        echo "----------------------"

        # Recent logs summary
        if [[ -f "/var/log/maintenance-suite/maintenance.log" ]]; then
            echo "Recent Maintenance Activities:"
            tail -n 10 "/var/log/maintenance-suite/maintenance.log" | grep -v "^$" | tail -n 5
            echo
        fi

        # Recent alerts
        if [[ -f "/var/log/maintenance-suite/alerts.log" ]]; then
            echo "Recent Alerts:"
            tail -n 5 "/var/log/maintenance-suite/alerts.log"
            echo
        fi

        echo "End of Report"
        echo "Generated by Bash System Maintenance Suite"

    } > "$report_file"

    echo -e "${GREEN}Status report generated:${NC}"
    echo -e "${CYAN}$report_file${NC}"
    echo

    # Ask if user wants to view the report
    if confirm_action "View the generated report?"; then
        if command -v less >/dev/null 2>&1; then
            less "$report_file"
        else
            cat "$report_file"
        fi
    fi

    # Ask if user wants to keep the report
    if ! confirm_action "Keep the report file?"; then
        rm -f "$report_file"
        show_status "Report file removed" "info"
    fi
}

# Function: show_configuration_management
# Description: Show configuration management options
show_configuration_management() {
    while true; do
        local choice
        show_menu "Configuration Management" \
            "Edit Backup Configuration" \
            "Edit System Update Configuration" \
            "Edit Log Monitoring Configuration" \
            "Validate Configuration Files" \
            "Reset to Default Configuration" \
            "Backup Configuration" \
            "Restore Configuration" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1)
                if command -v nano >/dev/null 2>&1; then
                    nano "$CONFIG_DIR/backup.conf"
                elif command -f vi >/dev/null 2>&1; then
                    vi "$CONFIG_DIR/backup.conf"
                else
                    echo -e "${RED}No text editor found${NC}"
                fi
                ;;
            2)
                if command -v nano >/dev/null 2>&1; then
                    nano "$CONFIG_DIR/system.conf"
                elif command -f vi >/dev/null 2>&1; then
                    vi "$CONFIG_DIR/system.conf"
                else
                    echo -e "${RED}No text editor found${NC}"
                fi
                ;;
            3)
                if command -v nano >/dev/null 2>&1; then
                    nano "$CONFIG_DIR/monitoring.conf"
                elif command -f vi >/dev/null 2>&1; then
                    vi "$CONFIG_DIR/monitoring.conf"
                else
                    echo -e "${RED}No text editor found${NC}"
                fi
                ;;
            4)
                echo "Configuration validation would be implemented here"
                ;;
            5)
                if confirm_action "Reset all configurations to defaults? This cannot be undone."; then
                    echo "Configuration reset would be implemented here"
                fi
                ;;
            6)
                echo "Configuration backup would be implemented here"
                ;;
            7)
                echo "Configuration restore would be implemented here"
                ;;
            0|999) break ;;
        esac
    done
}

# Function: show_help_menu
# Description: Display help and documentation menu
show_help_menu() {
    while true; do
        local choice
        show_menu "Help and Documentation" \
            "About This Suite" \
            "Getting Started Guide" \
            "Module Documentation" \
            "Configuration Guide" \
            "Troubleshooting" \
            "Examples and Best Practices" \
            "Version Information" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1) show_about ;;
            2) show_getting_started ;;
            3) show_module_documentation ;;
            4) show_configuration_guide ;;
            5) show_troubleshooting ;;
            6) show_examples ;;
            7) show_version_info ;;
            0|999) break ;;
        esac
    done
}

# Function: show_about
# Description: Display about information
show_about() {
    clear_screen
    show_header "About Bash System Maintenance Suite"

    cat << 'EOF'
Bash System Maintenance Suite
Version 1.0.0

A comprehensive collection of Linux shell scripts designed to automate
essential system administration tasks.

FEATURES:
• Automated backup with compression and verification
• System package updates and cleanup
• Real-time log monitoring and alerting
• Interactive command-line interface
• Comprehensive configuration management
• Modular design for easy extension

LICENSE:
This software is released under the MIT License.

AUTHOR:
Bash System Maintenance Suite Development Team

WEBSITE:
https://github.com/your-org/bash-system-maintenance-suite

For support and documentation, please see the README.md file
or visit the project website.
EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_getting_started
# Description: Display getting started guide
show_getting_started() {
    clear_screen
    show_header "Getting Started Guide"

    cat << 'EOF'
GETTING STARTED
===============

1. SYSTEM REQUIREMENTS
• Linux operating system (Ubuntu, Fedora, Debian, CentOS)
• Bash shell (version 4.0+)
• Root/sudo privileges for some operations
• Basic system utilities (tar, grep, awk, etc.)

2. FIRST TIME SETUP
• Run the installation script: ./install.sh
• Configure your preferences in the config/ files
• Test each module individually before using automated features

3. BASIC USAGE
• Launch the main menu: ./bin/maintenance_menu.sh
• Start with System Status Overview to see current state
• Use Quick Actions for common maintenance tasks

4. RECOMMENDED WORKFLOW
• Regular: Check system status and install security updates
• Weekly: Perform full system backup and cleanup
• Monthly: Review logs and verify backup integrity

5. AUTOMATION
• Use cron jobs for scheduled maintenance
• Configure email notifications for important events
• Set up log monitoring for security alerts

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_module_documentation
# Description: Display module documentation
show_module_documentation() {
    clear_screen
    show_header "Module Documentation"

    cat << 'EOF'
MODULE DOCUMENTATION
===================

BACKUP MODULE (backup.sh)
Purpose: Create compressed backups with integrity verification
Usage: ./bin/backup.sh [OPTIONS]
Options:
  --full         Perform full backup
  --incremental  Perform incremental backup
  --verify FILE  Verify backup file
  --cleanup      Clean old backups

SYSTEM UPDATE MODULE (system_update.sh)
Purpose: Automate system package updates and cleanup
Usage: ./bin/system_update.sh [OPTIONS]
Options:
  --all          Install all updates
  --security     Install security updates only
  --cleanup      Perform system cleanup
  --check        Check for updates without installing

LOG MONITOR MODULE (log_monitor.sh)
Purpose: Monitor system logs and send alerts
Usage: ./bin/log_monitor.sh [OPTIONS]
Options:
  --daemon       Start monitoring daemon
  --analyze      Perform one-time analysis
  --stop         Stop monitoring daemon
  --file FILE    Monitor specific log file

MAINTENANCE MENU (maintenance_menu.sh)
Purpose: Main interface for all modules
Usage: ./bin/maintenance_menu.sh [OPTIONS]
Options:
  --backup       Launch backup module
  --update       Launch system update module
  --monitor      Launch log monitor module
  --status       Show system status

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_configuration_guide
# Description: Display configuration guide
show_configuration_guide() {
    clear_screen
    show_header "Configuration Guide"

    cat << 'EOF'
CONFIGURATION GUIDE
==================

CONFIGURATION FILES LOCATION:
• config/backup.conf      - Backup settings and preferences
• config/system.conf      - System update configuration
• config/monitoring.conf  - Log monitoring rules and alerts

KEY CONFIGURATION OPTIONS:

BACKUP SETTINGS:
• BACKUP_SOURCES         - Directories to back up
• BACKUP_DESTINATION     - Where to store backups
• COMPRESSION_TYPE       - gzip, bzip2, xz, or none
• RETENTION_DAYS         - How long to keep backups
• ENCRYPTION_ENABLED     - Enable backup encryption

SYSTEM UPDATE SETTINGS:
• AUTO_APPROVE_UPDATES   - Automatically approve updates
• SECURITY_UPDATES_ONLY  - Install security updates first
• AUTO_REBOOT            - Automatically reboot if needed
• CLEANUP_ENABLED        - Clean up after updates

LOG MONITORING SETTINGS:
• MONITORING_ENABLED     - Enable/disable monitoring
• SECURITY_PATTERNS      - Security event patterns
• ALERT_SEVERITY_LEVELS  - Which alerts to send
• NOTIFICATION_EMAIL     - Email address for alerts

For detailed configuration options, see the comments in each
configuration file. All files use simple KEY=VALUE format.

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_troubleshooting
# Description: Display troubleshooting information
show_troubleshooting() {
    clear_screen
    show_header "Troubleshooting"

    cat << 'EOF'
TROUBLESHOOTING
===============

COMMON ISSUES AND SOLUTIONS:

1. PERMISSION DENIED ERRORS
• Run the script with sudo: sudo ./bin/maintenance_menu.sh
• Check file permissions on script files: chmod +x bin/*.sh
• Verify you have access to log files and backup directories

2. COMMAND NOT FOUND ERRORS
• Install required dependencies: tar, grep, awk, find
• Check your PATH environment variable
• Verify scripts are in the correct directory

3. CONFIGURATION ERRORS
• Validate configuration files with the Configuration Management menu
• Check for syntax errors in config files
• Reset to defaults if needed

4. BACKUP FAILURES
• Check available disk space
• Verify source directories exist and are accessible
• Check compression command availability

5. UPDATE FAILURES
• Check network connectivity
• Verify package manager is working: apt update
• Check for package manager locks

6. MONITORING ISSUES
• Verify log files exist and are readable
• Check alert configuration
• Test alert system with --test-alerts option

GETTING HELP:
• Check logs in /var/log/maintenance-suite/
• Run with debug mode enabled
• Visit the project GitHub page for issues
• Review configuration file comments

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_examples
# Description: Show usage examples
show_examples() {
    clear_screen
    show_header "Examples and Best Practices"

    cat << 'EOF'
USAGE EXAMPLES
===============

COMMAND LINE EXAMPLES:

# Quick backup
./bin/backup.sh --full

# Security updates only
./bin/system_update.sh --security

# Start log monitoring
./bin/backup.sh --daemon

# Check system status
./bin/maintenance_menu.sh --status

AUTOMATION WITH CRON:

# Daily backup at 2 AM
0 2 * * * /path/to/bash-system-maintenance-suite/bin/backup.sh --full

# Weekly security updates on Sunday at 3 AM
0 3 * * 0 /path/to/bash-system-maintenance-suite/bin/system_update.sh --security

# Start log monitoring on boot
@reboot /path/to/bash-system-maintenance-suite/bin/log_monitor.sh --daemon

BEST PRACTICES:

1. BEFORE MAKING CHANGES
• Always create a backup first
• Test on non-production systems
• Read configuration options carefully

2. REGULAR MAINTENANCE
• Check system status weekly
• Perform full backups regularly
• Keep security updates current
• Monitor logs for unusual activity

3. MONITORING
• Configure email alerts for critical events
• Test alert system periodically
• Review alert logs regularly
• Adjust sensitivity to reduce false positives

4. BACKUP STRATEGY
• Test backup restoration procedure
• Store backups off-site when possible
• Use encryption for sensitive data
• Rotate backups to manage disk space

5. SYSTEM UPDATES
• Schedule updates during maintenance windows
• Always backup before major updates
• Test updates in staging environment
• Keep track of successful/failed updates

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_version_info
# Description: Display version information
show_version_info() {
    clear_screen
    show_header "Version Information"

    cat << 'EOF'
VERSION INFORMATION
==================

Bash System Maintenance Suite
Version: 1.0.0
Release Date: 2024-01-01

MODULE VERSIONS:
• Backup Module: 1.0.0
• System Update Module: 1.0.0
• Log Monitor Module: 1.0.0
• Maintenance Menu: 1.0.0
• Common Library: 1.0.0
• Logger Library: 1.0.0
• UI Library: 1.0.0

SYSTEM INFORMATION:
• Bash Version: 4.0+ required
• Compatible with: Ubuntu, Debian, Fedora, CentOS
• Minimum memory: 512MB recommended
• Minimum disk space: 1GB for backups

DEPENDENCIES:
• Core: bash, tar, grep, awk, find
• Optional: gzip, bzip2, xz, sendmail
• System: systemd or init system

CHANGELOG:

v1.0.0 (2024-01-01)
- Initial release
- Core backup, update, and monitoring functionality
- Interactive command-line interface
- Configuration management system
- Comprehensive logging and alerting

For more detailed changelog information, see CHANGELOG.md

EOF

    echo
    wait_for_key "Press any key to return to help menu"
}

# Function: show_usage
# Description: Display usage information
show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
  --backup           Launch backup module directly
  --update           Launch system update module directly
  --monitor          Launch log monitor module directly
  --status           Show system status and exit
  --auto             Non-interactive mode for automation
  --help             Show this help message

CONFIGURATION:
  Configuration directory: $CONFIG_DIR
  Log directory: /var/log/maintenance-suite

EXAMPLES:
  $0                  # Interactive mode (default)
  $0 --backup         # Launch backup module
  $0 --status         # Show system status
  $0 --auto           # Non-interactive automation mode

EOF
}

# Main execution logic
main() {
    # Parse command line arguments
    case "${1:-interactive}" in
        "backup"|"--backup")
            validate_dependencies
            "$BACKUP_SCRIPT" --interactive
            ;;
        "update"|"--update")
            validate_dependencies
            "$SYSTEM_UPDATE_SCRIPT" --interactive
            ;;
        "monitor"|"--monitor")
            validate_dependencies
            "$LOG_MONITOR_SCRIPT" --interactive
            ;;
        "status"|"--status")
            validate_dependencies
            get_system_overview
            ;;
        "auto"|"--auto")
            AUTO_MODE=true
            echo "Auto mode would be implemented here"
            ;;
        "help"|"--help"|"-h")
            show_usage
            ;;
        "interactive"|"--interactive"|"")
            validate_dependencies || exit $?

            # Start logging session
            start_log_session "Maintenance Suite Main Menu"

            # Display welcome message
            clear_screen
            show_header "Welcome to Bash System Maintenance Suite"
            echo -e "${WHITE}The comprehensive solution for Linux system maintenance${NC}"
            echo
            echo -e "${CYAN}This suite provides:${NC}"
            echo -e "  • Automated backup with compression and verification"
            echo -e "  • System package updates and cleanup"
            echo -e "  • Real-time log monitoring and alerting"
            echo -e "  • Interactive command-line interface"
            echo

            wait_for_key "Press any key to continue to main menu"

            # Start main menu
            main_menu

            # Clear screen on exit
            clear_screen
            echo -e "${GREEN}Thank you for using Bash System Maintenance Suite!${NC}"

            end_log_session 0
            ;;
        *)
            echo -e "${RED}Error: Unknown option: $1${NC}" >&2
            show_usage
            exit $EXIT_CONFIG_ERROR
            ;;
    esac
}

# Execute main function with all arguments
main "$@"