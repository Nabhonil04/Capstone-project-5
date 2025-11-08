#!/bin/bash

# lib/common.sh - Common utility functions for Bash System Maintenance Suite
# Provides shared utility functions used across all modules

# Global variables (define only once using a flag)
if [[ -z "${COMMON_SH_LOADED:-}" ]]; then
    readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    readonly LIB_DIR="$(dirname "$SCRIPT_DIR")"
    readonly PROJECT_ROOT="$(dirname "$LIB_DIR")"
    readonly CONFIG_DIR="$PROJECT_ROOT/config"
    readonly LOG_DIR="/var/log/maintenance-suite"
    readonly TEMP_DIR="/tmp/maintenance-suite"
    
    # Exit codes
    readonly EXIT_SUCCESS=0
    readonly EXIT_GENERAL_ERROR=1
    readonly EXIT_CONFIG_ERROR=2
    readonly EXIT_PERMISSION_DENIED=3
    readonly EXIT_DISK_SPACE_ERROR=4
    readonly EXIT_NETWORK_ERROR=5
    readonly EXIT_VERIFICATION_FAILED=6
    
    # Colors for output
    readonly RED='\033[0;31m'
    readonly GREEN='\033[0;32m'
    readonly YELLOW='\033[1;33m'
    readonly BLUE='\033[0;34m'
    readonly PURPLE='\033[0;35m'
    readonly CYAN='\033[0;36m'
    readonly WHITE='\033[1;37m'
    readonly NC='\033[0m' # No Color
    
    # Logging levels
    readonly LOG_DEBUG=0
    readonly LOG_INFO=1
    readonly LOG_WARN=2
    readonly LOG_ERROR=3
    readonly LOG_CRITICAL=4
    
    # Mark as loaded
    readonly COMMON_SH_LOADED=1
fi

# Current log level (can be overridden by config)
LOG_LEVEL=${LOG_LEVEL:-$LOG_INFO}

# Function: check_root
# Description: Check if script is running with root/sudo privileges
# Returns: 0 if root, 1 if not root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        return 0
    else
        return 1
    fi
}

# Function: require_root
# Description: Exit with error if not running as root
require_root() {
    if ! check_root; then
        echo -e "${RED}Error: This script requires root privileges. Please run with sudo.${NC}" >&2
        exit $EXIT_PERMISSION_DENIED
    fi
}

# Function: detect_distro
# Description: Detect Linux distribution and package manager
# Returns: Distribution name and package manager
detect_distro() {
    local distro=""
    local package_manager=""

    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        distro="$ID"
    elif command -v lsb_release >/dev/null 2>&1; then
        distro=$(lsb_release -si | tr '[:upper:]' '[:lower:]')
    elif [[ -f /etc/redhat-release ]]; then
        distro="rhel"
    elif [[ -f /etc/debian_version ]]; then
        distro="debian"
    fi

    # Detect package manager
    if command -v apt >/dev/null 2>&1; then
        package_manager="apt"
    elif command -v apt-get >/dev/null 2>&1; then
        package_manager="apt-get"
    elif command -v dnf >/dev/null 2>&1; then
        package_manager="dnf"
    elif command -v yum >/dev/null 2>&1; then
        package_manager="yum"
    elif command -v pacman >/dev/null 2>&1; then
        package_manager="pacman"
    elif command -v zypper >/dev/null 2>&1; then
        package_manager="zypper"
    else
        package_manager="unknown"
    fi

    echo "$distro:$package_manager"
}

# Function: check_disk_space
# Description: Check available disk space for a directory
# Args: $1 - Directory path (optional, defaults to /)
#       $2 - Required space in MB (optional)
# Returns: Available space in MB
check_disk_space() {
    local path="${1:-/}"
    local required_space="${2:-0}"
    local available_space

    # Get available space in MB
    available_space=$(df -m "$path" | awk 'NR==2 {print $4}')

    if [[ -n "$required_space" && "$required_space" -gt 0 ]]; then
        if [[ "$available_space" -lt "$required_space" ]]; then
            echo "Insufficient disk space: ${available_space}MB available, ${required_space}MB required"
            return $EXIT_DISK_SPACE_ERROR
        fi
    fi

    echo "$available_space"
}

# Function: create_temp_dir
# Description: Create a secure temporary directory
# Args: $1 - Optional name prefix (default: maintenance)
# Returns: Path to created temporary directory
create_temp_dir() {
    local prefix="${1:-maintenance}"
    local temp_path="$TEMP_DIR/$prefix-$$"

    mkdir -p "$temp_path" || {
        echo "Failed to create temporary directory: $temp_path" >&2
        return $EXIT_GENERAL_ERROR
    }

    chmod 700 "$temp_path"
    echo "$temp_path"
}

# Function: cleanup_temp
# Description: Clean up temporary files and directories
# Args: $1 - Path to clean up (optional, cleans all if not provided)
cleanup_temp() {
    local path="${1:-$TEMP_DIR}"

    if [[ -d "$path" ]]; then
        rm -rf "$path"
    fi
}

# Function: validate_path
# Description: Validate and sanitize file paths
# Args: $1 - Path to validate
#       $2 - Allow directory traversal (true/false, default: false)
# Returns: 0 if valid, 1 if invalid
validate_path() {
    local path="$1"
    local allow_traversal="${2:-false}"

    # Check for null bytes
    if [[ "$path" =~ $'\0' ]]; then
        return 1
    fi

    # Check for directory traversal attempts
    if [[ "$allow_traversal" != "true" ]]; then
        if [[ "$path" =~ \.\./|^\.\./|/\.\./|/\.\./$ ]]; then
            return 1
        fi
    fi

    # Check for null input
    if [[ -z "$path" ]]; then
        return 1
    fi

    return 0
}

# Function: sanitize_path
# Description: Sanitize a file path by removing dangerous characters
# Args: $1 - Path to sanitize
# Returns: Sanitized path
sanitize_path() {
    local path="$1"
    # Remove dangerous characters and sequences
    echo "$path" | sed 's|//|/g; s|/\./|/|g; s|/$||; s|^/||' | tr -s '/'
}

# Function: get_timestamp
# Description: Generate formatted timestamps
# Args: $1 - Format (default: standard)
#       $2 - Custom format string
# Returns: Formatted timestamp
get_timestamp() {
    local format="${1:-standard}"
    local custom_format="$2"

    case "$format" in
        "iso")
            date -u +"%Y-%m-%dT%H:%M:%SZ"
            ;;
        "filename")
            date +"%Y%m%d_%H%M%S"
            ;;
        "log")
            date +"%Y-%m-%d %H:%M:%S"
            ;;
        "custom")
            if [[ -n "$custom_format" ]]; then
                date +"$custom_format"
            else
                date +"%Y-%m-%d %H:%M:%S"
            fi
            ;;
        *)
            date +"%Y-%m-%d %H:%M:%S"
            ;;
    esac
}

# Function: send_notification
# Description: Unified notification system
# Args: $1 - Message
#       $2 - Severity (info, warning, error, critical)
#       $3 - Method (console, email, both)
# Returns: 0 if successful, 1 if failed
send_notification() {
    local message="$1"
    local severity="${2:-info}"
    local method="${3:-console}"
    local timestamp=$(get_timestamp log)

    case "$method" in
        "console"|"both")
            case "$severity" in
                "info")
                    echo -e "${GREEN}[INFO]${NC} $message"
                    ;;
                "warning")
                    echo -e "${YELLOW}[WARN]${NC} $message"
                    ;;
                "error")
                    echo -e "${RED}[ERROR]${NC} $message" >&2
                    ;;
                "critical")
                    echo -e "${RED}[CRITICAL]${NC} $message" >&2
                    ;;
                *)
                    echo -e "${WHITE}[INFO]${NC} $message"
                    ;;
            esac
            ;;
    esac

    # If logger function is available, use it
    if command -v log_message >/dev/null 2>&1; then
        log_message "$severity" "$message"
    fi

    return 0
}

# Function: validate_command
# Description: Check if a command exists and is executable
# Args: $1 - Command name
# Returns: 0 if command exists, 1 if not
validate_command() {
    local cmd="$1"

    if command -v "$cmd" >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Function: require_commands
# Description: Check if multiple commands exist, exit if any missing
# Args: $@ - List of required commands
require_commands() {
    local missing_commands=()

    for cmd in "$@"; do
        if ! validate_command "$cmd"; then
            missing_commands+=("$cmd")
        fi
    done

    if [[ ${#missing_commands[@]} -gt 0 ]]; then
        echo -e "${RED}Error: Missing required commands: ${missing_commands[*]}${NC}" >&2
        exit $EXIT_GENERAL_ERROR
    fi
}

# Function: get_file_size
# Description: Get file size in human-readable format
# Args: $1 - File path
# Returns: File size with unit
get_file_size() {
    local file="$1"

    if [[ -f "$file" ]]; then
        ls -lh "$file" | awk '{print $5}'
    else
        echo "0B"
    fi
}

# Function: human_readable_size
# Description: Convert bytes to human-readable format
# Args: $1 - Size in bytes
# Returns: Human-readable size
human_readable_size() {
    local bytes=$1
    local units=("B" "KB" "MB" "GB" "TB")
    local unit=0

    while [[ $bytes -ge 1024 && $unit -lt $((${#units[@]} - 1)) ]]; do
        bytes=$((bytes / 1024))
        ((unit++))
    done

    echo "${bytes}${units[$unit]}"
}

# Function: is_service_running
# Description: Check if a systemd service is running
# Args: $1 - Service name
# Returns: 0 if running, 1 if not running
is_service_running() {
    local service="$1"

    if validate_command systemctl; then
        systemctl is-active --quiet "$service"
    elif validate_command service; then
        service "$service" status >/dev/null 2>&1
    else
        # Fallback: check for process
        pgrep "$service" >/dev/null
    fi
}

# Function: get_system_info
# Description: Get basic system information
# Returns: JSON-like string with system info
get_system_info() {
    local distro_info=$(detect_distro)
    local distro=$(echo "$distro_info" | cut -d: -f1)
    local package_manager=$(echo "$distro_info" | cut -d: -f2)
    local kernel=$(uname -r)
    local arch=$(uname -m)
    local uptime=$(uptime -p 2>/dev/null || uptime)
    local memory=$(free -h | awk 'NR==2{printf "%.1f/%.1fGB (%.0f%%)", $3,$2,$3*100/$2}')

    cat << EOF
{
    "distribution": "$distro",
    "package_manager": "$package_manager",
    "kernel": "$kernel",
    "architecture": "$arch",
    "uptime": "$uptime",
    "memory": "$memory"
}
EOF
}

# Function: check_network_connectivity
# Description: Check basic network connectivity
# Args: $1 - Host to ping (default: 8.8.8.8)
# Returns: 0 if connected, 1 if not
check_network_connectivity() {
    local host="${1:-8.8.8.8}"
    local timeout=5

    if validate_command ping; then
        ping -c 1 -W "$timeout" "$host" >/dev/null 2>&1
    else
        # Fallback: try to connect to HTTP
        if validate_command curl; then
            curl -s --connect-timeout "$timeout" --max-time "$timeout" "http://$host" >/dev/null 2>&1
        else
            return 1
        fi
    fi
}

# Function: is_monitoring_running
# Description: Check if log monitoring daemon is running
# Returns: 0 if running, 1 if not
# Note: This is a stub - the actual function is in log_monitor.sh
# This allows maintenance_menu.sh to check status even if log_monitor.sh isn't loaded
is_monitoring_running() {
    # Check if the actual function exists (from log_monitor.sh)
    if declare -f is_monitoring_running_actual >/dev/null 2>&1; then
        is_monitoring_running_actual
        return $?
    fi
    
    # Fallback: check for monitoring process
    local pid_file="/var/run/maintenance-monitor.pid"
    if [[ -f "$pid_file" ]]; then
        local pid=$(cat "$pid_file" 2>/dev/null)
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
    fi
    
    # Check for process by name
    if command -v pgrep >/dev/null 2>&1; then
        if pgrep -f "log_monitor.sh.*--daemon" >/dev/null 2>&1; then
            return 0
        fi
    fi
    
    return 1
}

# Function: version_compare
# Description: Compare two version strings
# Args: $1 - Version 1
#       $2 - Version 2
# Returns: 0 if equal, 1 if v1 > v2, 2 if v1 < v2
version_compare() {
    local v1="$1"
    local v2="$2"

    if [[ "$v1" == "$v2" ]]; then
        return 0
    fi

    # Simple version comparison
    if [[ $(echo -e "$v1\n$v2" | sort -V | head -n1) == "$v1" ]]; then
        return 2  # v1 < v2
    else
        return 1  # v1 > v2
    fi
}

# Function: cleanup_on_exit
# Description: Cleanup function to be called on script exit
cleanup_on_exit() {
    cleanup_temp
    # Add any other cleanup tasks here
}

# Set up cleanup trap
trap cleanup_on_exit EXIT

# Function: signal_handler
# Description: Handle interruption signals gracefully
signal_handler() {
    local signal=$1
    echo -e "\n${YELLOW}Received signal $signal, cleaning up...${NC}"
    cleanup_on_exit
    exit 130
}

# Set up signal handlers
trap 'signal_handler SIGINT' SIGINT
trap 'signal_handler SIGTERM' SIGTERM

# Initialize
if [[ ! -d "$TEMP_DIR" ]]; then
    mkdir -p "$TEMP_DIR" 2>/dev/null || true
fi

if [[ ! -d "$LOG_DIR" ]] && check_root; then
    mkdir -p "$LOG_DIR" 2>/dev/null || true
    chmod 755 "$LOG_DIR"
fi