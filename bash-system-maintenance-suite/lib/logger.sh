#!/bin/bash

# lib/logger.sh - Centralized logging system for Bash System Maintenance Suite
# Provides configurable logging with multiple output destinations and levels

# Source common functions if available (only if not already loaded)
if [[ -z "${COMMON_SH_LOADED:-}" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    [[ -f "$SCRIPT_DIR/common.sh" ]] && source "$SCRIPT_DIR/common.sh"
fi

# Default logging configuration
readonly DEFAULT_LOG_LEVEL=${LOG_LEVEL:-$LOG_INFO}
readonly DEFAULT_LOG_FILE="/var/log/maintenance-suite/maintenance.log"
readonly DEFAULT_LOG_FORMAT="%Y-%m-%d %H:%M:%S"
readonly DEFAULT_MAX_LOG_SIZE=10485760  # 10MB
readonly DEFAULT_MAX_LOG_FILES=5

# Logging configuration variables
LOG_LEVEL=${LOG_LEVEL:-$DEFAULT_LOG_LEVEL}
LOG_FILE=${LOG_FILE:-$DEFAULT_LOG_FILE}
LOG_FORMAT=${LOG_FORMAT:-$DEFAULT_LOG_FORMAT}
LOG_TO_CONSOLE=${LOG_TO_CONSOLE:-true}
LOG_TO_FILE=${LOG_TO_FILE:-true}
LOG_TO_SYSLOG=${LOG_TO_SYSLOG:-false}
MAX_LOG_SIZE=${MAX_LOG_SIZE:-$DEFAULT_MAX_LOG_SIZE}
MAX_LOG_FILES=${MAX_LOG_FILES:-$DEFAULT_MAX_LOG_FILES}
LOG_ROTATION=${LOG_ROTATION:-true}

# Color codes for different log levels
declare -A LOG_COLORS=(
    ["DEBUG"]='\033[0;36m'      # Cyan
    ["INFO"]='\033[0;32m'       # Green
    ["WARN"]='\033[1;33m'       # Yellow
    ["ERROR"]='\033[0;31m'      # Red
    ["CRITICAL"]='\033[1;31;47m' # Bold Red with White background
)

# Reset color
readonly RESET_COLOR='\033[0m'

# Log level names
declare -A LOG_LEVEL_NAMES=(
    [$LOG_DEBUG]="DEBUG"
    [$LOG_INFO]="INFO"
    [$LOG_WARN]="WARN"
    [$LOG_ERROR]="ERROR"
    [$LOG_CRITICAL]="CRITICAL"
)

# Function: validate_log_level
# Description: Validate log level input
# Args: $1 - Log level (string or number)
# Returns: Validated log level number
validate_log_level() {
    local level="$1"

    # Convert string log levels to numbers
    case "${level^^}" in
        "DEBUG"|"0") echo "$LOG_DEBUG" ;;
        "INFO"|"1") echo "$LOG_INFO" ;;
        "WARN"|"WARNING"|"2") echo "$LOG_WARN" ;;
        "ERROR"|"3") echo "$LOG_ERROR" ;;
        "CRITICAL"|"4") echo "$LOG_CRITICAL" ;;
        *)
            # If it's a number, validate range
            if [[ "$level" =~ ^[0-4]$ ]]; then
                echo "$level"
            else
                echo "$DEFAULT_LOG_LEVEL"
            fi
            ;;
    esac
}

# Function: should_log
# Description: Check if message should be logged based on current log level
# Args: $1 - Message log level
# Returns: 0 if should log, 1 if should not log
should_log() {
    local message_level=$(validate_log_level "$1")

    if [[ $message_level -ge $LOG_LEVEL ]]; then
        return 0
    else
        return 1
    fi
}

# Function: get_log_level_name
# Description: Get human-readable log level name
# Args: $1 - Log level number
# Returns: Log level name
get_log_level_name() {
    local level=$(validate_log_level "$1")
    echo "${LOG_LEVEL_NAMES[$level]:-INFO}"
}

# Function: get_log_color
# Description: Get color code for log level
# Args: $1 - Log level number or name
# Returns: Color code
get_log_color() {
    local level=$(validate_log_level "$1")
    local level_name=$(get_log_level_name "$level")
    echo "${LOG_COLORS[$level_name]}"
}

# Function: format_log_message
# Description: Format log message with timestamp and metadata
# Args: $1 - Log level
#       $2 - Message
#       $3 - Script name (optional)
#       $4 - PID (optional)
# Returns: Formatted log message
format_log_message() {
    local level="$1"
    local message="$2"
    local script_name="${3:-$(basename "$0")}"
    local pid="${4:-$$}"
    local timestamp

    # Get formatted timestamp
    timestamp=$(date +"$LOG_FORMAT" 2>/dev/null || date)
    local level_name=$(get_log_level_name "$level")

    # Format: [TIMESTAMP] [LEVEL] [SCRIPT:PID] Message
    printf "[%s] [%s] [%s:%d] %s" "$timestamp" "$level_name" "$script_name" "$pid" "$message"
}

# Function: write_to_log_file
# Description: Write message to log file
# Args: $1 - Formatted log message
# Returns: 0 if successful, 1 if failed
write_to_log_file() {
    local message="$1"

    # Check if log file directory exists
    if [[ ! -d "$(dirname "$LOG_FILE")" ]]; then
        if check_root; then
            mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || return 1
            chmod 755 "$(dirname "$LOG_FILE")"
        else
            return 1
        fi
    fi

    # Rotate log if needed
    if [[ "$LOG_ROTATION" == "true" ]] && [[ -f "$LOG_FILE" ]]; then
        rotate_log_file
    fi

    # Write to log file
    echo "$message" >> "$LOG_FILE" 2>/dev/null || return 1
    return 0
}

# Function: write_to_syslog
# Description: Write message to syslog
# Args: $1 - Log level
#       $2 - Formatted log message
# Returns: 0 if successful, 1 if failed
write_to_syslog() {
    local level="$1"
    local message="$2"
    local level_name=$(get_log_level_name "$level")
    local tag="maintenance-suite"

    # Map log levels to syslog priorities
    case "$level_name" in
        "DEBUG") priority="debug" ;;
        "INFO") priority="info" ;;
        "WARN") priority="warning" ;;
        "ERROR") priority="err" ;;
        "CRITICAL") priority="crit" ;;
        *) priority="info" ;;
    esac

    # Check if logger command is available
    if command -v logger >/dev/null 2>&1; then
        logger -t "$tag" -p "user.$priority" "$message" 2>/dev/null
    else
        return 1
    fi
}

# Function: rotate_log_file
# Description: Rotate log file when it gets too large
# Returns: 0 if successful, 1 if failed
rotate_log_file() {
    if [[ ! -f "$LOG_FILE" ]]; then
        return 0
    fi

    # Check file size
    local file_size=$(stat -f%z "$LOG_FILE" 2>/dev/null || stat -c%s "$LOG_FILE" 2>/dev/null || echo 0)

    if [[ $file_size -lt $MAX_LOG_SIZE ]]; then
        return 0
    fi

    # Rotate logs
    for ((i=MAX_LOG_FILES-1; i>=1; i--)); do
        local old_file="${LOG_FILE}.${i}"
        local new_file="${LOG_FILE}.$((i+1))"

        if [[ -f "$old_file" ]]; then
            mv "$old_file" "$new_file" 2>/dev/null
        fi
    done

    # Move current log to .1
    mv "$LOG_FILE" "${LOG_FILE}.1" 2>/dev/null

    # Remove old log files beyond MAX_LOG_FILES
    rm -f "${LOG_FILE}.$((MAX_LOG_FILES+1))" 2>/dev/null

    return 0
}

# Function: log_message
# Description: Main logging function
# Args: $1 - Log level (number or string)
#       $2 - Message
# Returns: 0 if successful, 1 if failed
log_message() {
    local level="$1"
    local message="$2"

    # Validate and set log level
    local message_level=$(validate_log_level "$level")

    # Check if we should log this message
    if ! should_log "$message_level"; then
        return 0
    fi

    # Format message
    local formatted_message=$(format_log_message "$message_level" "$message")
    local level_name=$(get_log_level_name "$message_level")
    local color=$(get_log_color "$message_level")

    # Console output
    if [[ "$LOG_TO_CONSOLE" == "true" ]]; then
        echo -e "${color}${formatted_message}${RESET_COLOR}"
    fi

    # File output
    if [[ "$LOG_TO_FILE" == "true" ]]; then
        write_to_log_file "$formatted_message"
    fi

    # Syslog output
    if [[ "$LOG_TO_SYSLOG" == "true" ]]; then
        write_to_syslog "$message_level" "$message"
    fi

    return 0
}

# Function: log_debug
# Description: Log debug message
# Args: $1 - Message
log_debug() {
    log_message "$LOG_DEBUG" "$1"
}

# Function: log_info
# Description: Log info message
# Args: $1 - Message
log_info() {
    log_message "$LOG_INFO" "$1"
}

# Function: log_warn
# Description: Log warning message
# Args: $1 - Message
log_warn() {
    log_message "$LOG_WARN" "$1"
}

# Function: log_error
# Description: Log error message
# Args: $1 - Message
log_error() {
    log_message "$LOG_ERROR" "$1"
}

# Function: log_critical
# Description: Log critical message
# Args: $1 - Message
log_critical() {
    log_message "$LOG_CRITICAL" "$1"
}

# Function: log_with_context
# Description: Log message with additional context
# Args: $1 - Log level
#       $2 - Message
#       $3 - Context (function name, operation, etc.)
log_with_context() {
    local level="$1"
    local message="$2"
    local context="$3"

    if [[ -n "$context" ]]; then
        log_message "$level" "[$context] $message"
    else
        log_message "$level" "$message"
    fi
}

# Function: start_log_session
# Description: Mark the start of a logging session
# Args: $1 - Session description (optional)
start_log_session() {
    local session_description="${1:-Session started}"
    local timestamp=$(date +"$LOG_FORMAT")
    local hostname=$(hostname)
    local username=$(whoami 2>/dev/null || echo "unknown")

    log_info "=== Maintenance Suite Session Started ==="
    log_info "Host: $hostname"
    log_info "User: $username"
    log_info "Time: $timestamp"
    log_info "Description: $session_description"
    log_info "========================================"
}

# Function: end_log_session
# Description: Mark the end of a logging session
# Args: $1 - Exit code (optional)
end_log_session() {
    local exit_code="${1:-0}"
    local timestamp=$(date +"$LOG_FORMAT")

    if [[ $exit_code -eq 0 ]]; then
        log_info "Session completed successfully"
    else
        log_error "Session completed with errors (exit code: $exit_code)"
    fi

    log_info "Session ended: $timestamp"
    log_info "=== Maintenance Suite Session Ended ==="
}

# Function: configure_logging
# Description: Configure logging settings from config file or environment
# Args: $1 - Config file path (optional)
configure_logging() {
    local config_file="${1:-}"

    # Load config file if provided
    if [[ -n "$config_file" && -f "$config_file" ]]; then
        # Simple config loading - expects KEY=VALUE format
        while IFS='=' read -r key value; do
            # Skip comments and empty lines
            [[ $key =~ ^[[:space:]]*# ]] && continue
            [[ -z $key ]] && continue

            # Remove quotes from value
            value=$(echo "$value" | sed 's/^["'\'']\|["'\'']$//g')

            case "$key" in
                "LOG_LEVEL") LOG_LEVEL=$(validate_log_level "$value") ;;
                "LOG_FILE") LOG_FILE="$value" ;;
                "LOG_FORMAT") LOG_FORMAT="$value" ;;
                "LOG_TO_CONSOLE") LOG_TO_FILE="$value" ;;
                "LOG_TO_FILE") LOG_TO_FILE="$value" ;;
                "LOG_TO_SYSLOG") LOG_TO_SYSLOG="$value" ;;
                "MAX_LOG_SIZE") MAX_LOG_SIZE="$value" ;;
                "MAX_LOG_FILES") MAX_LOG_FILES="$value" ;;
                "LOG_ROTATION") LOG_ROTATION="$value" ;;
            esac
        done < "$config_file"
    fi

    # Validate log file directory
    if [[ "$LOG_TO_FILE" == "true" ]]; then
        local log_dir=$(dirname "$LOG_FILE")
        if [[ ! -d "$log_dir" ]]; then
            if check_root; then
                mkdir -p "$log_dir" 2>/dev/null || LOG_TO_FILE=false
            else
                LOG_TO_FILE=false
            fi
        fi
    fi
}

# Function: get_log_statistics
# Description: Get statistics about log files
# Returns: JSON-like statistics string
get_log_statistics() {
    local main_log_size=0
    local rotated_logs_size=0
    local log_file_count=0

    if [[ -f "$LOG_FILE" ]]; then
        main_log_size=$(stat -f%z "$LOG_FILE" 2>/dev/null || stat -c%s "$LOG_FILE" 2>/dev/null || echo 0)
        ((log_file_count++))
    fi

    # Count rotated logs
    for i in $(seq 1 "$MAX_LOG_FILES"); do
        local rotated_file="${LOG_FILE}.${i}"
        if [[ -f "$rotated_file" ]]; then
            local size=$(stat -f%z "$rotated_file" 2>/dev/null || stat -c%s "$rotated_file" 2>/dev/null || echo 0)
            rotated_logs_size=$((rotated_logs_size + size))
            ((log_file_count++))
        fi
    done

    local total_size=$((main_log_size + rotated_logs_size))

    cat << EOF
{
    "log_file": "$LOG_FILE",
    "current_log_size": $main_log_size,
    "rotated_logs_size": $rotated_logs_size,
    "total_size": $total_size,
    "log_file_count": $log_file_count,
    "max_log_size": $MAX_LOG_SIZE,
    "max_log_files": $MAX_LOG_FILES,
    "rotation_enabled": $LOG_ROTATION
}
EOF
}

# Function: search_logs
# Description: Search log files for patterns
# Args: $1 - Search pattern (regex)
#       $2 - Log level filter (optional)
#       $3 - Date filter (YYYY-MM-DD, optional)
# Returns: Matching log lines
search_logs() {
    local pattern="$1"
    local level_filter="${2:-}"
    local date_filter="${3:-}"

    local search_files=("$LOG_FILE")
    local grep_args=()

    # Add rotated logs to search
    for i in $(seq 1 "$MAX_LOG_FILES"); do
        local rotated_file="${LOG_FILE}.${i}"
        if [[ -f "$rotated_file" ]]; then
            search_files+=("$rotated_file")
        fi
    done

    # Build grep arguments
    grep_args+=("-n")  # Show line numbers
    grep_args+=("$pattern")

    # Apply filters
    if [[ -n "$level_filter" ]]; then
        grep_args+=("| grep '\\[$level_filter\\]'")
    fi

    if [[ -n "$date_filter" ]]; then
        grep_args+=("| grep '\\[$date_filter'")
    fi

    # Execute search
    for log_file in "${search_files[@]}"; do
        if [[ -f "$log_file" ]]; then
            echo "=== $log_file ==="
            eval "grep ${grep_args[*]}" "$log_file" 2>/dev/null || true
            echo
        fi
    done
}

# Function: tail_logs
# Description: Follow log file in real-time (like tail -f)
# Args: $1 - Number of lines to show initially (default: 10)
#       $2 - Filter pattern (optional)
tail_logs() {
    local lines="${1:-10}"
    local filter="${2:-}"

    if [[ -f "$LOG_FILE" ]]; then
        if [[ -n "$filter" ]]; then
            tail -n "$lines" -f "$LOG_FILE" | grep --line-buffered "$filter"
        else
            tail -n "$lines" -f "$LOG_FILE"
        fi
    else
        echo "Log file not found: $LOG_FILE"
        return 1
    fi
}

# Initialize logging system
configure_logging

# Export logging functions for use in other scripts
export -f log_message log_debug log_info log_warn log_error log_critical
export -f log_with_context start_log_session end_log_session
export -f configure_logging get_log_statistics search_logs tail_logs