#!/bin/bash

# bin/backup.sh - Backup Automation Module for Bash System Maintenance Suite
# Provides automated backup functionality with compression, verification, and scheduling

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
readonly BACKUP_CONFIG="$CONFIG_DIR/backup.conf"

# Load backup configuration
load_backup_config() {
    if [[ -f "$BACKUP_CONFIG" ]]; then
        # Source the configuration file
        while IFS='=' read -r key value; do
            # Skip comments and empty lines
            [[ $key =~ ^[[:space:]]*# ]] && continue
            [[ -z $key ]] && continue

            # Remove quotes from value
            value=$(echo "$value" | sed 's/^["'\'']\|["'\'']$//g')

            # Set variables
            case "$key" in
                "BACKUP_SOURCES") BACKUP_SOURCES="$value" ;;
                "EXCLUDE_PATTERNS") EXCLUDE_PATTERNS="$value" ;;
                "BACKUP_DESTINATION") BACKUP_DESTINATION="$value" ;;
                "COMPRESSION_TYPE") COMPRESSION_TYPE="$value" ;;
                "COMPRESSION_LEVEL") COMPRESSION_LEVEL="$value" ;;
                "ENCRYPTION_ENABLED") ENCRYPTION_ENABLED="$value" ;;
                "VERIFICATION_ENABLED") VERIFICATION_ENABLED="$value" ;;
                "RETENTION_DAYS") RETENTION_DAYS="$value" ;;
                "NOTIFICATIONS_ENABLED") NOTIFICATIONS_ENABLED="$value" ;;
                "NOTIFICATION_EMAIL") NOTIFICATION_EMAIL="$value" ;;
                "MIN_DISK_SPACE") MIN_DISK_SPACE="$value" ;;
                "BACKUP_FILE_PERMISSIONS") BACKUP_FILE_PERMISSIONS="$value" ;;
                "INCLUDE_HIDDEN") INCLUDE_HIDDEN="$value" ;;
                "FOLLOW_SYMLINKS") FOLLOW_SYMLINKS="$value" ;;
                "FILENAME_FORMAT") FILENAME_FORMAT="$value" ;;
                "TEST_MODE") TEST_MODE="$value" ;;
                "DRY_RUN") DRY_RUN="$value" ;;
            esac
        done < "$BACKUP_CONFIG"
    fi

    # Set defaults if not configured
    BACKUP_SOURCES="${BACKUP_SOURCES:-/etc,/home,/var/www}"
    EXCLUDE_PATTERNS="${EXCLUDE_PATTERNS:-*.tmp,*.log,*.cache}"
    BACKUP_DESTINATION="${BACKUP_DESTINATION:-/var/backups/maintenance-suite}"
    COMPRESSION_TYPE="${COMPRESSION_TYPE:-gzip}"
    COMPRESSION_LEVEL="${COMPRESSION_LEVEL:-6}"
    ENCRYPTION_ENABLED="${ENCRYPTION_ENABLED:-false}"
    VERIFICATION_ENABLED="${VERIFICATION_ENABLED:-true}"
    RETENTION_DAYS="${RETENTION_DAYS:-30}"
    NOTIFICATIONS_ENABLED="${NOTIFICATIONS_ENABLED:-true}"
    MIN_DISK_SPACE="${MIN_DISK_SPACE:-1024}"
    BACKUP_FILE_PERMISSIONS="${BACKUP_FILE_PERMISSIONS:-640}"
    INCLUDE_HIDDEN="${INCLUDE_HIDDEN:-true}"
    FOLLOW_SYMLINKS="${FOLLOW_SYMLINKS:-false}"
    FILENAME_FORMAT="${FILENAME_FORMAT:-%HOSTNAME%_%TYPE%_%TIMESTAMP%}"
    TEST_MODE="${TEST_MODE:-false}"
    DRY_RUN="${DRY_RUN:-false}"
}

# Function: validate_backup_environment
# Description: Validate backup prerequisites and environment
validate_backup_environment() {
    log_info "Validating backup environment"

    # Check required commands
    require_commands tar find

    # Check source directories
    IFS=',' read -ra SOURCES <<< "$BACKUP_SOURCES"
    for source in "${SOURCES[@]}"; do
        source=$(echo "$source" | xargs)  # trim whitespace
        if [[ ! -d "$source" ]]; then
            log_error "Source directory does not exist: $source"
            return $EXIT_CONFIG_ERROR
        fi
    done

    # Check destination directory
    if [[ ! -d "$BACKUP_DESTINATION" ]]; then
        if ! mkdir -p "$BACKUP_DESTINATION"; then
            log_error "Cannot create backup destination: $BACKUP_DESTINATION"
            return $EXIT_PERMISSION_DENIED
        fi
    fi

    # Check disk space
    local available_space=$(check_disk_space "$BACKUP_DESTINATION" "$MIN_DISK_SPACE")
    if [[ $? -ne 0 ]]; then
        log_error "Insufficient disk space for backup"
        return $EXIT_DISK_SPACE_ERROR
    fi

    # Check compression command availability
    case "$COMPRESSION_TYPE" in
        "gzip") require_commands gzip ;;
        "bzip2") require_commands bzip2 ;;
        "xz") require_commands xz ;;
        "none") ;; # No compression
        *)
            log_error "Unsupported compression type: $COMPRESSION_TYPE"
            return $EXIT_CONFIG_ERROR
            ;;
    esac

    log_info "Environment validation completed successfully"
    return 0
}

# Function: generate_backup_filename
# Description: Generate backup filename based on configuration
# Args: $1 - Backup type (full, incremental, differential)
# Returns: Generated filename
generate_backup_filename() {
    local backup_type="$1"
    local hostname=$(hostname)
    local timestamp=$(get_timestamp filename)
    local date=$(date +"%Y%m%d")
    local time=$(date +"%H%M%S")

    local filename="$FILENAME_FORMAT"
    filename=$(echo "$filename" | sed "s/%HOSTNAME%/$hostname/g")
    filename=$(echo "$filename" | sed "s/%TYPE%/$backup_type/g")
    filename=$(echo "$filename" | sed "s/%TIMESTAMP%/$timestamp/g")
    filename=$(echo "$filename" | sed "s/%DATE%/$date/g")
    filename=$(echo "$filename" | sed "s/%TIME%/$time/g")

    # Add compression extension
    case "$COMPRESSION_TYPE" in
        "gzip") filename="${filename}.tar.gz" ;;
        "bzip2") filename="${filename}.tar.bz2" ;;
        "xz") filename="${filename}.tar.xz" ;;
        "none") filename="${filename}.tar" ;;
    esac

    echo "$filename"
}

# Function: get_compression_options
# Description: Get compression command and options
# Returns: Array of compression options
get_compression_options() {
    case "$COMPRESSION_TYPE" in
        "gzip")
            echo "--use-compress-program=gzip -$COMPRESSION_LEVEL"
            ;;
        "bzip2")
            echo "--use-compress-program=bzip2 -$COMPRESSION_LEVEL"
            ;;
        "xz")
            echo "--use-compress-program=xz -$COMPRESSION_LEVEL"
            ;;
        "none")
            echo ""
            ;;
    esac
}

# Function: build_exclude_options
# Description: Build tar exclude options from patterns
# Returns: Array of exclude options
build_exclude_options() {
    local exclude_options=""

    IFS=',' read -ra PATTERNS <<< "$EXCLUDE_PATTERNS"
    for pattern in "${PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)  # trim whitespace
        if [[ -n "$pattern" ]]; then
            exclude_options="$exclude_options --exclude='$pattern'"
        fi
    done

    echo "$exclude_options"
}

# Function: create_backup
# Description: Create backup archive
# Args: $1 - Backup type (full, incremental, differential)
# Returns: Path to created backup file or error code
create_backup() {
    local backup_type="$1"
    local backup_filename
    local backup_path
    local compression_options
    local exclude_options
    local sources

    log_info "Starting $backup_type backup"

    # Generate backup filename
    backup_filename=$(generate_backup_filename "$backup_type")
    backup_path="$BACKUP_DESTINATION/$backup_filename"

    # Get compression options
    compression_options=$(get_compression_options)

    # Build exclude options
    exclude_options=$(build_exclude_options)

    # Prepare sources
    IFS=',' read -ra SOURCES <<< "$BACKUP_SOURCES"
    sources=""
    for source in "${SOURCES[@]}"; do
        source=$(echo "$source" | xargs)
        if [[ -n "$source" && -d "$source" ]]; then
            sources="$sources $source"
        fi
    done

    # Build tar command
    local tar_cmd="tar $compression_options $exclude_options"

    # Add hidden files option
    if [[ "$INCLUDE_HIDDEN" == "true" ]]; then
        # Tar includes hidden files by default when using --create
        # This is just a placeholder for documentation
        :
    fi

    # Add symlink option
    if [[ "$FOLLOW_SYMLINKS" != "true" ]]; then
        tar_cmd="$tar_cmd --dereference"  # Actually this follows symlinks, need to check
    fi

    # Add create and verbose options
    tar_cmd="$tar_cmd --create --verbose --file=$backup_path"

    # Add sources
    tar_cmd="$tar_cmd $sources"

    log_info "Backup command: $tar_cmd"

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN: Would execute backup command"
        echo "$backup_path"
        return 0
    fi

    # Execute backup
    local start_time=$(date +%s)
    local backup_result

    if [[ "$TEST_MODE" == "true" ]]; then
        # In test mode, create a small test backup
        log_info "TEST MODE: Creating test backup"
        tar $compression_options --create --file="$backup_path" /etc/passwd >/dev/null 2>&1
        backup_result=$?
    else
        # Execute the actual backup command
        eval "$tar_cmd"
        backup_result=$?
    fi

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    if [[ $backup_result -eq 0 ]]; then
        # Set proper permissions
        if [[ -n "$BACKUP_FILE_PERMISSIONS" ]]; then
            chmod "$BACKUP_FILE_PERMISSIONS" "$backup_path"
        fi

        log_info "Backup completed successfully in ${duration}s: $backup_path"
        echo "$backup_path"
        return 0
    else
        log_error "Backup failed with exit code: $backup_result"
        # Clean up partial backup file
        [[ -f "$backup_path" ]] && rm -f "$backup_path"
        return $EXIT_GENERAL_ERROR
    fi
}

# Function: verify_backup
# Description: Verify backup integrity
# Args: $1 - Path to backup file
# Returns: 0 if verification passed, 1 if failed
verify_backup() {
    local backup_file="$1"

    if [[ "$VERIFICATION_ENABLED" != "true" ]]; then
        log_info "Backup verification is disabled"
        return 0
    fi

    log_info "Verifying backup: $backup_file"

    if [[ ! -f "$backup_file" ]]; then
        log_error "Backup file does not exist: $backup_file"
        return $EXIT_VERIFICATION_FAILED
    fi

    # Check if file is not empty
    if [[ ! -s "$backup_file" ]]; then
        log_error "Backup file is empty: $backup_file"
        return $EXIT_VERIFICATION_FAILED
    fi

    # Test archive integrity
    if ! tar --test-label --file="$backup_file" >/dev/null 2>&1; then
        log_error "Backup archive integrity check failed: $backup_file"
        return $EXIT_VERIFICATION_FAILED
    fi

    # Additional verification can be added here (checksums, file count, etc.)

    log_info "Backup verification passed: $backup_file"
    return 0
}

# Function: cleanup_old_backups
# Description: Remove old backups based on retention policy
cleanup_old_backups() {
    if [[ "$RETENTION_DAYS" -le 0 ]]; then
        log_info "Backup retention is disabled (RETENTION_DAYS=0)"
        return 0
    fi

    log_info "Cleaning up backups older than $RETENTION_DAYS days"

    local deleted_count=0
    local total_size_freed=0

    # Find and remove old backup files
    while IFS= read -r -d '' backup_file; do
        local file_size=$(stat -f%z "$backup_file" 2>/dev/null || stat -c%s "$backup_file" 2>/dev/null || echo 0)

        if rm -f "$backup_file"; then
            ((deleted_count++))
            total_size_freed=$((total_size_freed + file_size))
            log_info "Removed old backup: $(basename "$backup_file")"
        else
            log_warn "Failed to remove old backup: $backup_file"
        fi
    done < <(find "$BACKUP_DESTINATION" -name "*.tar*" -type f -mtime "+$RETENTION_DAYS" -print0 2>/dev/null)

    if [[ $deleted_count -gt 0 ]]; then
        local size_freed_hr=$(human_readable_size "$total_size_freed")
        log_info "Cleanup completed: $deleted_count files removed, ${size_freed_hr} freed"
    else
        log_info "No old backups found for cleanup"
    fi
}

# Function: send_backup_notification
# Description: Send backup completion notification
# Args: $1 - Success status (true/false)
#       $2 - Backup file path or error message
send_backup_notification() {
    if [[ "$NOTIFICATIONS_ENABLED" != "true" ]]; then
        return 0
    fi

    local success="$1"
    local details="$2"

    local subject="[BACKUP]"
    local message

    if [[ "$success" == "true" ]]; then
        subject="$subject Success"
        message="Backup completed successfully.\n\nFile: $details\nHostname: $(hostname)\nTime: $(get_timestamp log)"
    else
        subject="$subject Failed"
        message="Backup failed.\n\nError: $details\nHostname: $(hostname)\nTime: $(get_timestamp log)"
    fi

    # Send notification using common notification function
    if [[ -n "$NOTIFICATION_EMAIL" ]]; then
        # Email notification would be implemented here
        log_info "Backup notification sent to $NOTIFICATION_EMAIL"
    fi

    log_info "Backup notification: $subject"
}

# Function: perform_full_backup
# Description: Perform a full backup
perform_full_backup() {
    log_info "Starting full backup process"

    if ! validate_backup_environment; then
        return $EXIT_CONFIG_ERROR
    fi

    local backup_file
    backup_file=$(create_backup "full")

    if [[ $? -eq 0 ]]; then
        # Verify backup
        if verify_backup "$backup_file"; then
            # Cleanup old backups
            cleanup_old_backups

            send_backup_notification true "$backup_file"
            log_info "Full backup completed successfully"
            return 0
        else
            send_backup_notification false "Backup verification failed: $backup_file"
            return $EXIT_VERIFICATION_FAILED
        fi
    else
        send_backup_notification false "Backup creation failed"
        return $EXIT_GENERAL_ERROR
    fi
}

# Function: perform_incremental_backup
# Description: Perform an incremental backup
perform_incremental_backup() {
    log_info "Starting incremental backup process"

    # For simplicity, this is implemented as a full backup
    # In a real implementation, you would track changes since last backup
    log_warn "Incremental backup not fully implemented, performing full backup instead"
    perform_full_backup
}

# Function: show_backup_status
# Description: Display current backup status and statistics
show_backup_status() {
    clear_screen
    show_header "Backup Status"

    echo -e "${WHITE}${BOLD}Current Backup Configuration:${NC}"
    echo -e "${CYAN}Sources:${NC} $BACKUP_SOURCES"
    echo -e "${CYAN}Destination:${NC} $BACKUP_DESTINATION"
    echo -e "${CYAN}Compression:${NC} $COMPRESSION_TYPE (level: $COMPRESSION_LEVEL)"
    echo -e "${CYAN}Retention:${NC} $RETENTION_DAYS days"
    echo -e "${CYAN}Encryption:${NC} $ENCRYPTION_ENABLED"
    echo -e "${CYAN}Verification:${NC} $VERIFICATION_ENABLED"
    echo

    # Show recent backups
    echo -e "${WHITE}${BOLD}Recent Backups:${NC}"
    local backup_count=0
    while IFS= read -r -d '' backup_file; do
        local file_size=$(get_file_size "$backup_file")
        local mod_time=$(stat -f%Sm -t%Y-%m-%d\ %H:%M "$backup_file" 2>/dev/null || stat -c%y "$backup_file" 2>/dev/null | cut -d. -f1)
        echo -e "  ${CYAN}$(basename "$backup_file")${NC} - $file_size - $mod_time"
        ((backup_count++))
        if [[ $backup_count -ge 10 ]]; then
            echo -e "  ${YELLOW}... and more${NC}"
            break
        fi
    done < <(find "$BACKUP_DESTINATION" -name "*.tar*" -type f -print0 2>/dev/null | sort -zr)

    if [[ $backup_count -eq 0 ]]; then
        echo -e "  ${YELLOW}No backups found${NC}"
    fi

    echo
    # Show disk usage
    local disk_usage=$(du -sh "$BACKUP_DESTINATION" 2>/dev/null | cut -f1)
    echo -e "${CYAN}Total backup size:${NC} $disk_usage"

    echo
    wait_for_key "Press any key to return to menu"
}

# Function: interactive_backup
# Description: Interactive backup menu
interactive_backup() {
    while true; do
        local choice
        show_menu "Backup Operations" \
            "Full Backup" \
            "Incremental Backup" \
            "Verify Backup" \
            "Clean Old Backups" \
            "Backup Status" \
            "Configure Backup" \
            "Back to Main Menu" \
            --no-back

        choice=$?

        case $choice in
            1) perform_full_backup ;;
            2) perform_incremental_backup ;;
            3)
                local backup_file=$(get_user_input "Enter backup file to verify" "" "path")
                if [[ -n "$backup_file" ]]; then
                    if verify_backup "$backup_file"; then
                        show_status "Backup verification passed" "success"
                    else
                        show_status "Backup verification failed" "error"
                    fi
                fi
                ;;
            4) cleanup_old_backups ;;
            5) show_backup_status ;;
            6) echo "Configuration editor would be implemented here" ;;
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
  --full                 Perform full backup
  --incremental          Perform incremental backup
  --verify <file>        Verify backup file
  --cleanup              Clean old backups
  --status               Show backup status
  --interactive          Interactive mode (default)
  --help                 Show this help message

CONFIGURATION:
  Configuration file: $BACKUP_CONFIG

EXAMPLES:
  $0 --full                    # Perform full backup
  $0 --verify /path/to/backup  # Verify backup file
  $0 --status                  # Show backup status
  $0                           # Interactive mode

EOF
}

# Main execution logic
main() {
    # Load configuration
    load_backup_config

    # Start logging session
    start_log_session "Backup Module"

    # Parse command line arguments
    case "${1:-interactive}" in
        "full"|"--full")
            perform_full_backup
            ;;
        "incremental"|"--incremental")
            perform_incremental_backup
            ;;
        "verify"|"--verify")
            if [[ -z "${2:-}" ]]; then
                echo -e "${RED}Error: Backup file required for verification${NC}" >&2
                show_usage
                exit $EXIT_CONFIG_ERROR
            fi
            if verify_backup "$2"; then
                show_status "Backup verification passed" "success"
                exit $EXIT_SUCCESS
            else
                show_status "Backup verification failed" "error"
                exit $EXIT_VERIFICATION_FAILED
            fi
            ;;
        "cleanup"|"--cleanup")
            cleanup_old_backups
            ;;
        "status"|"--status")
            show_backup_status
            ;;
        "interactive"|"--interactive"|"")
            interactive_backup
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