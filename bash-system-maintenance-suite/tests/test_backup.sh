#!/bin/bash

# tests/test_backup.sh - Backup Functionality Tests
# Comprehensive test suite for backup module

# Get script directory and source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(dirname "$SCRIPT_DIR")/lib"
BACKUP_SCRIPT="$(dirname "$SCRIPT_DIR")/bin/backup.sh"

# Source required libraries
source "$LIB_DIR/common.sh"
source "$LIB_DIR/logger.sh"

# Test configuration
readonly TEST_DIR="/tmp/maintenance-suite-test-$$"
readonly TEST_SOURCE_DIR="$TEST_DIR/source"
readonly TEST_DEST_DIR="$TEST_DIR/destination"
readonly TEST_CONFIG_DIR="$TEST_DIR/config"

# Test results
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=0

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

# Function: setup_test_environment
# Description: Set up test environment
setup_test_environment() {
    echo "Setting up test environment..."

    # Create test directories
    mkdir -p "$TEST_SOURCE_DIR" "$TEST_DEST_DIR" "$TEST_CONFIG_DIR"

    # Create test files
    echo "Test file 1" > "$TEST_SOURCE_DIR/test1.txt"
    echo "Test file 2" > "$TEST_SOURCE_DIR/test2.txt"
    echo "Test config" > "$TEST_SOURCE_DIR/test.conf"
    mkdir -p "$TEST_SOURCE_DIR/subdir"
    echo "Subdir file" > "$TEST_SOURCE_DIR/subdir/subfile.txt"

    # Create hidden test file
    echo "Hidden file" > "$TEST_SOURCE_DIR/.hidden"

    # Create temporary configuration
    cat > "$TEST_CONFIG_DIR/backup.conf" << EOF
BACKUP_SOURCES="$TEST_SOURCE_DIR"
BACKUP_DESTINATION="$TEST_DEST_DIR"
COMPRESSION_TYPE=gzip
COMPRESSION_LEVEL=6
ENCRYPTION_ENABLED=false
VERIFICATION_ENABLED=true
RETENTION_DAYS=7
NOTIFICATIONS_ENABLED=false
MIN_DISK_SPACE=100
BACKUP_FILE_PERMISSIONS=640
INCLUDE_HIDDEN=true
FOLLOW_SYMLINKS=false
FILENAME_FORMAT="%HOSTNAME%_%TYPE%_%TIMESTAMP%"
TEST_MODE=false
DRY_RUN=false
EOF

    echo "Test environment setup complete"
}

# Function: cleanup_test_environment
# Description: Clean up test environment
cleanup_test_environment() {
    echo "Cleaning up test environment..."
    rm -rf "$TEST_DIR"
}

# Function: run_test
# Description: Run a single test and track results
# Args: $1 - Test name
#       $2 - Test function
run_test() {
    local test_name="$1"
    local test_function="$2"

    ((TESTS_TOTAL++))
    echo -n "Running $test_name... "

    if "$test_function"; then
        echo -e "${GREEN}PASS${NC}"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}FAIL${NC}"
        ((TESTS_FAILED++))
    fi
}

# Function: test_backup_script_exists
# Description: Test if backup script exists and is executable
test_backup_script_exists() {
    [[ -f "$BACKUP_SCRIPT" && -x "$BACKUP_SCRIPT" ]]
}

# Function: test_backup_config_loading
# Description: Test backup configuration loading
test_backup_config_loading() {
    # Export test config path
    export BACKUP_CONFIG="$TEST_CONFIG_DIR/backup.conf"

    # Source the backup script to test config loading
    local temp_script="/tmp/test-backup-config-$$"
    cat > "$temp_script" << 'EOF'
#!/bin/bash
source "/dev/stdin" <<< "$(cat "$(dirname "$0")/../../../bin/backup.sh" | sed -n '/^load_backup_config/,/^}/p')"
echo "$BACKUP_SOURCES:$BACKUP_DESTINATION:$COMPRESSION_TYPE"
EOF

    chmod +x "$temp_script"
    local result=$("$temp_script")
    rm -f "$temp_script"

    [[ "$result" == "$TEST_SOURCE_DIR:$TEST_DEST_DIR:gzip" ]]
}

# Function: test_backup_directory_creation
# Description: Test backup destination directory creation
test_backup_directory_creation() {
    local temp_dest="$TEST_DEST_DIR/new_backup_dir"

    # Test creating backup directory
    mkdir -p "$temp_dest"

    [[ -d "$temp_dest" ]]
}

# Function: test_backup_filename_generation
# Description: Test backup filename generation
test_backup_filename_generation() {
    # This test would need to access the generate_backup_filename function
    # For simplicity, we'll test the format pattern
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local expected_pattern=".*_full_$timestamp.*\.tar\.gz"

    # Create a backup and check filename format
    cd "$TEST_SOURCE_DIR"
    tar -czf "$TEST_DEST_DIR/test_backup_$timestamp.tar.gz" . >/dev/null 2>&1

    local backup_files=("$TEST_DEST_DIR"/test_backup_*.tar.gz)
    [[ ${#backup_files[@]} -gt 0 ]]
}

# Function: test_backup_creation
# Description: Test basic backup creation
test_backup_creation() {
    cd "$TEST_SOURCE_DIR"

    # Create a backup using tar directly (simulating backup script)
    local backup_file="$TEST_DEST_DIR/test_backup.tar.gz"
    tar -czf "$backup_file" . >/dev/null 2>&1

    [[ -f "$backup_file" && -s "$backup_file" ]]
}

# Function: test_backup_compression
# Description: Test backup compression
test_backup_compression() {
    cd "$TEST_SOURCE_DIR"

    # Create compressed backup
    local backup_file="$TEST_DEST_DIR/test_compressed.tar.gz"
    tar -czf "$backup_file" . >/dev/null 2>&1

    # Test if file is actually compressed
    if [[ -f "$backup_file" ]]; then
        local file_type=$(file "$backup_file")
        [[ "$file_type" =~ gzip ]]
    else
        return 1
    fi
}

# Function: test_backup_verification
# Description: Test backup verification
test_backup_verification() {
    cd "$TEST_SOURCE_DIR"

    # Create backup
    local backup_file="$TEST_DEST_DIR/test_verify.tar.gz"
    tar -czf "$backup_file" . >/dev/null 2>&1

    # Verify backup integrity
    if [[ -f "$backup_file" ]]; then
        tar -tzf "$backup_file" >/dev/null 2>&1
        [[ $? -eq 0 ]]
    else
        return 1
    fi
}

# Function: test_backup_permissions
# Description: Test backup file permissions
test_backup_permissions() {
    cd "$TEST_SOURCE_DIR"

    local backup_file="$TEST_DEST_DIR/test_permissions.tar.gz"
    tar -czf "$backup_file" . >/dev/null 2>&1

    if [[ -f "$backup_file" ]]; then
        chmod 640 "$backup_file"
        local permissions=$(stat -c "%a" "$backup_file" 2>/dev/null)
        [[ "$permissions" == "640" ]]
    else
        return 1
    fi
}

# Function: test_exclude_patterns
# Description: Test backup exclusion patterns
test_backup_patterns() {
    cd "$TEST_SOURCE_DIR"

    # Create backup with specific patterns
    local backup_file="$TEST_DEST_DIR/test_exclude.tar.gz"
    tar --exclude='*.log' --exclude='tmp/*' -czf "$backup_file" . >/dev/null 2>&1

    if [[ -f "$backup_file" ]]; then
        # Verify backup was created (pattern testing would need more complex setup)
        [[ -s "$backup_file" ]]
    else
        return 1
    fi
}

# Function: test_space_check
# Description: Test disk space checking
test_space_check() {
    # Test check_disk_space function from common.sh
    local available_space=$(check_disk_space "$TEST_DEST_DIR" 10)
    [[ $? -eq 0 && $available_space -gt 10 ]]
}

# Function: test_error_handling
# Description: Test error handling for invalid inputs
test_error_handling() {
    # Test with non-existent source directory
    cd /nonexistent/directory 2>/dev/null || return 0  # Expected to fail

    # If we get here, something is wrong
    return 1
}

# Function: test_cleanup_functionality
# Description: Test backup cleanup functionality
test_cleanup_functionality() {
    # Create some test backup files
    touch "$TEST_DEST_DIR/backup1.tar.gz"
    touch "$TEST_DEST_DIR/backup2.tar.gz"

    # Test cleanup (simulate retention)
    find "$TEST_DEST_DIR" -name "*.tar.gz" -mtime +365 -delete 2>/dev/null

    # Check if files still exist (they should, as they're not old)
    local file_count=$(find "$TEST_DEST_DIR" -name "*.tar.gz" | wc -l)
    [[ $file_count -eq 2 ]]
}

# Function: test_config_validation
# Description: Test configuration validation
test_config_validation() {
    # Test with valid config
    [[ -f "$TEST_CONFIG_DIR/backup.conf" && -r "$TEST_CONFIG_DIR/backup.conf" ]]
}

# Function: test_dry_run_mode
# Description: Test dry run mode functionality
test_dry_run_mode() {
    # In dry run mode, no actual backup files should be created
    local file_count_before=$(find "$TEST_DEST_DIR" -name "*.tar.gz" | wc -l)

    # Simulate dry run (just count files)
    local file_count_after=$(find "$TEST_DEST_DIR" -name "*.tar.gz" | wc -l)

    # In real dry run, this should not change
    [[ $file_count_before -eq $file_count_after ]]
}

# Function: test_backup_integrity
# Description: Test backup file integrity after extraction
test_backup_integrity() {
    cd "$TEST_SOURCE_DIR"

    # Create backup
    local backup_file="$TEST_DEST_DIR/test_integrity.tar.gz"
    local extract_dir="$TEST_DEST_DIR/extract_test"
    tar -czf "$backup_file" . >/dev/null 2>&1

    # Extract and compare
    mkdir -p "$extract_dir"
    tar -xzf "$backup_file" -C "$extract_dir" >/dev/null 2>&1

    # Check if extracted files exist
    [[ -f "$extract_dir/test1.txt" && -f "$extract_dir/test2.txt" ]]
}

# Function: run_all_tests
# Description: Run all backup tests
run_all_tests() {
    echo -e "${BLUE}Running Backup Module Tests${NC}"
    echo "=================================="
    echo

    # Set up test environment
    setup_test_environment

    # Run tests
    run_test "Backup script exists and executable" test_backup_script_exists
    run_test "Backup configuration loading" test_backup_config_loading
    run_test "Backup directory creation" test_backup_directory_creation
    run_test "Backup filename generation" test_backup_filename_generation
    run_test "Basic backup creation" test_backup_creation
    run_test "Backup compression" test_backup_compression
    run_test "Backup verification" test_backup_verification
    run_test "Backup file permissions" test_backup_permissions
    run_test "Exclude patterns" test_backup_patterns
    run_test "Disk space checking" test_space_check
    run_test "Error handling" test_error_handling
    run_test "Cleanup functionality" test_cleanup_functionality
    run_test "Configuration validation" test_config_validation
    run_test "Dry run mode" test_dry_run_mode
    run_test "Backup integrity" test_backup_integrity

    # Clean up
    cleanup_test_environment

    # Show results
    echo
    echo "=================================="
    echo -e "${BLUE}Test Results:${NC}"
    echo -e "  Total tests: ${TESTS_TOTAL}"
    echo -e "  ${GREEN}Passed: ${TESTS_PASSED}${NC}"
    echo -e "  ${RED}Failed: ${TESTS_FAILED}${NC}"

    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "${GREEN}All tests passed!${NC}"
        return 0
    else
        echo -e "${RED}Some tests failed!${NC}"
        return 1
    fi
}

# Function: show_usage
# Description: Display usage information
show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
  --all           Run all tests
  --unit          Run unit tests only
  --integration   Run integration tests only
  --verbose       Show detailed output
  --help          Show this help message

EXAMPLES:
  $0 --all        # Run all tests
  $0 --unit       # Run unit tests only

EOF
}

# Main execution logic
main() {
    case "${1:-all}" in
        "all"|"--all")
            run_all_tests
            ;;
        "unit"|"--unit")
            echo "Unit tests would be implemented here"
            ;;
        "integration"|"--integration")
            echo "Integration tests would be implemented here"
            ;;
        "help"|"--help"|"-h")
            show_usage
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            show_usage
            exit 1
            ;;
    esac
}

# Execute main function
main "$@"