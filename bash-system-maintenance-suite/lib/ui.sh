#!/bin/bash

# lib/ui.sh - User Interface Helpers for Bash System Maintenance Suite
# Provides consistent user interface elements and interaction helpers

# Source common functions if available (only if not already loaded)
if [[ -z "${COMMON_SH_LOADED:-}" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    [[ -f "$SCRIPT_DIR/common.sh" ]] && source "$SCRIPT_DIR/common.sh"
fi

# UI Configuration (only define if not already set)
[[ -z "${DEFAULT_TIMEOUT:-}" ]] && readonly DEFAULT_TIMEOUT=30
[[ -z "${DEFAULT_MENU_WIDTH:-}" ]] && readonly DEFAULT_MENU_WIDTH=60
[[ -z "${DEFAULT_INDENT_SIZE:-}" ]] && readonly DEFAULT_INDENT_SIZE=4

# UI State
CURRENT_MENU="main"
MENU_HISTORY=()
SHOW_PROGRESS=true
SHOW_COLORS=true
SHOW_ANIMATIONS=true

# Colors (only define UI-specific colors that aren't in common.sh)
# Common colors (RED, GREEN, etc.) are already defined in common.sh
if [[ -z "${BOLD:-}" ]]; then
    readonly BOLD='\033[1m'
    readonly DIM='\033[2m'
    readonly UNDERLINE='\033[4m'
    readonly REVERSE='\033[7m'
fi
# RED, GREEN, YELLOW, BLUE, PURPLE, CYAN, WHITE, NC are defined in common.sh

# Function: clear_screen
# Description: Clear the screen and move cursor to top
clear_screen() {
    clear
    tput cup 0 0 2>/dev/null || true
}

# Function: draw_separator
# Description: Draw a separator line
# Args: $1 - Character (default: -)
#       $2 - Width (default: terminal width)
draw_separator() {
    local char="${1:--}"
    local width="${2:-$(tput cols 2>/dev/null || echo 80)}"
    local separator=""

    for ((i=1; i<=width; i++)); do
        separator+="$char"
    done

    echo -e "$separator"
}

# Function: draw_box
# Description: Draw a text box around content
# Args: $1 - Title (optional)
#       $2 - Content (optional)
#       $3 - Width (default: DEFAULT_MENU_WIDTH)
draw_box() {
    local title="$1"
    local content="$2"
    local width="${3:-$DEFAULT_MENU_WIDTH}"
    local border_char="═"
    local side_char="║"
    local corner_tl="╔"
    local corner_tr="╗"
    local corner_bl="╚"
    local corner_br="╝"

    # Ensure minimum width
    if [[ $width -lt 20 ]]; then
        width=20
    fi

    echo -e "${CYAN}${corner_tl}"
    printf "%*s" "$width" | tr ' ' "$border_char"
    echo -e "${corner_tr}"

    # Title
    if [[ -n "$title" ]]; then
        local title_len=${#title}
        local padding=$(((width - title_len - 2) / 2))
        echo -e "${side_char}$(printf "%*s" "$padding")${BOLD}${title}${NC}${CYAN}$(printf "%*s" $((width - padding - title_len - 2)))${side_char}"
    fi

    # Content
    if [[ -n "$content" ]]; then
        local line
        while IFS= read -r line; do
            local line_len=${#line}
            local padding=$((width - line_len - 2))
            echo -e "${side_char} ${line}$(printf "%*s" "$padding")${side_char}"
        done <<< "$content"
    fi

    echo -e "${corner_bl}"
    printf "%*s" "$width" | tr ' ' "$border_char"
    echo -e "${corner_br}${NC}"
}

# Function: show_header
# Description: Display application header with title and info
# Args: $1 - Title
#       $2 - Subtitle (optional)
show_header() {
    local title="$1"
    local subtitle="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    local hostname=$(hostname)
    local username=$(whoami 2>/dev/null || echo "unknown")

    clear_screen
    echo
    draw_box "$title" "System: $hostname | User: $username | Time: $timestamp"
    echo
}

# Function: show_progress_bar
# Description: Display a progress bar
# Args: $1 - Current value
#       $2 - Maximum value
#       $3 - Width (default: 50)
#       $4 - Label (optional)
show_progress_bar() {
    local current=$1
    local max=$2
    local width="${3:-50}"
    local label="${4:-}"
    local percentage=0
    local filled=0
    local empty=0

    if [[ $max -gt 0 ]]; then
        percentage=$((current * 100 / max))
        filled=$((current * width / max))
        empty=$((width - filled))
    fi

    # Build progress bar
    local bar=""
    if [[ $filled -gt 0 ]]; then
        bar+=$(printf "%*s" "$filled" | tr ' ' '█')
    fi
    if [[ $empty -gt 0 ]]; then
        bar+=$(printf "%*s" "$empty" | tr ' ' '░')
    fi

    local output="[$bar] $percentage%"

    if [[ -n "$label" ]]; then
        output="$label $output"
    fi

    # Use carriage return to overwrite the same line
    echo -ne "\r${GREEN}$output${NC}"
    echo -ne "\033[K"  # Clear to end of line

    # Add newline if complete
    if [[ $current -ge $max ]]; then
        echo
    fi
}

# Function: show_spinner
# Description: Show animated spinner for long operations
# Args: $1 - Message (optional)
#       $2 - Duration in seconds (default: until stopped)
show_spinner() {
    local message="${1:-Working...}"
    local duration="${2:-0}"
    local chars=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
    local i=0
    local start_time=$(date +%s)

    trap 'return 0' SIGINT

    while true; do
        local elapsed=$(($(date +%s) - start_time))
        if [[ $duration -gt 0 && $elapsed -ge $duration ]]; then
            break
        fi

        printf "\r${CYAN}${chars[i]}${NC} $message"
        i=$(((i + 1) % 10))
        sleep 0.1
    done

    # Clear spinner line
    printf "\r\033[K"
}

# Function: stop_spinner
# Description: Stop any running spinner (to be called after backgrounded show_spinner)
stop_spinner() {
    # Kill any background spinner processes
    if pgrep -f "show_spinner" >/dev/null; then
        pkill -f "show_spinner" 2>/dev/null || true
    fi
    printf "\r\033[K"
}

# Function: show_menu
# Description: Display an interactive menu
# Args: $1 - Title
#       $2 - Array of menu options
#       $3 - Show back option (true/false, default: true)
# Returns: Selected option number
show_menu() {
    local title="$1"
    shift
    local options=("$@")
    local choice=""
    local max_choice=${#options[@]}

    # Add back option if enabled
    local show_back=true
    if [[ "${options[-1]}" == "--no-back" ]]; then
        show_back=false
        unset 'options[-1]'
        max_choice=${#options[@]}
    fi

    while true; do
        clear_screen
        show_header "$title"

        echo -e "${WHITE}${BOLD}Please select an option:${NC}"
        echo

        # Display menu options
        for i in "${!options[@]}"; do
            local option_num=$((i + 1))
            local option="${options[i]}"
            echo -e "  ${CYAN}$option_num)${NC} $option"
        done

        # Add back option
        if [[ "$show_back" == "true" && "$CURRENT_MENU" != "main" ]]; then
            echo -e "  ${YELLOW}0)${NC} Back to previous menu"
        fi

        echo -e "  ${RED}q)${NC} Quit"
        echo

        # Get user input
        read -p "Enter your choice: " choice

        # Validate input
        case "$choice" in
            [0-9]*)
                if [[ "$choice" -ge 1 && "$choice" -le $max_choice ]]; then
                    return $choice
                elif [[ "$choice" -eq 0 && "$show_back" == "true" && "$CURRENT_MENU" != "main" ]]; then
                    return 0
                else
                    echo -e "${RED}Invalid selection. Please try again.${NC}" >&2
                    sleep 1
                fi
                ;;
            [qQ]|[qQ][uU][iI][tT])
                return 999
                ;;
            *)
                echo -e "${RED}Invalid input. Please enter a number or 'q'.${NC}" >&2
                sleep 1
                ;;
        esac
    done
}

# Function: get_user_input
# Description: Get and validate user input
# Args: $1 - Prompt message
#       $2 - Default value (optional)
#       $3 - Input type (text, number, path, email, etc.)
#       $4 - Validation pattern (optional regex)
#       $5 - Required (true/false, default: true)
get_user_input() {
    local prompt="$1"
    local default="$2"
    local input_type="${3:-text}"
    local validation_pattern="$4"
    local required="${5:-true}"
    local input=""
    local valid=false

    while [[ "$valid" == "false" ]]; do
        # Build prompt with default value
        local display_prompt="$prompt"
        if [[ -n "$default" ]]; then
            display_prompt="$prompt [$default]"
        fi

        read -p "$display_prompt: " input

        # Use default if empty input and default provided
        if [[ -z "$input" && -n "$default" ]]; then
            input="$default"
        fi

        # Check if required and empty
        if [[ "$required" == "true" && -z "$input" ]]; then
            echo -e "${RED}This field is required. Please enter a value.${NC}" >&2
            continue
        fi

        # Validate based on input type
        case "$input_type" in
            "number")
                if [[ "$input" =~ ^[0-9]+$ ]]; then
                    valid=true
                else
                    echo -e "${RED}Please enter a valid number.${NC}" >&2
                fi
                ;;
            "path")
                if validate_path "$input"; then
                    valid=true
                else
                    echo -e "${RED}Please enter a valid file path.${NC}" >&2
                fi
                ;;
            "email")
                if [[ "$input" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
                    valid=true
                else
                    echo -e "${RED}Please enter a valid email address.${NC}" >&2
                fi
                ;;
            "yesno"|"y/n")
                if [[ "$input" =~ ^[Yy][Ee][Ss]$|^[Yy]$ ]]; then
                    input="yes"
                    valid=true
                elif [[ "$input" =~ ^[Nn][Oo]$|^[Nn]$ ]]; then
                    input="no"
                    valid=true
                else
                    echo -e "${RED}Please enter 'yes' or 'no'.${NC}" >&2
                fi
                ;;
            "text"|*)
                if [[ -n "$validation_pattern" ]]; then
                    if [[ "$input" =~ $validation_pattern ]]; then
                        valid=true
                    else
                        echo -e "${RED}Invalid input format. Please try again.${NC}" >&2
                    fi
                else
                    valid=true
                fi
                ;;
        esac
    done

    echo "$input"
}

# Function: confirm_action
# Description: Ask for user confirmation before proceeding
# Args: $1 - Action description
#       $2 - Default value (yes/no, default: no)
#       $3 - Require explicit confirmation (true/false, default: false)
# Returns: 0 if confirmed, 1 if cancelled
confirm_action() {
    local action="$1"
    local default="${2:-no}"
    local require_explicit="${3:-false}"
    local response=""

    echo
    echo -e "${YELLOW}About to: ${WHITE}$action${NC}"
    echo

    if [[ "$require_explicit" == "true" ]]; then
        response=$(get_user_input "Type 'confirm' to proceed or 'cancel' to abort" "cancel" "text" "^(confirm|cancel)$")
        if [[ "$response" == "confirm" ]]; then
            return 0
        else
            echo -e "${RED}Action cancelled.${NC}"
            return 1
        fi
    else
        if [[ "$default" == "yes" ]]; then
            response=$(get_user_input "Continue? (yes/no)" "yes" "yesno")
        else
            response=$(get_user_input "Continue? (yes/no)" "no" "yesno")
        fi

        if [[ "$response" == "yes" ]]; then
            return 0
        else
            echo -e "${RED}Action cancelled.${NC}"
            return 1
        fi
    fi
}

# Function: show_status
# Description: Display status information with color coding
# Args: $1 - Status message
#       $2 - Status type (info, success, warning, error, critical)
show_status() {
    local message="$1"
    local status="${2:-info}"

    echo
    case "$status" in
        "success")
            echo -e "${GREEN}✓ $message${NC}"
            ;;
        "warning")
            echo -e "${YELLOW}⚠ $message${NC}"
            ;;
        "error")
            echo -e "${RED}✗ $message${NC}"
            ;;
        "critical")
            echo -e "${RED}${REVERSE}CRITICAL: $message${NC}"
            ;;
        "info"|*)
            echo -e "${BLUE}ℹ $message${NC}"
            ;;
    esac
    echo
}

# Function: show_status_table
# Description: Display information in a formatted table
# Args: $1 - Array of headers
#       $2 - Array of rows (each row is an array)
#       $3 - Column widths (optional)
show_status_table() {
    local headers=("$@")
    local rows=()
    local col_widths=()

    # This is a simplified table implementation
    # In a real scenario, you might want to use a more sophisticated approach

    echo
    # Draw headers
    for header in "${headers[@]}"; do
        printf "${BOLD}%-20s${NC} " "$header"
    done
    echo

    # Draw separator
    draw_separator "-" 80

    # Draw data rows
    # Note: This would need to be enhanced to handle multi-column data properly
    echo "Table functionality would be expanded based on specific requirements"
    echo
}

# Function: show_system_status
# Description: Display current system status overview
show_system_status() {
    echo -e "${WHITE}${BOLD}System Status Overview${NC}"
    echo

    # System uptime
    local uptime_info=$(uptime -p 2>/dev/null || uptime)
    echo -e "${CYAN}Uptime:${NC} $uptime_info"

    # Memory usage
    if command -v free >/dev/null 2>&1; then
        local memory_info=$(free -h | awk 'NR==2{printf "%s/%s (%.0f%% used)", $3,$2,$3*100/$2}')
        echo -e "${CYAN}Memory:${NC} $memory_info"
    fi

    # Disk usage
    if command -v df >/dev/null 2>&1; then
        local disk_info=$(df -h / | awk 'NR==2{printf "%s/%s (%s)", $3,$2,$5}')
        echo -e "${CYAN}Root Disk:${NC} $disk_info"
    fi

    # Load average
    if command -v uptime >/dev/null 2>&1; then
        local load_avg=$(uptime | awk -F'load average:' '{print $2}')
        echo -e "${CYAN}Load Average:${NC}$load_avg"
    fi

    # Network connectivity
    if check_network_connectivity; then
        echo -e "${CYAN}Network:${NC} ${GREEN}Connected${NC}"
    else
        echo -e "${CYAN}Network:${NC} ${RED}Disconnected${NC}"
    fi

    echo
}

# Function: show_alert
# Description: Display an alert message
# Args: $1 - Alert message
#       $2 - Alert type (info, warning, error, critical)
#       $3 - Auto-dismiss timeout in seconds (0 = no auto-dismiss)
show_alert() {
    local message="$1"
    local alert_type="${2:-info}"
    local timeout="${3:-0}"

    case "$alert_type" in
        "warning")
            echo -e "\n${YELLOW}${BOLD}⚠ WARNING: $message${NC}\n"
            ;;
        "error")
            echo -e "\n${RED}${BOLD}✗ ERROR: $message${NC}\n"
            ;;
        "critical")
            echo -e "\n${RED}${REVERSE}${BOLD}⚠ CRITICAL: $message${NC}\n"
            ;;
        *)
            echo -e "\n${BLUE}${BOLD}ℹ INFO: $message${NC}\n"
            ;;
    esac

    if [[ $timeout -gt 0 ]]; then
        sleep "$timeout"
    fi
}

# Function: show_help_text
# Description: Display help text with formatting
# Args: $1 - Help topic title
#       $2 - Help content (multiline string)
show_help_text() {
    local title="$1"
    local content="$2"

    echo
    draw_box "$title" "$content"
    echo
}

# Function: show_operation_result
# Description: Display the result of an operation
# Args: $1 - Operation description
#       $2 - Success (true/false)
#       $3 - Details or error message (optional)
show_operation_result() {
    local operation="$1"
    local success="$2"
    local details="$3"

    if [[ "$success" == "true" ]]; then
        echo -e "${GREEN}✓ ${operation} completed successfully${NC}"
        if [[ -n "$details" ]]; then
            echo -e "  ${CYAN}Details: $details${NC}"
        fi
    else
        echo -e "${RED}✗ ${operation} failed${NC}"
        if [[ -n "$details" ]]; then
            echo -e "  ${RED}Error: $details${NC}"
        fi
    fi
    echo
}

# Function: push_menu_history
# Description: Add current menu to history stack
push_menu_history() {
    MENU_HISTORY+=("$CURRENT_MENU")
}

# Function: pop_menu_history
# Description: Return to previous menu
pop_menu_history() {
    if [[ ${#MENU_HISTORY[@]} -gt 0 ]]; then
        local previous_menu="${MENU_HISTORY[-1]}"
        unset 'MENU_HISTORY[-1]'
        CURRENT_MENU="$previous_menu"
        return 0
    fi
    return 1
}

# Function: set_menu_context
# Description: Set current menu context
# Args: $1 - Menu name
set_menu_context() {
    CURRENT_MENU="$1"
}

# Function: get_menu_context
# Description: Get current menu context
get_menu_context() {
    echo "$CURRENT_MENU"
}

# Function: display_error
# Description: Display error message with consistent formatting
# Args: $1 - Error message
#       $2 - Error code (optional)
#       $3 - Suggestion (optional)
display_error() {
    local message="$1"
    local error_code="$2"
    local suggestion="$3"

    echo
    echo -e "${RED}${BOLD}Error:${NC} $message"

    if [[ -n "$error_code" ]]; then
        echo -e "${RED}Code:${NC} $error_code"
    fi

    if [[ -n "$suggestion" ]]; then
        echo -e "${YELLOW}Suggestion:${NC} $suggestion"
    fi
    echo
}

# Function: wait_for_key
# Description: Wait for user to press any key
# Args: $1 - Message (optional)
wait_for_key() {
    local message="${1:-Press any key to continue...}"

    echo
    echo -e "${CYAN}$message${NC}"
    read -n 1 -s
    echo
}

# Function: show_loading_animation
# Description: Show loading animation for a process
# Args: $1 - Process ID
#       $2 - Message (optional)
show_loading_animation() {
    local pid="$1"
    local message="${2:-Processing...}"
    local chars=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
    local i=0

    while kill -0 "$pid" 2>/dev/null; do
        printf "\r${CYAN}${chars[i]}${NC} $message"
        i=$(((i + 1) % 10))
        sleep 0.1
    done

    printf "\r\033[K"  # Clear the line
}

# Export UI functions for use in other scripts
export -f clear_screen draw_separator draw_box show_header
export -f show_progress_bar show_spinner stop_spinner
export -f show_menu get_user_input confirm_action show_status
export -f show_status_table show_system_status show_alert
export -f show_help_text show_operation_result
export -f push_menu_history pop_menu_history set_menu_context get_menu_context
export -f display_error wait_for_key show_loading_animation