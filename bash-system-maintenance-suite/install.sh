#!/bin/bash

# install.sh - Installation Script for Bash System Maintenance Suite
# Automated installation script that sets up the entire suite

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# Installation paths
readonly INSTALL_DIR="/opt/bash-system-maintenance-suite"
readonly CONFIG_DIR="/etc/bash-system-maintenance-suite"
readonly LOG_DIR="/var/log/maintenance-suite"
readonly BACKUP_DIR="/var/backups/maintenance-suite"
readonly BIN_DIR="/usr/local/bin"
readonly MAN_DIR="/usr/local/share/man/man1"

# User and group settings
readonly INSTALL_USER="root"
readonly INSTALL_GROUP="root"

# Installation options
CREATE_SYMLINKS=true
CREATE_LOGROTATE=true
SET_PERMISSIONS=true
INSTALL_MAN_PAGES=true
CREATE_CRON_EXAMPLES=true
INTERACTIVE_MODE=true

# Global variables
CURRENT_USER=""
DRY_RUN=false
VERBOSE=false

# Function: print_status
# Description: Print colored status messages
print_status() {
    local message="$1"
    local status="${2:-info}"

    case "$status" in
        "success")
            echo -e "${GREEN}✓ $message${NC}"
            ;;
        "error")
            echo -e "${RED}✗ $message${NC}"
            ;;
        "warning")
            echo -e "${YELLOW}⚠ $message${NC}"
            ;;
        "info"|*)
            echo -e "${BLUE}ℹ $message${NC}"
            ;;
    esac
}

# Function: print_header
# Description: Print installation header
print_header() {
    echo -e "${WHITE}${BOLD}"
    cat << 'EOF'
========================================================================
Bash System Maintenance Suite - Installation Script
========================================================================
EOF
    echo -e "${NC}"
}

# Function: check_requirements
# Description: Verify system requirements
check_requirements() {
    print_status "Checking system requirements..."

    # Check if running as root
    if [[ $EUID -ne 0 ]]; then
        print_status "This script must be run as root" "error"
        exit 1
    fi

    # Check operating system
    if [[ ! -f /etc/os-release ]]; then
        print_status "Cannot determine operating system" "warning"
    fi

    # Check bash version
    local bash_version=$(bash --version | head -n1 | grep -o '[0-9]\+\.[0-9]\+' | head -n1)
    if [[ $(echo "$bash_version < 4.0" | bc -l) -eq 1 ]]; then
        print_status "Bash version 4.0+ required, found: $bash_version" "error"
        exit 1
    fi
    print_status "Bash version: $bash_version" "success"

    # Check required commands
    local required_commands=("tar" "grep" "awk" "find" "chmod" "chown" "mkdir")
    local missing_commands=()

    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing_commands+=("$cmd")
        fi
    done

    if [[ ${#missing_commands[@]} -gt 0 ]]; then
        print_status "Missing required commands: ${missing_commands[*]}" "error"
        exit 1
    fi

    # Check available disk space
    local available_space=$(df / | awk 'NR==2 {print $4}')
    local required_space=10240  # 10MB in KB

    if [[ $available_space -lt $required_space ]]; then
        print_status "Insufficient disk space (need ${required_space}KB, have ${available_space}KB)" "error"
        exit 1
    fi

    print_status "System requirements check passed" "success"
}

# Function: get_user_input
# Description: Get user input with default value
get_user_input() {
    local prompt="$1"
    local default="$2"
    local input

    echo -n "$prompt [$default]: "
    read -r input
    echo "${input:-$default}"
}

# Function: confirm_action
# Description: Ask for user confirmation
confirm_action() {
    local message="$1"
    local default="${2:-n}"

    local prompt
    if [[ "$default" == "y" ]]; then
        prompt="$message [Y/n]: "
    else
        prompt="$message [y/N]: "
    fi

    local response
    read -p "$prompt" response

    case "$response" in
        [Yy]|[Yy][Ee][Ss])
            return 0
            ;;
        "")
            if [[ "$default" == "y" ]]; then
                return 0
            else
                return 1
            fi
            ;;
        *)
            return 1
            ;;
    esac
}

# Function: create_directory
# Description: Create directory with proper permissions
# Args: $1 - Directory path
#       $2 - Permissions (optional)
create_directory() {
    local dir_path="$1"
    local permissions="${2:-755}"

    if [[ "$DRY_RUN" == "true" ]]; then
        print_status "Would create directory: $dir_path (permissions: $permissions)" "info"
        return 0
    fi

    if [[ ! -d "$dir_path" ]]; then
        if mkdir -p "$dir_path" 2>/dev/null; then
            chmod "$permissions" "$dir_path" 2>/dev/null
            chown "$INSTALL_USER:$INSTALL_GROUP" "$dir_path" 2>/dev/null
            print_status "Created directory: $dir_path" "success"
        else
            print_status "Failed to create directory: $dir_path" "error"
            return 1
        fi
    else
        print_status "Directory already exists: $dir_path" "info"
    fi
}

# Function: copy_file
# Description: Copy file with proper permissions
# Args: $1 - Source file
#       $2 - Destination file
#       $3 - Permissions (optional)
copy_file() {
    local src_file="$1"
    local dest_file="$2"
    local permissions="${3:-644}"

    if [[ "$DRY_RUN" == "true" ]]; then
        print_status "Would copy file: $src_file -> $dest_file (permissions: $permissions)" "info"
        return 0
    fi

    if [[ -f "$src_file" ]]; then
        if cp "$src_file" "$dest_file" 2>/dev/null; then
            chmod "$permissions" "$dest_file" 2>/dev/null
            chown "$INSTALL_USER:$INSTALL_GROUP" "$dest_file" 2>/dev/null
            print_status "Copied file: $(basename "$dest_file")" "success"
        else
            print_status "Failed to copy file: $src_file" "error"
            return 1
        fi
    else
        print_status "Source file not found: $src_file" "error"
        return 1
    fi
}

# Function: create_symlink
# Description: Create symbolic link
# Args: $1 - Target file
#       $2 - Link path
create_symlink() {
    local target="$1"
    local link_path="$2"

    if [[ "$DRY_RUN" == "true" ]]; then
        print_status "Would create symlink: $link_path -> $target" "info"
        return 0
    fi

    if [[ -f "$target" ]]; then
        if ln -sf "$target" "$link_path" 2>/dev/null; then
            print_status "Created symlink: $link_path" "success"
        else
            print_status "Failed to create symlink: $link_path" "error"
            return 1
        fi
    else
        print_status "Target file not found: $target" "error"
        return 1
    fi
}

# Function: install_files
# Description: Install all suite files
install_files() {
    print_status "Installing Bash System Maintenance Suite files..."

    local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    # Create installation directories
    create_directory "$INSTALL_DIR" 755
    create_directory "$CONFIG_DIR" 755
    create_directory "$LOG_DIR" 750
    create_directory "$BACKUP_DIR" 750
    create_directory "$BIN_DIR" 755

    # Copy library files
    if [[ -d "$script_dir/lib" ]]; then
        print_status "Installing library files..."
        for lib_file in "$script_dir"/lib/*.sh; do
            if [[ -f "$lib_file" ]]; then
                copy_file "$lib_file" "$INSTALL_DIR/lib/$(basename "$lib_file")" 644
            fi
        done
    fi

    # Copy script files
    if [[ -d "$script_dir/bin" ]]; then
        print_status "Installing script files..."
        for script_file in "$script_dir"/bin/*.sh; do
            if [[ -f "$script_file" ]]; then
                copy_file "$script_file" "$INSTALL_DIR/bin/$(basename "$script_file")" 755
            fi
        done
    fi

    # Copy configuration files
    if [[ -d "$script_dir/config" ]]; then
        print_status "Installing configuration files..."
        for config_file in "$script_dir"/config/*.conf; do
            if [[ -f "$config_file" ]]; then
                copy_file "$config_file" "$CONFIG_DIR/$(basename "$config_file")" 644
            fi
        done
    fi

    # Create symlinks in /usr/local/bin
    if [[ "$CREATE_SYMLINKS" == "true" ]]; then
        print_status "Creating command symlinks..."
        create_symlink "$INSTALL_DIR/bin/maintenance_menu.sh" "$BIN_DIR/maintenance-suite"
        create_symlink "$INSTALL_DIR/bin/backup.sh" "$BIN_DIR/maintenance-backup"
        create_symlink "$INSTALL_DIR/bin/system_update.sh" "$BIN_DIR/maintenance-update"
        create_symlink "$INSTALL_DIR/bin/log_monitor.sh" "$BIN_DIR/maintenance-monitor"
    fi

    # Copy documentation if available
    if [[ -d "$script_dir/docs" ]]; then
        print_status "Installing documentation..."
        create_directory "$INSTALL_DIR/docs" 644
        cp -r "$script_dir"/docs/* "$INSTALL_DIR/docs/" 2>/dev/null || true
    fi

    print_status "File installation completed" "success"
}

# Function: create_logrotate_config
# Description: Create logrotate configuration
create_logrotate_config() {
    if [[ "$CREATE_LOGROTATE" != "true" ]]; then
        return 0
    fi

    print_status "Creating logrotate configuration..."

    local logrotate_config="/etc/logrotate.d/bash-system-maintenance-suite"

    cat > "$logrotate_config" << EOF
# Bash System Maintenance Suite log rotation
$LOG_DIR/*.log {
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

    if [[ $? -eq 0 ]]; then
        print_status "Created logrotate configuration" "success"
    else
        print_status "Failed to create logrotate configuration" "error"
    fi
}

# Function: create_cron_examples
# Description: Create cron job examples
create_cron_examples() {
    if [[ "$CREATE_CRON_EXAMPLES" != "true" ]]; then
        return 0
    fi

    print_status "Creating cron job examples..."

    local cron_example_dir="$INSTALL_DIR/cron-examples"
    create_directory "$cron_example_dir" 755

    # Create example cron files
    cat > "$cron_example_dir/daily-backup.cron" << 'EOF'
# Daily backup at 2 AM
0 2 * * * /usr/local/bin/maintenance-backup --full >/dev/null 2>&1
EOF

    cat > "$cron_example_dir/weekly-updates.cron" << 'EOF'
# Weekly security updates on Sunday at 3 AM
0 3 * * 0 /usr/local/bin/maintenance-update --security >/dev/null 2>&1
EOF

    cat > "$cron_example_dir/log-monitoring.cron" << 'EOF'
# Start log monitoring on system boot
@reboot /usr/local/bin/maintenance-monitor --daemon >/dev/null 2>&1
EOF

    cat > "$cron_example_dir/system-cleanup.cron" << 'EOF'
# Weekly system cleanup on Sunday at 4 AM
0 4 * * 0 /usr/local/bin/maintenance-update --cleanup >/dev/null 2>&1
EOF

    print_status "Created cron job examples in $cron_example_dir" "success"
}

# Function: set_default_permissions
# Description: Set appropriate permissions for all installed files
set_default_permissions() {
    if [[ "$SET_PERMISSIONS" != "true" ]]; then
        return 0
    fi

    print_status "Setting default permissions..."

    # Set directory permissions
    find "$INSTALL_DIR" -type d -exec chmod 755 {} \; 2>/dev/null
    find "$CONFIG_DIR" -type d -exec chmod 755 {} \; 2>/dev/null

    # Set file permissions
    find "$INSTALL_DIR" -name "*.sh" -exec chmod 755 {} \; 2>/dev/null
    find "$INSTALL_DIR" -name "*.conf" -exec chmod 644 {} \; 2>/dev/null
    find "$CONFIG_DIR" -name "*.conf" -exec chmod 644 {} \; 2>/dev/null

    # Set ownership
    chown -R "$INSTALL_USER:$INSTALL_GROUP" "$INSTALL_DIR" 2>/dev/null
    chown -R "$INSTALL_USER:$INSTALL_GROUP" "$CONFIG_DIR" 2>/dev/null

    print_status "Permissions set successfully" "success"
}

# Function: create_system_user
# Description: Create system user for maintenance operations
create_system_user() {
    print_status "Checking for maintenance system user..."

    if ! id "maintenance" &>/dev/null; then
        if confirm_action "Create dedicated 'maintenance' system user?"; then
            useradd -r -s /bin/false -d "$INSTALL_DIR" maintenance 2>/dev/null
            if [[ $? -eq 0 ]]; then
                print_status "Created maintenance system user" "success"
                INSTALL_USER="maintenance"
                INSTALL_GROUP="maintenance"
            else
                print_status "Failed to create maintenance user, using root" "warning"
            fi
        else
            print_status "Using root user for maintenance operations" "info"
        fi
    else
        print_status "Maintenance user already exists" "info"
        INSTALL_USER="maintenance"
        INSTALL_GROUP="maintenance"
    fi
}

# Function: validate_installation
# Description: Validate that installation was successful
validate_installation() {
    print_status "Validating installation..."

    local errors=0

    # Check main installation directory
    if [[ ! -d "$INSTALL_DIR" ]]; then
        print_status "Installation directory not found: $INSTALL_DIR" "error"
        ((errors++))
    fi

    # Check essential files
    local essential_files=(
        "$INSTALL_DIR/bin/maintenance_menu.sh"
        "$INSTALL_DIR/lib/common.sh"
        "$INSTALL_DIR/lib/logger.sh"
        "$INSTALL_DIR/lib/ui.sh"
        "$CONFIG_DIR/backup.conf"
        "$CONFIG_DIR/system.conf"
        "$CONFIG_DIR/monitoring.conf"
    )

    for file in "${essential_files[@]}"; do
        if [[ ! -f "$file" ]]; then
            print_status "Essential file not found: $file" "error"
            ((errors++))
        fi
    done

    # Check symlinks
    if [[ "$CREATE_SYMLINKS" == "true" ]]; then
        if [[ ! -L "$BIN_DIR/maintenance-suite" ]]; then
            print_status "Main symlink not found: $BIN_DIR/maintenance-suite" "error"
            ((errors++))
        fi
    fi

    # Check log directory
    if [[ ! -d "$LOG_DIR" ]]; then
        print_status "Log directory not found: $LOG_DIR" "error"
        ((errors++))
    fi

    if [[ $errors -eq 0 ]]; then
        print_status "Installation validation passed" "success"
        return 0
    else
        print_status "Installation validation failed with $errors errors" "error"
        return 1
    fi
}

# Function: show_post_install_info
# Description: Display post-installation information
show_post_install_info() {
    echo
    print_status "Installation completed successfully!" "success"
    echo

    cat << EOF
${WHITE}${BOLD}POST-INSTALLATION INFORMATION${NC}
===============================================

Installation Location: $INSTALL_DIR
Configuration Files: $CONFIG_DIR
Log Directory: $LOG_DIR
Backup Directory: $BACKUP_DIR

${WHITE}Getting Started:${NC}
1. Launch the main menu:
   $ maintenance-suite

2. Or use individual modules:
   $ maintenance-backup    # Backup operations
   $ maintenance-update    # System updates
   $ maintenance-monitor   # Log monitoring

3. Edit configuration files:
   $ sudo nano $CONFIG_DIR/backup.conf
   $ sudo nano $CONFIG_DIR/system.conf
   $ sudo nano $CONFIG_DIR/monitoring.conf

${WHITE}Cron Job Examples:${NC}
Cron job examples have been created in:
$INSTALL_DIR/cron-examples/

${WHITE}Documentation:${NC}
See the installed documentation in:
$INSTALL_DIR/docs/

${WHITE}Logs:${NC}
Maintenance logs are stored in:
$LOG_DIR/

${WHITE}Uninstallation:${NC}
To uninstall, run:
$ sudo $INSTALL_DIR/bin/uninstall.sh

EOF

    if [[ "$CREATE_SYMLINKS" == "true" ]]; then
        echo -e "${WHITE}Available Commands:${NC}"
        echo "  maintenance-suite     - Main interface"
        echo "  maintenance-backup    - Backup module"
        echo "  maintenance-update    - System update module"
        echo "  maintenance-monitor   - Log monitoring module"
        echo
    fi

    print_status "Installation complete!" "success"
}

# Function: interactive_install
# Description: Interactive installation with user prompts
interactive_install() {
    print_header

    echo -e "${WHITE}This script will install the Bash System Maintenance Suite.${NC}"
    echo

    # Installation options
    if confirm_action "Create symbolic links in /usr/local/bin?" "y"; then
        CREATE_SYMLINKS=true
    else
        CREATE_SYMLINKS=false
    fi

    if confirm_action "Create logrotate configuration?" "y"; then
        CREATE_LOGROTATE=true
    else
        CREATE_LOGROTATE=false
    fi

    if confirm_action "Create cron job examples?" "y"; then
        CREATE_CRON_EXAMPLES=true
    else
        CREATE_CRON_EXAMPLES=false
    fi

    if confirm_action "Create dedicated maintenance system user?" "n"; then
        create_system_user
    fi

    echo
    print_status "Starting installation..."
    echo

    # Perform installation steps
    check_requirements
    install_files
    create_logrotate_config
    create_cron_examples
    set_default_permissions

    # Validate installation
    if validate_installation; then
        show_post_install_info
    else
        print_status "Installation validation failed" "error"
        exit 1
    fi
}

# Function: show_usage
# Description: Display usage information
show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
  --dry-run         Show what would be installed without making changes
  --non-interactive Install without user prompts (use defaults)
  --verbose         Show detailed output during installation
  --help            Show this help message

DEFAULT OPTIONS:
  Create symlinks: yes
  Create logrotate: yes
  Create cron examples: yes
  Create system user: no

EXAMPLES:
  $0                        # Interactive installation
  $0 --non-interactive      # Install with defaults
  $0 --dry-run             # Preview installation

EOF
}

# Main execution logic
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --non-interactive)
                INTERACTIVE_MODE=false
                shift
                ;;
            --verbose)
                VERBOSE=true
                shift
                ;;
            --help|-h)
                show_usage
                exit 0
                ;;
            *)
                print_status "Unknown option: $1" "error"
                show_usage
                exit 1
                ;;
        esac
    done

    # Set script directory
    cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

    if [[ "$INTERACTIVE_MODE" == "true" ]]; then
        interactive_install
    else
        # Non-interactive installation with defaults
        print_header
        print_status "Starting non-interactive installation..."

        check_requirements
        install_files
        create_logrotate_config
        create_cron_examples
        set_default_permissions

        if validate_installation; then
            show_post_install_info
        else
            print_status "Installation failed" "error"
            exit 1
        fi
    fi
}

# Execute main function
main "$@"