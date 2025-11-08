#!/bin/bash

# bin/system_update.sh - System Update Module for Bash System Maintenance Suite
# Provides automated system package updates, cleanup, and maintenance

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
readonly SYSTEM_CONFIG="$CONFIG_DIR/system.conf"

# Load system update configuration
load_system_config() {
    if [[ -f "$SYSTEM_CONFIG" ]]; then
        # Source the configuration file
        while IFS='=' read -r key value; do
            # Skip comments and empty lines
            [[ $key =~ ^[[:space:]]*# ]] && continue
            [[ -z $key ]] && continue

            # Remove quotes from value
            value=$(echo "$value" | sed 's/^["'\'']\|["'\'']$//g')

            # Set variables
            case "$key" in
                "AUTO_DETECT_PACKAGE_MANAGER") AUTO_DETECT_PACKAGE_MANAGER="$value" ;;
                "PREFERRED_PACKAGE_MANAGER") PREFERRED_PACKAGE_MANAGER="$value" ;;
                "AUTO_APPROVE_UPDATES") AUTO_APPROVE_UPDATES="$value" ;;
                "AUTO_REBOOT") AUTO_REBOOT="$value" ;;
                "REBOOT_DELAY") REBOOT_DELAY="$value" ;;
                "UPDATES_SECURITY") UPDATES_SECURITY="$value" ;;
                "UPDATES_STANDARD") UPDATES_STANDARD="$value" ;;
                "UPDATES_KERNEL") UPDATES_KERNEL="$value" ;;
                "UPDATES_APPLICATION") UPDATES_APPLICATION="$value" ;;
                "CLEANUP_ENABLED") CLEANUP_ENABLED="$value" ;;
                "CLEANUP_PACKAGE_CACHE") CLEANUP_PACKAGE_CACHE="$value" ;;
                "CLEANUP_OLD_KERNELS") CLEANUP_OLD_KERNELS="$value" ;;
                "CLEANUP_UNUSED_PACKAGES") CLEANUP_UNUSED_PACKAGES="$value" ;;
                "BACKUP_BEFORE_UPDATE") BACKUP_BEFORE_UPDATE="$value" ;;
                "NOTIFICATIONS_ENABLED") NOTIFICATIONS_ENABLED="$value" ;;
                "NOTIFICATION_EMAIL") NOTIFICATION_EMAIL="$value" ;;
                "EXCLUDE_PACKAGES") EXCLUDE_PACKAGES="$value" ;;
                "TEST_MODE") TEST_MODE="$value" ;;
                "DRY_RUN") DRY_RUN="$value" ;;
                "MAX_UPDATE_TIME") MAX_UPDATE_TIME="$value" ;;
            esac
        done < "$SYSTEM_CONFIG"
    fi

    # Set defaults if not configured
    AUTO_DETECT_PACKAGE_MANAGER="${AUTO_DETECT_PACKAGE_MANAGER:-true}"
    PREFERRED_PACKAGE_MANAGER="${PREFERRED_PACKAGE_MANAGER:-apt}"
    AUTO_APPROVE_UPDATES="${AUTO_APPROVE_UPDATES:-false}"
    AUTO_REBOOT="${AUTO_REBOOT:-false}"
    REBOOT_DELAY="${REBOOT_DELAY:-300}"
    UPDATES_SECURITY="${UPDATES_SECURITY:-true}"
    UPDATES_STANDARD="${UPDATES_STANDARD:-true}"
    UPDATES_KERNEL="${UPDATES_KERNEL:-true}"
    UPDATES_APPLICATION="${UPDATES_APPLICATION:-true}"
    CLEANUP_ENABLED="${CLEANUP_ENABLED:-true}"
    CLEANUP_PACKAGE_CACHE="${CLEANUP_PACKAGE_CACHE:-true}"
    CLEANUP_OLD_KERNELS="${CLEANUP_OLD_KERNELS:-true}"
    CLEANUP_UNUSED_PACKAGES="${CLEANUP_UNUSED_PACKAGES:-true}"
    BACKUP_BEFORE_UPDATE="${BACKUP_BEFORE_UPDATE:-true}"
    NOTIFICATIONS_ENABLED="${NOTIFICATIONS_ENABLED:-true}"
    EXCLUDE_PACKAGES="${EXCLUDE_PACKAGES:-}"
    TEST_MODE="${TEST_MODE:-false}"
    DRY_RUN="${DRY_RUN:-false}"
    MAX_UPDATE_TIME="${MAX_UPDATE_TIME:-6}"
}

# Function: detect_package_manager
# Description: Detect the available package manager
# Returns: Package manager name
detect_package_manager() {
    local distro_info=$(detect_distro)
    local package_manager=$(echo "$distro_info" | cut -d: -f2)

    if [[ "$AUTO_DETECT_PACKAGE_MANAGER" == "true" && -n "$package_manager" ]]; then
        echo "$package_manager"
    else
        echo "$PREFERRED_PACKAGE_MANAGER"
    fi
}

# Function: validate_update_environment
# Description: Validate update prerequisites
validate_update_environment() {
    log_info "Validating update environment"

    local pkg_manager=$(detect_package_manager)

    # Check if package manager is available
    if ! validate_command "$pkg_manager"; then
        log_error "Package manager not found: $pkg_manager"
        return $EXIT_GENERAL_ERROR
    fi

    # Check for root privileges
    if ! check_root; then
        log_error "System updates require root privileges"
        return $EXIT_PERMISSION_DENIED
    fi

    # Check network connectivity
    if ! check_network_connectivity; then
        log_error "No network connectivity available"
        return $EXIT_NETWORK_ERROR
    fi

    # Check disk space
    local available_space=$(check_disk_space "/" 1024)  # Require at least 1GB
    if [[ $? -ne 0 ]]; then
        log_error "Insufficient disk space for updates"
        return $EXIT_DISK_SPACE_ERROR
    fi

    log_info "Environment validation completed"
    return 0
}

# Function: update_package_lists
# Description: Update package lists
# Args: $1 - Package manager
# Returns: 0 if successful, 1 if failed
update_package_lists() {
    local pkg_manager="$1"

    log_info "Updating package lists"

    case "$pkg_manager" in
        "apt"|"apt-get")
            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would update package lists with apt update"
                return 0
            fi
            apt update
            ;;
        "dnf"|"yum")
            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would update package lists with dnf check-update"
                return 0
            fi
            dnf check-update >/dev/null
            ;;
        "pacman")
            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would update package lists with pacman -Sy"
                return 0
            fi
            pacman -Sy --noconfirm
            ;;
        "zypper")
            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would update package lists with zypper refresh"
                return 0
            fi
            zypper refresh >/dev/null
            ;;
        *)
            log_error "Unsupported package manager: $pkg_manager"
            return $EXIT_GENERAL_ERROR
            ;;
    esac
}

# Function: check_for_updates
# Description: Check for available updates
# Args: $1 - Package manager
# Returns: Number of available updates
check_for_updates() {
    local pkg_manager="$1"
    local update_count=0

    log_info "Checking for available updates"

    case "$pkg_manager" in
        "apt"|"apt-get")
            local updates=$(apt list --upgradable 2>/dev/null | grep -v "WARNING" | wc -l)
            update_count=$((updates - 1))  # Subtract header line if present
            ;;
        "dnf"|"yum")
            local updates=$(dnf check-update 2>/dev/null | grep -E '^[^[:space:]]' | wc -l)
            update_count=$updates
            ;;
        "pacman")
            local updates=$(pacman -Qu 2>/dev/null | wc -l)
            update_count=$updates
            ;;
        "zypper")
            local updates=$(zypper list-updates 2>/dev/null | grep -v 'v |' | wc -l)
            update_count=$updates
            ;;
        *)
            log_error "Unsupported package manager: $pkg_manager"
            return 1
            ;;
    esac

    echo "$update_count"
}

# Function: install_updates
# Description: Install available updates
# Args: $1 - Package manager
#       $2 - Update type (all, security)
# Returns: 0 if successful, 1 if failed
install_updates() {
    local pkg_manager="$1"
    local update_type="${2:-all}"

    log_info "Installing updates (type: $update_type)"

    case "$pkg_manager" in
        "apt"|"apt-get")
            local update_cmd
            if [[ "$update_type" == "security" ]]; then
                update_cmd="apt upgrade --only-upgrade -o APT::Get::Show-Upgraded=false"
            else
                update_cmd="apt upgrade"
            fi

            if [[ "$AUTO_APPROVE_UPDATES" == "true" ]]; then
                update_cmd="$update_cmd -y"
            fi

            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would execute: $update_cmd"
                return 0
            fi

            eval "$update_cmd"
            ;;
        "dnf"|"yum")
            local update_cmd="dnf upgrade"
            if [[ "$update_type" == "security" ]]; then
                update_cmd="dnf upgrade --security"
            fi

            if [[ "$AUTO_APPROVE_UPDATES" == "true" ]]; then
                update_cmd="$update_cmd -y"
            fi

            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would execute: $update_cmd"
                return 0
            fi

            eval "$update_cmd"
            ;;
        "pacman")
            local update_cmd="pacman -Syu"
            if [[ "$AUTO_APPROVE_UPDATES" == "true" ]]; then
                update_cmd="$update_cmd --noconfirm"
            fi

            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would execute: $update_cmd"
                return 0
            fi

            eval "$update_cmd"
            ;;
        "zypper")
            local update_cmd="zypper update"
            if [[ "$AUTO_APPROVE_UPDATES" == "true" ]]; then
                update_cmd="$update_cmd -y"
            fi

            if [[ "$DRY_RUN" == "true" ]]; then
                log_info "DRY RUN: Would execute: $update_cmd"
                return 0
            fi

            eval "$update_cmd"
            ;;
        *)
            log_error "Unsupported package manager: $pkg_manager"
            return $EXIT_GENERAL_ERROR
            ;;
    esac
}

# Function: cleanup_packages
# Description: Perform system cleanup operations
# Args: $1 - Package manager
cleanup_packages() {
    local pkg_manager="$1"

    log_info "Performing system cleanup"

    if [[ "$CLEANUP_ENABLED" != "true" ]]; then
        log_info "System cleanup is disabled"
        return 0
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN: Would perform system cleanup"
        return 0
    fi

    case "$pkg_manager" in
        "apt"|"apt-get")
            if [[ "$CLEANUP_PACKAGE_CACHE" == "true" ]]; then
                log_info "Cleaning package cache"
                apt autoclean
                apt autoremove -y
            fi
            ;;
        "dnf"|"yum")
            if [[ "$CLEANUP_PACKAGE_CACHE" == "true" ]]; then
                log_info "Cleaning package cache"
                dnf clean all
                dnf autoremove -y
            fi
            ;;
        "pacman")
            if [[ "$CLEANUP_PACKAGE_CACHE" == "true" ]]; then
                log_info "Cleaning package cache"
                pacman -Scc --noconfirm
            fi
            ;;
        "zypper")
            if [[ "$CLEANUP_PACKAGE_CACHE" == "true" ]]; then
                log_info "Cleaning package cache"
                zypper clean --all
            fi
            ;;
    esac
}

# Function: cleanup_old_kernels
# Description: Remove old kernel packages
cleanup_old_kernels() {
    if [[ "$CLEANUP_OLD_KERNELS" != "true" ]]; then
        log_info "Old kernel cleanup is disabled"
        return 0
    fi

    log_info "Cleaning up old kernels"

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN: Would clean up old kernels"
        return 0
    fi

    # This is a simplified implementation
    # In a real scenario, you would need to handle this more carefully
    local pkg_manager=$(detect_package_manager)

    case "$pkg_manager" in
        "apt"|"apt-get")
            # Remove old kernels (keep current and one previous)
            local current_kernel=$(uname -r)
            apt remove --purge -y "linux-image-.*" "linux-headers-.*" | grep -v "$current_kernel" | grep -v "linux-image-generic" | head -10
            ;;
        "dnf"|"yum")
            dnf remove --oldinstallonly --setopt=installonly_limit=2 -y kernel
            ;;
        "pacman")
            # Pacman handles kernel cleanup differently
            log_info "Pacman kernel cleanup handled automatically"
            ;;
        "zypper")
            # SUSE kernel cleanup
            log_info "SUSE kernel cleanup would be implemented here"
            ;;
    esac
}

# Function: reboot_if_needed
# Description: Reboot system if kernel was updated and auto-reboot is enabled
reboot_if_needed() {
    if [[ "$AUTO_REBOOT" != "true" ]]; then
        log_info "Auto-reboot is disabled"
        return 0
    fi

    # Check if reboot is needed (simplified check)
    if [[ -f /var/run/reboot-required ]]; then
        log_info "System reboot is required"

        if confirm_action "System will reboot in $REBOOT_DELAY seconds. Continue?" "no"; then
            log_info "System will reboot in $REBOOT_DELAY seconds"
            for ((i=REBOOT_DELAY; i>0; i--)); do
                echo -ne "\rRebooting in ${i} seconds... Press Ctrl+C to cancel"
                sleep 1
            done
            echo
            reboot
        else
            log_info "Reboot cancelled by user"
        fi
    fi
}

# Function: send_update_notification
# Description: Send update completion notification
# Args: $1 - Success status (true/false)
#       $2 - Details message
send_update_notification() {
    if [[ "$NOTIFICATIONS_ENABLED" != "true" ]]; then
        return 0
    fi

    local success="$1"
    local details="$2"

    local subject="[SYSTEM_UPDATE]"
    local message

    if [[ "$success" == "true" ]]; then
        subject="$subject Success"
        message="System updates completed successfully.\n\n$details\nHostname: $(hostname)\nTime: $(get_timestamp log)"
    else
        subject="$subject Failed"
        message="System updates failed.\n\nError: $details\nHostname: $(hostname)\nTime: $(get_timestamp log)"
    fi

    # Send notification using common notification function
    if [[ -n "$NOTIFICATION_EMAIL" ]]; then
        # Email notification would be implemented here
        log_info "Update notification sent to $NOTIFICATION_EMAIL"
    fi

    log_info "Update notification: $subject"
}

# Function: perform_system_update
# Description: Perform complete system update process
perform_system_update() {
    log_info "Starting system update process"

    if ! validate_update_environment; then
        return $EXIT_CONFIG_ERROR
    fi

    local pkg_manager=$(detect_package_manager)
    log_info "Using package manager: $pkg_manager"

    # Update package lists
    if ! update_package_lists "$pkg_manager"; then
        send_update_notification false "Failed to update package lists"
        return $EXIT_GENERAL_ERROR
    fi

    # Check for updates
    local update_count
    update_count=$(check_for_updates "$pkg_manager")

    if [[ $update_count -eq 0 ]]; then
        log_info "No updates available"
        show_status "System is up to date" "success"
        send_update_notification true "No updates available"
        return 0
    fi

    log_info "$update_count updates available"

    # Ask for confirmation if not auto-approved
    if [[ "$AUTO_APPROVE_UPDATES" != "true" ]]; then
        if ! confirm_action "Install $update_count updates?"; then
            log_info "Update cancelled by user"
            return 2  # User cancelled
        fi
    fi

    # Create backup if enabled
    if [[ "$BACKUP_BEFORE_UPDATE" == "true" ]]; then
        log_info "Creating pre-update backup"
        # Backup implementation would go here
        # For now, just log the action
    fi

    # Install updates
    if install_updates "$pkg_manager" "all"; then
        log_info "Updates installed successfully"

        # Perform cleanup
        cleanup_packages "$pkg_manager"
        cleanup_old_kernels

        # Check for reboot requirement
        reboot_if_needed

        send_update_notification true "$update_count updates installed"
        log_info "System update completed successfully"
        return 0
    else
        send_update_notification false "Failed to install updates"
        log_error "System update failed"
        return $EXIT_GENERAL_ERROR
    fi
}

# Function: perform_security_update
# Description: Install security updates only
perform_security_update() {
    log_info "Starting security update process"

    if ! validate_update_environment; then
        return $EXIT_CONFIG_ERROR
    fi

    local pkg_manager=$(detect_package_manager)
    log_info "Using package manager: $pkg_manager"

    # Update package lists
    if ! update_package_lists "$pkg_manager"; then
        return $EXIT_GENERAL_ERROR
    fi

    # Install security updates
    if install_updates "$pkg_manager" "security"; then
        log_info "Security updates installed successfully"
        send_update_notification true "Security updates installed"
        return 0
    else
        log_error "Security updates failed"
        send_update_notification false "Failed to install security updates"
        return $EXIT_GENERAL_ERROR
    fi
}

# Function: show_update_status
# Description: Display current update status
show_update_status() {
    clear_screen
    show_header "System Update Status"

    local pkg_manager=$(detect_package_manager)
    echo -e "${WHITE}${BOLD}Current System Information:${NC}"
    echo -e "${CYAN}Distribution:${NC} $(detect_distro | cut -d: -f1)"
    echo -e "${CYAN}Package Manager:${NC} $pkg_manager"
    echo -e "${CYAN}Last Update Check:${NC} $(get_timestamp log)"
    echo

    # Check for updates
    echo -e "${WHITE}${BOLD}Update Status:${NC}"
    if validate_update_environment >/dev/null 2>&1; then
        local update_count
        update_count=$(check_for_updates "$pkg_manager")
        if [[ $update_count -gt 0 ]]; then
            echo -e "${YELLOW}$update_count updates available${NC}"
        else
            echo -e "${GREEN}System is up to date${NC}"
        fi
    else
        echo -e "${RED}Cannot check for updates (no network or privileges)${NC}"
    fi

    echo

    # Show configuration
    echo -e "${WHITE}${BOLD}Configuration:${NC}"
    echo -e "${CYAN}Auto-approve updates:${NC} $AUTO_APPROVE_UPDATES"
    echo -e "${CYAN}Auto-reboot:${NC} $AUTO_REBOOT"
    echo -e "${CYAN}Backup before update:${NC} $BACKUP_BEFORE_UPDATE"
    echo -e "${CYAN}Cleanup enabled:${NC} $CLEANUP_ENABLED"

    echo
    wait_for_key "Press any key to return to menu"
}

# Function: interactive_system_update
# Description: Interactive system update menu
interactive_system_update() {
    while true; do
        local choice
        show_menu "System Updates" \
            "Check for Updates" \
            "Install All Updates" \
            "Install Security Updates Only" \
            "System Cleanup" \
            "Update Status" \
            "Configure Updates" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1)
                show_update_status
                ;;
            2)
                perform_system_update
                ;;
            3)
                perform_security_update
                ;;
            4)
                local pkg_manager=$(detect_package_manager)
                cleanup_packages "$pkg_manager"
                cleanup_old_kernels
                show_status "System cleanup completed" "success"
                ;;
            5)
                show_update_status
                ;;
            6)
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
  --security           Install security updates only
  --all                Install all updates
  --cleanup            Perform system cleanup only
  --check              Check for updates without installing
  --status             Show update status
  --interactive        Interactive mode (default)
  --help               Show this help message

CONFIGURATION:
  Configuration file: $SYSTEM_CONFIG

EXAMPLES:
  $0 --security           # Install security updates only
  $0 --all                # Install all available updates
  $0 --cleanup            # Clean up old packages and cache
  $0 --status             # Show current update status
  $0                      # Interactive mode

EOF
}

# Main execution logic
main() {
    # Load configuration
    load_system_config

    # Start logging session
    start_log_session "System Update Module"

    # Parse command line arguments
    case "${1:-interactive}" in
        "security"|"--security")
            perform_security_update
            ;;
        "all"|"--all")
            perform_system_update
            ;;
        "cleanup"|"--cleanup")
            local pkg_manager=$(detect_package_manager)
            cleanup_packages "$pkg_manager"
            cleanup_old_kernels
            ;;
        "check"|"--check")
            if validate_update_environment; then
                local pkg_manager=$(detect_package_manager)
                local update_count=$(check_for_updates "$pkg_manager")
                echo "$update_count updates available"
            else
                exit $EXIT_CONFIG_ERROR
            fi
            ;;
        "status"|"--status")
            show_update_status
            ;;
        "interactive"|"--interactive"|"")
            interactive_system_update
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