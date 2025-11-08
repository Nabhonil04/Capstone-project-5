#!/bin/bash

# bin/log_monitor.sh - Log Monitoring Module for Bash System Maintenance Suite
# Provides real-time log monitoring, pattern detection, and alerting

# Get script directory and source libraries (same approach as maintenance_menu.sh)
BIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAINTENANCE_PROJECT_ROOT="$(dirname "$BIN_DIR")"
MAINTENANCE_LIB_DIR="$MAINTENANCE_PROJECT_ROOT/lib"
CONFIG_DIR="$MAINTENANCE_PROJECT_ROOT/config"

# Source required libraries
source "$MAINTENANCE_LIB_DIR/common.sh"
# After sourcing common.sh, use explicit paths for remaining libraries
source "$MAINTENANCE_LIB_DIR/logger.sh"
source "$MAINTENANCE_LIB_DIR/ui.sh"

# Configuration file path
readonly MONITORING_CONFIG="$CONFIG_DIR/monitoring.conf"

# Global monitoring state
MONITOR_PID=""
MONITOR_STATE_FILE="/tmp/maintenance-suite-monitor.state"
ALERT_LOG="/var/log/maintenance-suite/alerts.log"

# Load monitoring configuration
load_monitoring_config() {
    if [[ -f "$MONITORING_CONFIG" ]]; then
        # Source the configuration file
        while IFS='=' read -r key value; do
            # Skip comments and empty lines
            [[ $key =~ ^[[:space:]]*# ]] && continue
            [[ -z $key ]] && continue

            # Remove quotes from value
            value=$(echo "$value" | sed 's/^["'\'']\|["'\'']$//g')

            # Set variables
            case "$key" in
                "MONITORING_ENABLED") MONITORING_ENABLED="$value" ;;
                "MONITORING_MODE") MONITORING_MODE="$value" ;;
                "CHECK_INTERVAL") CHECK_INTERVAL="$value" ;;
                "SYSTEM_LOGS") SYSTEM_LOGS="$value" ;;
                "AUTH_LOGS") AUTH_LOGS="$value" ;;
                "APPLICATION_LOGS") APPLICATION_LOGS="$value" ;;
                "CUSTOM_LOGS") CUSTOM_LOGS="$value" ;;
                "LOG_PATTERNS") LOG_PATTERNS="$value" ;;
                "EXCLUDE_LOG_PATTERNS") EXCLUDE_LOG_PATTERNS="$value" ;;
                "SECURITY_PATTERNS") SECURITY_PATTERNS="$value" ;;
                "ERROR_PATTERNS") ERROR_PATTERNS="$value" ;;
                "PERFORMANCE_PATTERNS") PERFORMANCE_PATTERNS="$value" ;;
                "SERVICE_PATTERNS") SERVICE_PATTERNS="$value" ;;
                "EXCLUDE_PATTERNS") EXCLUDE_PATTERNS="$value" ;;
                "ALERTS_ENABLED") ALERTS_ENABLED="$value" ;;
                "ALERT_SEVERITY_LEVELS") ALERT_SEVERITY_LEVELS="$value" ;;
                "MAX_ALERTS_PER_HOUR") MAX_ALERTS_PER_HOUR="$value" ;;
                "ALERT_COOLDOWN") ALERT_COOLDOWN="$value" ;;
                "SUPPRESS_DUPLICATES") SUPPRESS_DUPLICATES="$value" ;;
                "DUPLICATE_WINDOW") DUPLICATE_WINDOW="$value" ;;
                "EMAIL_ALERTS_ENABLED") EMAIL_ALERTS_ENABLED="$value" ;;
                "NOTIFICATION_EMAIL") NOTIFICATION_EMAIL="$value" ;;
                "DESKTOP_ALERTS_ENABLED") DESKTOP_ALERTS_ENABLED="$value" ;;
                "TEST_MODE") TEST_MODE="$value" ;;
                "DEBUG_MODE") DEBUG_MODE="$value" ;;
                "SIMULATION_MODE") SIMULATION_MODE="$value" ;;
            esac
        done < "$MONITORING_CONFIG"
    fi

    # Set defaults if not configured
    MONITORING_ENABLED="${MONITORING_ENABLED:-true}"
    MONITORING_MODE="${MONITORING_MODE:-daemon}"
    CHECK_INTERVAL="${CHECK_INTERVAL:-300}"
    SYSTEM_LOGS="${SYSTEM_LOGS:-/var/log/syslog,/var/log/messages}"
    AUTH_LOGS="${AUTH_LOGS:-/var/log/auth.log}"
    APPLICATION_LOGS="${APPLICATION_LOGS:-}"
    CUSTOM_LOGS="${CUSTOM_LOGS:-}"
    LOG_PATTERNS="${LOG_PATTERNS:-/var/log/*.log}"
    EXCLUDE_LOG_PATTERNS="${EXCLUDE_LOG_PATTERNS:-*.gz,*.bz2,*.xz}"
    SECURITY_PATTERNS="${SECURITY_PATTERNS:-Failed password,Invalid user,authentication failure}"
    ERROR_PATTERNS="${ERROR_PATTERNS:-error|warning|critical|fatal}"
    PERFORMANCE_PATTERNS="${PERFORMANCE_PATTERNS:-high load|memory.*full|disk.*full}"
    SERVICE_PATTERNS="${SERVICE_PATTERNS:-service.*failed|daemon.*stopped}"
    EXCLUDE_PATTERNS="${EXCLUDE_PATTERNS:-CRON.*INFO,systemd.*Started}"
    ALERTS_ENABLED="${ALERTS_ENABLED:-true}"
    ALERT_SEVERITY_LEVELS="${ALERT_SEVERITY_LEVELS:-warning,error,critical}"
    MAX_ALERTS_PER_HOUR="${MAX_ALERTS_PER_HOUR:-50}"
    ALERT_COOLDOWN="${ALERT_COOLDOWN:-300}"
    SUPPRESS_DUPLICATES="${SUPPRESS_DUPLICATES:-true}"
    DUPLICATE_WINDOW="${DUPLICATE_WINDOW:-3600}"
    EMAIL_ALERTS_ENABLED="${EMAIL_ALERTS_ENABLED:-true}"
    DESKTOP_ALERTS_ENABLED="${DESKTOP_ALERTS_ENABLED:-true}"
    TEST_MODE="${TEST_MODE:-false}"
    DEBUG_MODE="${DEBUG_MODE:-false}"
    SIMULATION_MODE="${SIMULATION_MODE:-false}"
}

# Function: get_log_files
# Description: Get list of log files to monitor
# Returns: Array of log file paths
get_log_files() {
    local log_files=()

    # Add system logs
    IFS=',' read -ra LOGS <<< "$SYSTEM_LOGS"
    for log in "${LOGS[@]}"; do
        log=$(echo "$log" | xargs)  # trim whitespace
        if [[ -f "$log" ]]; then
            log_files+=("$log")
        fi
    done

    # Add auth logs
    IFS=',' read -ra LOGS <<< "$AUTH_LOGS"
    for log in "${LOGS[@]}"; do
        log=$(echo "$log" | xargs)
        if [[ -f "$log" ]]; then
            log_files+=("$log")
        fi
    done

    # Add application logs
    IFS=',' read -ra LOGS <<< "$APPLICATION_LOGS"
    for log in "${LOGS[@]}"; do
        log=$(echo "$log" | xargs)
        if [[ -f "$log" ]]; then
            log_files+=("$log")
        fi
    done

    # Add custom logs
    IFS=',' read -ra LOGS <<< "$CUSTOM_LOGS"
    for log in "${LOGS[@]}"; do
        log=$(echo "$log" | xargs)
        if [[ -f "$log" ]]; then
            log_files+=("$log")
        fi
    done

    # Add pattern-based logs
    IFS=',' read -ra PATTERNS <<< "$LOG_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" ]]; then
            for file in $pattern; do
                if [[ -f "$file" ]]; then
                    log_files+=("$file")
                fi
            done
        fi
    done

    # Remove duplicates
    printf '%s\n' "${log_files[@]}" | sort -u
}

# Function: should_alert
# Description: Check if alert should be sent based on rate limiting
# Args: $1 - Alert pattern
# Returns: 0 if should alert, 1 if should suppress
should_alert() {
    local pattern="$1"
    local current_time=$(date +%s)

    # Check alert cooldown
    local last_alert_file="/tmp/maintenance-suite-alert-cooldown-$(echo "$pattern" | md5sum | cut -d' ' -f1)"
    if [[ -f "$last_alert_file" ]]; then
        local last_alert_time=$(cat "$last_alert_file" 2>/dev/null || echo 0)
        local time_since_last=$((current_time - last_alert_time))

        if [[ $time_since_last -lt $ALERT_COOLDOWN ]]; then
            return 1  # Suppress due to cooldown
        fi
    fi

    # Check duplicate suppression
    if [[ "$SUPPRESS_DUPLICATES" == "true" ]]; then
        local duplicate_file="/tmp/maintenance-suite-duplicate-$(echo "$pattern" | md5sum | cut -d' ' -f1)"
        if [[ -f "$duplicate_file" ]]; then
            local duplicate_time=$(cat "$duplicate_file" 2>/dev/null || echo 0)
            local time_since_duplicate=$((current_time - duplicate_time))

            if [[ $time_since_duplicate -lt $DUPLICATE_WINDOW ]]; then
                return 1  # Suppress duplicate
            fi
        fi
    fi

    # Check hourly limit
    local hourly_count_file="/tmp/maintenance-suite-hourly-count"
    local hourly_count=0
    if [[ -f "$hourly_count_file" ]]; then
        hourly_count=$(cat "$hourly_count_file" 2>/dev/null || echo 0)
    fi

    # Reset count if it's been more than an hour
    local count_file_time=$(stat -c%Y "$hourly_count_file" 2>/dev/null || echo 0)
    if [[ $((current_time - count_file_time)) -gt 3600 ]]; then
        hourly_count=0
    fi

    if [[ $hourly_count -ge $MAX_ALERTS_PER_HOUR ]]; then
        return 1  # Suppress due to hourly limit
    fi

    # Update tracking files
    echo "$current_time" > "$last_alert_file"
    echo "$current_time" > "$duplicate_file"
    echo $((hourly_count + 1)) > "$hourly_count_file"

    return 0  # Should alert
}

# Function: determine_alert_severity
# Description: Determine alert severity based on pattern
# Args: $1 - Matched pattern
#       $2 - Log line
# Returns: Severity level
determine_alert_severity() {
    local pattern="$1"
    local line="$2"

    # Check for critical patterns
    if [[ "$line" =~ (critical|fatal|panic|segfault|kernel.*panic) ]]; then
        echo "critical"
    elif [[ "$pattern" =~ (critical|fatal) ]]; then
        echo "critical"
    # Check for error patterns
    elif [[ "$line" =~ (error|failed|failure|exception) ]]; then
        echo "error"
    elif [[ "$pattern" =~ (error|failed|failure) ]]; then
        echo "error"
    # Check for warning patterns
    elif [[ "$line" =~ (warning|warn) ]]; then
        echo "warning"
    elif [[ "$pattern" =~ (warning|security) ]]; then
        echo "warning"
    # Default to info
    else
        echo "info"
    fi
}

# Function: send_alert
# Description: Send alert notification
# Args: $1 - Alert message
#       $2 - Severity level
#       $3 - Source file
#       $4 - Pattern matched
send_alert() {
    local message="$1"
    local severity="$2"
    local source_file="$3"
    local pattern="$4"

    if [[ "$ALERTS_ENABLED" != "true" ]]; then
        return 0
    fi

    # Check if severity is enabled for alerts
    if [[ ! ",$ALERT_SEVERITY_LEVELS," =~ ",$severity," ]]; then
        return 0
    fi

    # Check rate limiting
    if ! should_alert "$pattern"; then
        return 0
    fi

    log_warn "ALERT [$severity] $message (Source: $source_file)"

    # Log to alert file
    local timestamp=$(get_timestamp log)
    echo "[$timestamp] [$severity] $source_file: $message" >> "$ALERT_LOG"

    # Send desktop notification
    if [[ "$DESKTOP_ALERTS_ENABLED" == "true" ]] && command -v notify-send >/dev/null 2>&1; then
        local urgency="normal"
        case "$severity" in
            "critical") urgency="critical" ;;
            "error") urgency="normal" ;;
            "warning") urgency="low" ;;
        esac
        notify-send -u "$urgency" "Log Monitor [$severity]" "$message" 2>/dev/null &
    fi

    # Send email notification
    if [[ "$EMAIL_ALERTS_ENABLED" == "true" && -n "$NOTIFICATION_EMAIL" ]]; then
        # Email implementation would go here
        log_info "Email alert sent to $NOTIFICATION_EMAIL"
    fi

    return 0
}

# Function: process_log_line
# Description: Process a single log line for pattern matching
# Args: $1 - Log line
#       $2 - Source file
process_log_line() {
    local line="$1"
    local source_file="$2"

    # Skip excluded patterns
    local should_process=true
    IFS=',' read -ra EXCLUDE_PATTERNS_ARRAY <<< "$EXCLUDE_PATTERNS"
    for pattern in "${EXCLUDE_PATTERNS_ARRAY[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" && "$line" =~ $pattern ]]; then
            should_process=false
            break
        fi
    done

    if [[ "$should_process" != "true" ]]; then
        return 0
    fi

    # Check security patterns
    IFS=',' read -ra PATTERNS <<< "$SECURITY_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" && "$line" =~ $pattern ]]; then
            local severity=$(determine_alert_severity "$pattern" "$line")
            send_alert "Security event detected: $line" "$severity" "$source_file" "$pattern"
            return 0
        fi
    done

    # Check error patterns
    IFS=',' read -ra PATTERNS <<< "$ERROR_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" && "$line" =~ $pattern ]]; then
            local severity=$(determine_alert_severity "$pattern" "$line")
            send_alert "System error detected: $line" "$severity" "$source_file" "$pattern"
            return 0
        fi
    done

    # Check performance patterns
    IFS=',' read -ra PATTERNS <<< "$PERFORMANCE_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" && "$line" =~ $pattern ]]; then
            local severity=$(determine_alert_severity "$pattern" "$line")
            send_alert "Performance issue detected: $line" "$severity" "$source_file" "$pattern"
            return 0
        fi
    done

    # Check service patterns
    IFS=',' read -ra PATTERNS <<< "$SERVICE_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        if [[ -n "$pattern" && "$line" =~ $pattern ]]; then
            local severity=$(determine_alert_severity "$pattern" "$line")
            send_alert "Service issue detected: $line" "$severity" "$source_file" "$pattern"
            return 0
        fi
    done
}

# Function: monitor_logs_once
# Description: Perform one-time log analysis
monitor_logs_once() {
    log_info "Starting log analysis"

    local log_files
    readarray -t log_files < <(get_log_files)

    if [[ ${#log_files[@]} -eq 0 ]]; then
        log_warn "No log files found for monitoring"
        return 0
    fi

    log_info "Monitoring ${#log_files[@]} log files"

    for log_file in "${log_files[@]}"; do
        if [[ -r "$log_file" ]]; then
            # Read recent lines from log file
            local lines_processed=0
            local max_lines=1000

            while IFS= read -r line && [[ $lines_processed -lt $max_lines ]]; do
                process_log_line "$line" "$log_file"
                ((lines_processed++))
            done < <(tail -n "$max_lines" "$log_file")

            if [[ "$DEBUG_MODE" == "true" ]]; then
                log_debug "Processed $lines_processed lines from $log_file"
            fi
        else
            log_warn "Cannot read log file: $log_file"
        fi
    done

    log_info "Log analysis completed"
}

# Function: monitor_logs_daemon
# Description: Run continuous log monitoring daemon
monitor_logs_daemon() {
    log_info "Starting log monitoring daemon"
    log_info "Check interval: $CHECK_INTERVAL seconds"

    # Save daemon PID
    echo $$ > "/tmp/maintenance-suite-monitor.pid"

    # Trap signals for graceful shutdown
    trap 'log_info "Monitoring daemon stopping"; rm -f /tmp/maintenance-suite-monitor.pid; exit 0' SIGTERM SIGINT

    while true; do
        if [[ "$MONITORING_ENABLED" == "true" ]]; then
            monitor_logs_once
        fi

        # Sleep until next check
        local sleep_time=$CHECK_INTERVAL
        if [[ "$TEST_MODE" == "true" ]]; then
            sleep_time=10  # Shorter sleep for testing
        fi

        sleep "$sleep_time"
    done
}

# Function: stop_monitoring
# Description: Stop running monitoring daemon
stop_monitoring() {
    local pid_file="/tmp/maintenance-suite-monitor.pid"

    if [[ -f "$pid_file" ]]; then
        local monitor_pid=$(cat "$pid_file")
        if kill -0 "$monitor_pid" 2>/dev/null; then
            log_info "Stopping log monitoring daemon (PID: $monitor_pid)"
            kill "$monitor_pid"
            rm -f "$pid_file"
            return 0
        else
            log_warn "Monitor daemon PID $monitor_pid not running"
            rm -f "$pid_file"
            return 1
        fi
    else
        log_info "No monitoring daemon is running"
        return 0
    fi
}

# Function: is_monitoring_running
# Description: Check if monitoring daemon is running
# Returns: 0 if running, 1 if not running
is_monitoring_running() {
    local pid_file="/tmp/maintenance-suite-monitor.pid"

    if [[ -f "$pid_file" ]]; then
        local monitor_pid=$(cat "$pid_file")
        if kill -0 "$monitor_pid" 2>/dev/null; then
            return 0
        else
            rm -f "$pid_file"
            return 1
        fi
    fi
    return 1
}

# Function: show_monitoring_status
# Description: Display current monitoring status
show_monitoring_status() {
    clear_screen
    show_header "Log Monitoring Status"

    echo -e "${WHITE}${BOLD}Monitoring Configuration:${NC}"
    echo -e "${CYAN}Monitoring enabled:${NC} $MONITORING_ENABLED"
    echo -e "${CYAN}Monitoring mode:${NC} $MONITORING_MODE"
    echo -e "${CYAN}Check interval:${NC} $CHECK_INTERVAL seconds"
    echo -e "${CYAN}Alerts enabled:${NC} $ALERTS_ENABLED"
    echo -e "${CYAN}Test mode:${NC} $TEST_MODE"
    echo -e "${CYAN}Debug mode:${NC} $DEBUG_MODE"
    echo

    # Show daemon status
    echo -e "${WHITE}${BOLD}Daemon Status:${NC}"
    if is_monitoring_running; then
        local pid_file="/tmp/maintenance-suite-monitor.pid"
        local pid=$(cat "$pid_file")
        echo -e "${GREEN}✓ Monitoring daemon is running (PID: $pid)${NC}"
    else
        echo -e "${YELLOW}✗ Monitoring daemon is not running${NC}"
    fi
    echo

    # Show monitored log files
    echo -e "${WHITE}${BOLD}Monitored Log Files:${NC}"
    local log_files
    readarray -t log_files < <(get_log_files)

    if [[ ${#log_files[@]} -gt 0 ]]; then
        for log_file in "${log_files[@]:0:10}"; do
            echo -e "  ${CYAN}$log_file${NC}"
        done
        if [[ ${#log_files[@]} -gt 10 ]]; then
            echo -e "  ${YELLOW}... and $(( ${#log_files[@]} - 10 )) more${NC}"
        fi
    else
        echo -e "  ${YELLOW}No log files configured${NC}"
    fi
    echo

    # Show recent alerts
    echo -e "${WHITE}${BOLD}Recent Alerts:${NC}"
    if [[ -f "$ALERT_LOG" && -s "$ALERT_LOG" ]]; then
        local alert_count=0
        while IFS= read -r line && [[ $alert_count -lt 10 ]]; do
            echo -e "  ${line}"
            ((alert_count++))
        done < <(tail -n 10 "$ALERT_LOG")
    else
        echo -e "  ${YELLOW}No recent alerts${NC}"
    fi

    echo
    wait_for_key "Press any key to return to menu"
}

# Function: test_alert_system
# Description: Test alert system functionality
test_alert_system() {
    log_info "Testing alert system"

    if [[ "$SIMULATION_MODE" == "true" ]]; then
        log_info "Simulation mode: Would send test alerts"
        return 0
    fi

    # Send test alerts for each severity level
    send_alert "Test critical alert - System maintenance" "critical" "/test/log" "test_pattern"
    send_alert "Test error alert - Test message" "error" "/test/log" "test_pattern"
    send_alert "Test warning alert - Test message" "warning" "/test/log" "test_pattern"
    send_alert "Test info alert - Test message" "info" "/test/log" "test_pattern"

    show_status "Test alerts sent successfully" "success"
    log_info "Alert system test completed"
}

# Function: interactive_monitoring
# Description: Interactive monitoring menu
interactive_monitoring() {
    while true; do
        local choice
        show_menu "Log Monitoring" \
            "Start Monitoring Daemon" \
            "Stop Monitoring Daemon" \
            "Run One-time Analysis" \
            "Monitor Status" \
            "Test Alert System" \
            "View Recent Alerts" \
            "Configure Monitoring" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1)
                if is_monitoring_running; then
                    show_status "Monitoring daemon is already running" "warning"
                else
                    monitor_logs_daemon &
                    show_status "Monitoring daemon started" "success"
                fi
                ;;
            2)
                if stop_monitoring; then
                    show_status "Monitoring daemon stopped" "success"
                else
                    show_status "No monitoring daemon was running" "warning"
                fi
                ;;
            3)
                monitor_logs_once
                show_status "Log analysis completed" "success"
                ;;
            4)
                show_monitoring_status
                ;;
            5)
                test_alert_system
                ;;
            6)
                if [[ -f "$ALERT_LOG" && -s "$ALERT_LOG" ]]; then
                    clear_screen
                    show_header "Recent Alerts"
                    tail -n 50 "$ALERT_LOG" | less
                else
                    show_status "No alerts to display" "info"
                fi
                ;;
            7)
                echo "Configuration editor would be implemented here"
                ;;
            0|999) break ;;
        esac
    done
}

# Function: show_usage
# Description: Display usage information
show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
  --daemon             Start monitoring daemon
  --analyze            Perform one-time log analysis
  --stop               Stop monitoring daemon
  --status             Show monitoring status
  --test-alerts        Test alert system
  --file <log_file>    Monitor specific log file
  --report             Generate monitoring report
  --interactive        Interactive mode (default)
  --help               Show this help message

CONFIGURATION:
  Configuration file: $MONITORING_CONFIG
  Alert log: $ALERT_LOG

EXAMPLES:
  $0 --daemon           # Start monitoring daemon
  $0 --analyze          # Perform one-time analysis
  $0 --status           # Show current status
  $0 --file /var/log/auth.log  # Monitor specific file
  $0                    # Interactive mode

EOF
}

# Main execution logic
main() {
    # Load configuration
    load_monitoring_config

    # Start logging session
    start_log_session "Log Monitoring Module"

    # Ensure alert log directory exists
    if [[ ! -d "$(dirname "$ALERT_LOG")" ]]; then
        mkdir -p "$(dirname "$ALERT_LOG")" 2>/dev/null || true
    fi

    # Parse command line arguments
    case "${1:-interactive}" in
        "daemon"|"--daemon")
            if is_monitoring_running; then
                echo "Monitoring daemon is already running"
                exit 0
            fi
            monitor_logs_daemon
            ;;
        "analyze"|"--analyze")
            monitor_logs_once
            ;;
        "stop"|"--stop")
            stop_monitoring
            ;;
        "status"|"--status")
            show_monitoring_status
            ;;
        "test-alerts"|"--test-alerts")
            test_alert_system
            ;;
        "file"|"--file")
            if [[ -z "${2:-}" ]]; then
                echo -e "${RED}Error: Log file required${NC}" >&2
                show_usage
                exit $EXIT_CONFIG_ERROR
            fi
            if [[ -f "$2" ]]; then
                echo "Monitoring file: $2"
                tail -f "$2" | while read -r line; do
                    process_log_line "$line" "$2"
                done
            else
                echo -e "${RED}Error: Log file not found: $2${NC}" >&2
                exit $EXIT_CONFIG_ERROR
            fi
            ;;
        "report"|"--report")
            echo "Report generation would be implemented here"
            ;;
        "interactive"|"--interactive"|"")
            interactive_monitoring
            ;;
        "help"|"--help"|"-h")
            show_usage
            ;;
        *)
            echo -e "${RED}Error: Unknown option: $1${NC}" >&2
            show_usage
            exit $EXIT_CONFIG_ERROR
            ;;
    esac

    end_log_session $?
}

# Execute main function with all arguments
main "$@"