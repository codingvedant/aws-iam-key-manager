#!/bin/bash

# Require Bash 4+ for associative arrays
if ((BASH_VERSINFO[0] < 4)); then
    echo "Error: This script requires Bash 4.0 or higher"
    echo "Current version: $BASH_VERSION"
    exit 1
fi

# Exit on error, but handle errors gracefully
set -o pipefail

# Function to check if element exists in array
array_contains() {
    local seeking=$1
    shift
    local in=1
    for element; do
        if [[ "$element" == "$seeking" ]]; then
            in=0
            break
        fi
    done
    return $in
}

echo "======================================"
echo " AWS IAM Access Key Management Tool"
echo "======================================"
echo

# Check if AWS CLI is installed and configured
if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed"
    exit 1
fi

# Test AWS credentials with timeout
echo "Testing AWS credentials..."
if ! timeout 10 aws sts get-caller-identity &> /dev/null; then
    echo "Error: AWS CLI is not configured, credentials are invalid, or connection timed out"
    echo "Run 'aws configure' to set up your credentials"
    exit 1
fi

echo "AWS CLI configured successfully"
echo

# Step 1: List all IAM users with their active key counts
echo "[1] Listing all IAM users with key status..."
echo

# Get all users first with timeout
ALL_USERS=$(timeout 30 aws iam list-users --query "Users[].UserName" --output text 2>/dev/null)

if [[ $? -ne 0 ]] || [[ -z "$ALL_USERS" ]]; then
    echo "Error: No IAM users found or unable to list users (timeout/connection issue)"
    exit 1
fi

echo "------------------------------------------------------------------------"
printf "%-5s | %-30s | %-15s | %-15s\n" "No." "Username" "Active Keys" "Inactive Keys"
echo "------------------------------------------------------------------------"

# Store users in an array for later reference
declare -a USERS_ARRAY
counter=1

for user in $ALL_USERS; do
    # Get key count by status with error handling and timeout
    active_count=$(timeout 10 aws iam list-access-keys \
        --user-name "$user" \
        --query "length(AccessKeyMetadata[?Status=='Active'])" \
        --output text 2>/dev/null)
    
    inactive_count=$(timeout 10 aws iam list-access-keys \
        --user-name "$user" \
        --query "length(AccessKeyMetadata[?Status=='Inactive'])" \
        --output text 2>/dev/null)
    
    # Default to 0 if query fails or times out
    active_count=${active_count:-0}
    inactive_count=${inactive_count:-0}
    
    # Validate counts are numbers
    if ! [[ "$active_count" =~ ^[0-9]+$ ]]; then
        active_count=0
    fi
    if ! [[ "$inactive_count" =~ ^[0-9]+$ ]]; then
        inactive_count=0
    fi
    
    printf "%-5s | %-30s | %-15s | %-15s\n" "$counter" "$user" "$active_count" "$inactive_count"
    USERS_ARRAY+=("$user")
    ((counter++))
done

echo "------------------------------------------------------------------------"
echo "Total users found: ${#USERS_ARRAY[@]}"
echo

# Step 2: Choose operation
echo "--------------------------------------"
echo "[2] Select operation:"
echo "--------------------------------------"
echo "1) DISABLE keys (make keys inactive)"
echo "2) ENABLE keys (make keys active)"
echo "3) DELETE disabled keys (skip enable/disable)"
echo "4) EXIT"
echo

read -p "Choose operation (1/2/3/4): " OPERATION

if [[ "$OPERATION" == "4" ]]; then
    echo "Exiting..."
    exit 0
fi

if [[ "$OPERATION" != "1" ]] && [[ "$OPERATION" != "2" ]] && [[ "$OPERATION" != "3" ]]; then
    echo "Invalid operation selected. Aborted."
    exit 1
fi

# If user chose DELETE directly, skip to deletion phase
if [[ "$OPERATION" == "3" ]]; then
    echo
    echo "Skipping to deletion phase..."
    SKIP_TO_DELETE=true
else
    SKIP_TO_DELETE=false
    
    # Set operation details
    if [[ "$OPERATION" == "1" ]]; then
        OPERATION_NAME="DISABLE"
        NEW_STATUS="Inactive"
        CURRENT_STATUS="Active"
    else
        OPERATION_NAME="ENABLE"
        NEW_STATUS="Active"
        CURRENT_STATUS="Inactive"
    fi
    
    echo
    echo "Operation selected: $OPERATION_NAME keys"
    echo
    
    # Step 3: Select users
    echo "--------------------------------------"
    echo "[3] Select which users to process:"
    echo "--------------------------------------"
    echo "1) EXCLUDE certain users (process all EXCEPT specified users)"
    echo "2) INCLUDE certain users (process ONLY specified users)"
    echo "3) SELECT by numbers (choose specific users by their numbers)"
    echo
    
    read -p "Choose mode (1/2/3): " MODE
    
    # Initialize the list of users to process
    declare -a USERS_TO_PROCESS
    
    case $MODE in
        1)
            echo
            echo "Mode: EXCLUDE - All users will be processed EXCEPT the ones you specify"
            echo "Enter usernames to EXCLUDE (separate with spaces):"
            read -p "Exclude users: " EXCLUDE_USERS
            
            # Process all users except excluded ones
            for user in "${USERS_ARRAY[@]}"; do
                SKIP=false
                for excluded in $EXCLUDE_USERS; do
                    if [[ "$user" == "$excluded" ]]; then
                        SKIP=true
                        break
                    fi
                done
                if ! $SKIP; then
                    USERS_TO_PROCESS+=("$user")
                fi
            done
            
            echo
            echo "Users that will be EXCLUDED:"
            for excluded in $EXCLUDE_USERS; do
                echo "  - $excluded"
            done
            ;;
            
        2)
            echo
            echo "Mode: INCLUDE - ONLY the users you specify will be processed"
            echo "Enter usernames to INCLUDE (separate with spaces):"
            read -p "Include users: " INCLUDE_USERS
            
            # Validate and process only included users
            for user in $INCLUDE_USERS; do
                # Check if user exists using function
                if array_contains "$user" "${USERS_ARRAY[@]}"; then
                    USERS_TO_PROCESS+=("$user")
                else
                    echo "Warning: User '$user' not found in the account, skipping..."
                fi
            done
            
            if [[ ${#USERS_TO_PROCESS[@]} -eq 0 ]]; then
                echo "Error: No valid users to process"
                exit 1
            fi
            
            echo
            echo "Users that will be INCLUDED:"
            for user in "${USERS_TO_PROCESS[@]}"; do
                echo "  - $user"
            done
            ;;
            
        3)
            echo
            echo "Mode: SELECT - Choose users by their numbers"
            echo "Enter user numbers to process (separate with spaces, e.g., 1 3 5):"
            read -p "Select numbers: " SELECTED_NUMBERS
            
            # Process users by index
            for num in $SELECTED_NUMBERS; do
                # Validate number
                if ! [[ "$num" =~ ^[0-9]+$ ]]; then
                    echo "Warning: '$num' is not a valid number, skipping..."
                    continue
                fi
                
                index=$((num - 1))
                if [[ $index -ge 0 ]] && [[ $index -lt ${#USERS_ARRAY[@]} ]]; then
                    USERS_TO_PROCESS+=("${USERS_ARRAY[$index]}")
                else
                    echo "Warning: Number $num is out of range (1-${#USERS_ARRAY[@]}), skipping..."
                fi
            done
            
            if [[ ${#USERS_TO_PROCESS[@]} -eq 0 ]]; then
                echo "Error: No valid users selected"
                exit 1
            fi
            
            echo
            echo "Selected users:"
            for user in "${USERS_TO_PROCESS[@]}"; do
                echo "  - $user"
            done
            ;;
            
        *)
            echo "Invalid mode selected. Aborted."
            exit 1
            ;;
    esac
    
    echo
    echo "--------------------------------------"
    echo "[4] Users that will be PROCESSED: ${#USERS_TO_PROCESS[@]}"
    echo "--------------------------------------"
    for user in "${USERS_TO_PROCESS[@]}"; do
        echo "  - $user"
    done
    
    echo
    read -p "Continue to $OPERATION_NAME keys? (yes/no): " CONFIRM
    
    if [[ "$CONFIRM" != "yes" ]]; then
        echo "Aborted."
        exit 1
    fi
    
    echo
    echo "[5] Processing users - ${OPERATION_NAME}ING keys..."
    echo
    
    # Step 4: Process keys (Enable or Disable)
    processed_count=0
    already_status_count=0
    no_keys_count=0
    error_count=0
    
    for user in "${USERS_TO_PROCESS[@]}"; do
        echo "Processing $user..."
        
        # Get all access keys with their IDs and status with timeout
        keys_data=$(timeout 10 aws iam list-access-keys \
            --user-name "$user" \
            --query "AccessKeyMetadata[].[AccessKeyId,Status]" \
            --output text 2>/dev/null)
        
        if [[ $? -ne 0 ]] || [[ -z "$keys_data" ]]; then
            echo "  No keys found for this user"
            ((no_keys_count++))
            continue
        fi
        
        # Process keys line by line
        while IFS=$'\t' read -r key_id status; do
            # Skip empty lines
            if [[ -z "$key_id" ]] || [[ -z "$status" ]]; then
                continue
            fi
            
            # Check if already in desired status
            if [[ "$status" == "$NEW_STATUS" ]]; then
                echo "  Already ${OPERATION_NAME}d: $key_id"
                ((already_status_count++))
            elif [[ "$status" == "$CURRENT_STATUS" ]]; then
                # Change the key status with error handling and timeout
                if timeout 10 aws iam update-access-key \
                    --user-name "$user" \
                    --access-key-id "$key_id" \
                    --status "$NEW_STATUS" 2>/dev/null; then
                    echo "  ${OPERATION_NAME}d key: $key_id"
                    ((processed_count++))
                else
                    echo "  ERROR: Failed to $OPERATION_NAME key: $key_id"
                    ((error_count++))
                fi
            fi
        done <<< "$keys_data"
    done
    
    echo
    echo "======================================"
    echo "Keys ${OPERATION_NAME}d for selected users."
    echo "======================================"
    echo
    echo "Summary:"
    echo "- Keys ${OPERATION_NAME}d: $processed_count"
    echo "- Keys already ${OPERATION_NAME}d: $already_status_count"
    echo "- Users with no keys: $no_keys_count"
    if [[ $error_count -gt 0 ]]; then
        echo "- Errors encountered: $error_count"
    fi
    echo "======================================"
    echo
fi

# Step 5: Ask if user wants to delete disabled keys
if [[ "$SKIP_TO_DELETE" == "true" ]] || [[ "$OPERATION" == "1" ]]; then
    echo
    echo "--------------------------------------"
    if [[ "$SKIP_TO_DELETE" == "true" ]]; then
        echo "[3] Proceeding to DELETE disabled keys..."
    else
        echo "[6] Do you want to DELETE disabled keys?"
    fi
    echo "--------------------------------------"
    echo
    
    if [[ "$SKIP_TO_DELETE" == "false" ]]; then
        read -p "Proceed to deletion phase? (yes/no): " PROCEED_DELETE
        
        if [[ "$PROCEED_DELETE" != "yes" ]]; then
            echo "Deletion phase skipped."
            exit 0
        fi
    fi
    
    # List users with disabled keys
    echo
    echo "--------------------------------------"
    if [[ "$SKIP_TO_DELETE" == "true" ]]; then
        echo "[4] Listing users with DISABLED keys..."
    else
        echo "[7] Listing users with DISABLED keys..."
    fi
    echo "--------------------------------------"
    echo
    
    # Store users with inactive keys and their key details
    declare -A USER_INACTIVE_KEYS
    declare -a USERS_WITH_INACTIVE_KEYS
    declare -A KEY_CREATION_DATES
    
    counter=1
    for user in $ALL_USERS; do
        # Get inactive keys for this user with timeout
        inactive_keys=$(timeout 10 aws iam list-access-keys \
            --user-name "$user" \
            --query "AccessKeyMetadata[?Status=='Inactive'].AccessKeyId" \
            --output text 2>/dev/null)
        
        if [[ -n "$inactive_keys" ]] && [[ "$inactive_keys" != "None" ]]; then
            USERS_WITH_INACTIVE_KEYS+=("$user")
            USER_INACTIVE_KEYS["$user"]="$inactive_keys"
            
            echo "[$counter] User: $user"
            
            # Get detailed info for each key
            for key in $inactive_keys; do
                creation_date=$(timeout 10 aws iam list-access-keys \
                    --user-name "$user" \
                    --query "AccessKeyMetadata[?AccessKeyId=='$key'].CreateDate" \
                    --output text 2>/dev/null)
                
                creation_date=${creation_date:-"Unknown"}
                KEY_CREATION_DATES["$key"]="$creation_date"
                echo "    - Key: $key (Created: $creation_date)"
            done
            echo
            ((counter++))
        fi
    done
    
    if [[ ${#USERS_WITH_INACTIVE_KEYS[@]} -eq 0 ]]; then
        echo "No users with disabled keys found."
        echo
        echo "======================================"
        echo "Done. No keys to delete."
        echo "======================================"
        exit 0
    fi
    
    echo "--------------------------------------"
    echo "Total users with disabled keys: ${#USERS_WITH_INACTIVE_KEYS[@]}"
    echo "--------------------------------------"
    echo
    
    # Ask about deletion
    echo "WARNING: Deletion is PERMANENT and cannot be undone!"
    echo
    echo "Do you want to delete disabled keys?"
    echo "1) YES - Delete for ALL users shown above"
    echo "2) YES - But let me EXCLUDE certain users"
    echo "3) YES - But let me SELECT specific users only"
    echo "4) NO - Skip deletion"
    echo
    
    read -p "Choose option (1/2/3/4): " DELETE_OPTION
    
    # Initialize the list of users for deletion
    declare -a USERS_TO_DELETE
    
    case $DELETE_OPTION in
        1)
            echo
            echo "Mode: Delete ALL - All users with disabled keys will have them deleted"
            USERS_TO_DELETE=("${USERS_WITH_INACTIVE_KEYS[@]}")
            ;;
            
        2)
            echo
            echo "Mode: EXCLUDE - Enter usernames to EXCLUDE from deletion"
            echo "Enter usernames to EXCLUDE (separate with spaces):"
            read -p "Exclude users: " EXCLUDE_DELETE_USERS
            
            # Process all users except excluded ones
            for user in "${USERS_WITH_INACTIVE_KEYS[@]}"; do
                SKIP=false
                for excluded in $EXCLUDE_DELETE_USERS; do
                    if [[ "$user" == "$excluded" ]]; then
                        SKIP=true
                        break
                    fi
                done
                if ! $SKIP; then
                    USERS_TO_DELETE+=("$user")
                fi
            done
            
            if [[ ${#USERS_TO_DELETE[@]} -eq 0 ]]; then
                echo "All users were excluded. No keys to delete."
                exit 0
            fi
            ;;
            
        3)
            echo
            echo "Mode: SELECT - Enter usernames to DELETE keys for"
            echo "Enter usernames to INCLUDE (separate with spaces):"
            read -p "Include users: " INCLUDE_DELETE_USERS
            
            # Process only included users
            for user in $INCLUDE_DELETE_USERS; do
                # Check if user has inactive keys
                if [[ -n "${USER_INACTIVE_KEYS[$user]}" ]]; then
                    USERS_TO_DELETE+=("$user")
                else
                    echo "Warning: User '$user' has no inactive keys, skipping..."
                fi
            done
            
            if [[ ${#USERS_TO_DELETE[@]} -eq 0 ]]; then
                echo "No valid users selected. No keys to delete."
                exit 0
            fi
            ;;
            
        4)
            echo "Deletion skipped. Keys remain disabled."
            exit 0
            ;;
            
        *)
            echo "Invalid option selected. Aborted."
            exit 1
            ;;
    esac
    
    echo
    echo "--------------------------------------"
    if [[ "$SKIP_TO_DELETE" == "true" ]]; then
        echo "[5] Users whose disabled keys will be DELETED:"
    else
        echo "[8] Users whose disabled keys will be DELETED:"
    fi
    echo "--------------------------------------"
    total_keys=0
    for user in "${USERS_TO_DELETE[@]}"; do
        echo "  - $user"
        for key in ${USER_INACTIVE_KEYS[$user]}; do
            echo "      → $key (Created: ${KEY_CREATION_DATES[$key]})"
            ((total_keys++))
        done
    done
    
    echo
    echo "Total keys to be deleted: $total_keys"
    echo
    
    read -p "Are you absolutely sure? Type 'DELETE' to confirm: " FINAL_CONFIRM
    
    if [[ "$FINAL_CONFIRM" != "DELETE" ]]; then
        echo "Deletion aborted. Keys remain disabled."
        exit 0
    fi
    
    echo
    if [[ "$SKIP_TO_DELETE" == "true" ]]; then
        echo "[6] Processing users - DELETING disabled keys..."
    else
        echo "[9] Processing users - DELETING disabled keys..."
    fi
    echo
    
    # Delete disabled keys for selected users
    deleted_count=0
    failed_count=0
    
    for user in "${USERS_TO_DELETE[@]}"; do
        echo "Processing $user..."
        
        # Delete each inactive key
        for key_id in ${USER_INACTIVE_KEYS[$user]}; do
            if timeout 10 aws iam delete-access-key \
                --user-name "$user" \
                --access-key-id "$key_id" 2>/dev/null; then
                echo "  ✗ DELETED key: $key_id"
                ((deleted_count++))
            else
                echo "  ERROR: Failed to delete key: $key_id"
                ((failed_count++))
            fi
        done
    done
    
    echo
    echo "======================================"
    echo "Done. All operations completed."
    echo "======================================"
    echo
    echo "Final Summary:"
    if [[ "$SKIP_TO_DELETE" == "false" ]]; then
        echo "- Phase 1: ${OPERATION_NAME}d keys for selected users"
        echo "- Phase 2: Deleted disabled keys"
    else
        echo "- Deleted disabled keys directly"
    fi
    echo "- Total keys deleted: $deleted_count"
    if [[ $failed_count -gt 0 ]]; then
        echo "- Failed deletions: $failed_count"
    fi
    echo "======================================"
else
    echo
    echo "======================================"
    echo "Operation completed successfully."
    echo "======================================"
fi
