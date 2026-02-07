#!/usr/bin/env python3
"""
AWS IAM Access Key Management Tool
A comprehensive tool to manage (enable/disable/delete) AWS IAM access keys
"""

import boto3
import sys
from botocore.exceptions import ClientError, NoCredentialsError, ProfileNotFound
from datetime import datetime
from typing import List, Dict, Tuple, Optional

class Colors:
    """ANSI color codes for terminal output"""
    RED = '\033[0;31m'
    GREEN = '\033[0;32m'
    YELLOW = '\033[1;33m'
    BLUE = '\033[0;34m'
    NC = '\033[0m'  # No Color


class IAMKeyManager:
    """Manages AWS IAM access keys"""
    
    def __init__(self):
        self.iam_client = None
        self.sts_client = None
        self.users_array = []
        
    def authenticate(self) -> bool:
        """Authenticate with AWS using available credentials"""
        print("=" * 70)
        print(" AWS IAM Access Key Management Tool")
        print("=" * 70)
        print()
        
        # Ask for authentication method
        print("Choose authentication method:")
        print("1) Use default AWS credentials (from ~/.aws/credentials or environment)")
        print("2) Use AWS profile")
        print("3) Enter access key and secret key manually")
        print("4) Exit")
        print()
        
        choice = input("Choose option (1/2/3/4): ").strip()
        
        if choice == "4":
            print("Exiting...")
            return False
        
        try:
            if choice == "1":
                # Use default credentials
                print("\nUsing default AWS credentials...")
                self.iam_client = boto3.client('iam')
                self.sts_client = boto3.client('sts')
                
            elif choice == "2":
                # Use profile
                profile_name = input("\nEnter AWS profile name: ").strip()
                if not profile_name:
                    print(f"{Colors.RED}Error: Profile name cannot be empty{Colors.NC}")
                    return False
                
                print(f"Using profile: {profile_name}")
                session = boto3.Session(profile_name=profile_name)
                self.iam_client = session.client('iam')
                self.sts_client = session.client('sts')
                
            elif choice == "3":
                # Manual credentials
                access_key = input("\nEnter AWS Access Key ID: ").strip()
                secret_key = input("Enter AWS Secret Access Key: ").strip()
                region = input("Enter AWS region (default: us-east-1): ").strip() or "us-east-1"
                
                if not access_key or not secret_key:
                    print(f"{Colors.RED}Error: Access key and secret key are required{Colors.NC}")
                    return False
                
                self.iam_client = boto3.client(
                    'iam',
                    aws_access_key_id=access_key,
                    aws_secret_access_key=secret_key,
                    region_name=region
                )
                self.sts_client = boto3.client(
                    'sts',
                    aws_access_key_id=access_key,
                    aws_secret_access_key=secret_key,
                    region_name=region
                )
            else:
                print(f"{Colors.RED}Invalid choice{Colors.NC}")
                return False
            
            # Test credentials
            print("\nTesting AWS credentials...")
            identity = self.sts_client.get_caller_identity()
            print(f"{Colors.GREEN}✓ Authentication successful!{Colors.NC}")
            print(f"Account ID: {identity['Account']}")
            print(f"User ARN: {identity['Arn']}")
            print()
            
            return True
            
        except NoCredentialsError:
            print(f"{Colors.RED}Error: No AWS credentials found{Colors.NC}")
            print("Please configure AWS credentials using 'aws configure' or provide them manually")
            return False
        except ProfileNotFound as e:
            print(f"{Colors.RED}Error: {e}{Colors.NC}")
            return False
        except ClientError as e:
            print(f"{Colors.RED}Error: {e}{Colors.NC}")
            return False
        except Exception as e:
            print(f"{Colors.RED}Unexpected error: {e}{Colors.NC}")
            return False
    
    def list_users_with_keys(self) -> bool:
        """List all IAM users with their key counts"""
        print("[1] Listing all IAM users with key status...")
        print()
        
        try:
            # Get all users
            paginator = self.iam_client.get_paginator('list_users')
            users = []
            
            for page in paginator.paginate():
                users.extend(page['Users'])
            
            if not users:
                print(f"{Colors.RED}Error: No IAM users found{Colors.NC}")
                return False
            
            # Display users with key counts
            print("-" * 80)
            print(f"{'No.':<5} | {'Username':<30} | {'Active Keys':<15} | {'Inactive Keys':<15}")
            print("-" * 80)
            
            for idx, user in enumerate(users, 1):
                username = user['UserName']
                self.users_array.append(username)
                
                # Get access keys for user
                try:
                    keys_response = self.iam_client.list_access_keys(UserName=username)
                    keys = keys_response['AccessKeyMetadata']
                    
                    active_count = sum(1 for key in keys if key['Status'] == 'Active')
                    inactive_count = sum(1 for key in keys if key['Status'] == 'Inactive')
                    
                except ClientError:
                    active_count = 0
                    inactive_count = 0
                
                print(f"{idx:<5} | {username:<30} | {active_count:<15} | {inactive_count:<15}")
            
            print("-" * 80)
            print(f"Total users found: {len(self.users_array)}")
            print()
            
            return True
            
        except ClientError as e:
            print(f"{Colors.RED}Error listing users: {e}{Colors.NC}")
            return False
    
    def select_operation(self) -> Optional[str]:
        """Select operation to perform"""
        print("-" * 70)
        print("[2] Select operation:")
        print("-" * 70)
        print("1) DISABLE keys (make keys inactive)")
        print("2) ENABLE keys (make keys active)")
        print("3) DELETE disabled keys (skip enable/disable)")
        print("4) EXIT")
        print()
        
        choice = input("Choose operation (1/2/3/4): ").strip()
        
        if choice == "4":
            print("Exiting...")
            return None
        
        if choice not in ["1", "2", "3"]:
            print(f"{Colors.RED}Invalid operation selected{Colors.NC}")
            return None
        
        return choice
    
    def select_users(self) -> Optional[List[str]]:
        """Select users to process"""
        print()
        print("-" * 70)
        print("[3] Select which users to process:")
        print("-" * 70)
        print("1) EXCLUDE certain users (process all EXCEPT specified users)")
        print("2) INCLUDE certain users (process ONLY specified users)")
        print("3) SELECT by numbers (choose specific users by their numbers)")
        print()
        
        mode = input("Choose mode (1/2/3): ").strip()
        
        if mode not in ["1", "2", "3"]:
            print(f"{Colors.RED}Invalid mode selected{Colors.NC}")
            return None
        
        users_to_process = []
        
        if mode == "1":
            # EXCLUDE mode
            print()
            print("Mode: EXCLUDE - All users will be processed EXCEPT the ones you specify")
            exclude_input = input("Enter usernames to EXCLUDE (separate with spaces): ").strip()
            exclude_users = exclude_input.split() if exclude_input else []
            
            users_to_process = [user for user in self.users_array if user not in exclude_users]
            
            print()
            print("Users that will be EXCLUDED:")
            for user in exclude_users:
                print(f"  - {user}")
        
        elif mode == "2":
            # INCLUDE mode
            print()
            print("Mode: INCLUDE - ONLY the users you specify will be processed")
            include_input = input("Enter usernames to INCLUDE (separate with spaces): ").strip()
            include_users = include_input.split() if include_input else []
            
            # Validate users
            for user in include_users:
                if user in self.users_array:
                    users_to_process.append(user)
                else:
                    print(f"{Colors.YELLOW}Warning: User '{user}' not found, skipping...{Colors.NC}")
            
            if not users_to_process:
                print(f"{Colors.RED}Error: No valid users to process{Colors.NC}")
                return None
            
            print()
            print("Users that will be INCLUDED:")
            for user in users_to_process:
                print(f"  - {user}")
        
        elif mode == "3":
            # SELECT by numbers
            print()
            print("Mode: SELECT - Choose users by their numbers")
            numbers_input = input("Enter user numbers (separate with spaces, e.g., 1 3 5): ").strip()
            
            try:
                numbers = [int(n) for n in numbers_input.split()]
                
                for num in numbers:
                    if 1 <= num <= len(self.users_array):
                        users_to_process.append(self.users_array[num - 1])
                    else:
                        print(f"{Colors.YELLOW}Warning: Number {num} is out of range, skipping...{Colors.NC}")
                
                if not users_to_process:
                    print(f"{Colors.RED}Error: No valid users selected{Colors.NC}")
                    return None
                
                print()
                print("Selected users:")
                for user in users_to_process:
                    print(f"  - {user}")
                    
            except ValueError:
                print(f"{Colors.RED}Error: Invalid number format{Colors.NC}")
                return None
        
        return users_to_process
    
    def process_keys(self, users: List[str], operation: str) -> Dict[str, int]:
        """Enable or disable keys for selected users"""
        operation_name = "DISABLE" if operation == "1" else "ENABLE"
        new_status = "Inactive" if operation == "1" else "Active"
        current_status = "Active" if operation == "1" else "Inactive"
        
        print()
        print("-" * 70)
        print(f"[4] Users that will be PROCESSED: {len(users)}")
        print("-" * 70)
        for user in users:
            print(f"  - {user}")
        
        print()
        confirm = input(f"Continue to {operation_name} keys? (yes/no): ").strip().lower()
        
        if confirm != "yes":
            print("Aborted.")
            return None
        
        print()
        print(f"[5] Processing users - {operation_name}ING keys...")
        print()
        
        stats = {
            'processed': 0,
            'already_status': 0,
            'no_keys': 0,
            'errors': 0
        }
        
        for user in users:
            print(f"Processing {user}...")
            
            try:
                # Get access keys
                response = self.iam_client.list_access_keys(UserName=user)
                keys = response['AccessKeyMetadata']
                
                if not keys:
                    print(f"  No keys found for this user")
                    stats['no_keys'] += 1
                    continue
                
                for key in keys:
                    key_id = key['AccessKeyId']
                    status = key['Status']
                    
                    if status == new_status:
                        print(f"  Already {operation_name}d: {key_id}")
                        stats['already_status'] += 1
                    elif status == current_status:
                        try:
                            self.iam_client.update_access_key(
                                UserName=user,
                                AccessKeyId=key_id,
                                Status=new_status
                            )
                            print(f"  {operation_name}d key: {key_id}")
                            stats['processed'] += 1
                        except ClientError as e:
                            print(f"  {Colors.RED}ERROR: Failed to {operation_name} key: {key_id}{Colors.NC}")
                            stats['errors'] += 1
            
            except ClientError as e:
                print(f"  {Colors.RED}ERROR: {e}{Colors.NC}")
                stats['errors'] += 1
        
        print()
        print("=" * 70)
        print(f"Keys {operation_name}d for selected users.")
        print("=" * 70)
        print()
        print("Summary:")
        print(f"- Keys {operation_name}d: {stats['processed']}")
        print(f"- Keys already {operation_name}d: {stats['already_status']}")
        print(f"- Users with no keys: {stats['no_keys']}")
        if stats['errors'] > 0:
            print(f"- Errors encountered: {stats['errors']}")
        print("=" * 70)
        print()
        
        return stats
    
    def list_disabled_keys(self) -> Tuple[List[str], Dict[str, List[Dict]]]:
        """List all users with disabled keys"""
        print()
        print("-" * 70)
        print("Listing users with DISABLED keys...")
        print("-" * 70)
        print()
        
        users_with_inactive = []
        user_inactive_keys = {}
        
        try:
            counter = 1
            for user in self.users_array:
                try:
                    response = self.iam_client.list_access_keys(UserName=user)
                    keys = response['AccessKeyMetadata']
                    
                    inactive_keys = [key for key in keys if key['Status'] == 'Inactive']
                    
                    if inactive_keys:
                        users_with_inactive.append(user)
                        user_inactive_keys[user] = inactive_keys
                        
                        print(f"[{counter}] User: {user}")
                        for key in inactive_keys:
                            created = key['CreateDate'].strftime('%Y-%m-%d %H:%M:%S')
                            print(f"    - Key: {key['AccessKeyId']} (Created: {created})")
                        print()
                        counter += 1
                
                except ClientError:
                    continue
            
            if not users_with_inactive:
                print("No users with disabled keys found.")
                print()
                return None, None
            
            print("-" * 70)
            print(f"Total users with disabled keys: {len(users_with_inactive)}")
            print("-" * 70)
            print()
            
            return users_with_inactive, user_inactive_keys
        
        except ClientError as e:
            print(f"{Colors.RED}Error: {e}{Colors.NC}")
            return None, None
    
    def delete_keys(self, users_with_inactive: List[str], user_inactive_keys: Dict[str, List[Dict]]):
        """Delete disabled keys"""
        print(f"{Colors.RED}WARNING: Deletion is PERMANENT and cannot be undone!{Colors.NC}")
        print()
        print("Do you want to delete disabled keys?")
        print("1) YES - Delete for ALL users shown above")
        print("2) YES - But let me EXCLUDE certain users")
        print("3) YES - But let me SELECT specific users only")
        print("4) NO - Skip deletion")
        print()
        
        choice = input("Choose option (1/2/3/4): ").strip()
        
        if choice == "4":
            print("Deletion skipped. Keys remain disabled.")
            return
        
        users_to_delete = []
        
        if choice == "1":
            print()
            print("Mode: Delete ALL - All users with disabled keys will have them deleted")
            users_to_delete = users_with_inactive.copy()
        
        elif choice == "2":
            print()
            print("Mode: EXCLUDE - Enter usernames to EXCLUDE from deletion")
            exclude_input = input("Enter usernames to EXCLUDE (separate with spaces): ").strip()
            exclude_users = exclude_input.split() if exclude_input else []
            
            users_to_delete = [user for user in users_with_inactive if user not in exclude_users]
            
            if not users_to_delete:
                print("All users were excluded. No keys to delete.")
                return
        
        elif choice == "3":
            print()
            print("Mode: SELECT - Enter usernames to DELETE keys for")
            include_input = input("Enter usernames to INCLUDE (separate with spaces): ").strip()
            include_users = include_input.split() if include_input else []
            
            for user in include_users:
                if user in user_inactive_keys:
                    users_to_delete.append(user)
                else:
                    print(f"{Colors.YELLOW}Warning: User '{user}' has no inactive keys, skipping...{Colors.NC}")
            
            if not users_to_delete:
                print("No valid users selected. No keys to delete.")
                return
        else:
            print(f"{Colors.RED}Invalid option selected{Colors.NC}")
            return
        
        # Show what will be deleted
        print()
        print("-" * 70)
        print("Users whose disabled keys will be DELETED:")
        print("-" * 70)
        total_keys = 0
        for user in users_to_delete:
            print(f"  - {user}")
            for key in user_inactive_keys[user]:
                created = key['CreateDate'].strftime('%Y-%m-%d %H:%M:%S')
                print(f"      → {key['AccessKeyId']} (Created: {created})")
                total_keys += 1
        
        print()
        print(f"Total keys to be deleted: {total_keys}")
        print()
        
        confirm = input("Are you absolutely sure? Type 'DELETE' to confirm: ").strip()
        
        if confirm != "DELETE":
            print("Deletion aborted. Keys remain disabled.")
            return
        
        print()
        print("Processing users - DELETING disabled keys...")
        print()
        
        deleted_count = 0
        failed_count = 0
        
        for user in users_to_delete:
            print(f"Processing {user}...")
            
            for key in user_inactive_keys[user]:
                key_id = key['AccessKeyId']
                try:
                    self.iam_client.delete_access_key(
                        UserName=user,
                        AccessKeyId=key_id
                    )
                    print(f"  ✗ DELETED key: {key_id}")
                    deleted_count += 1
                except ClientError as e:
                    print(f"  {Colors.RED}ERROR: Failed to delete key: {key_id}{Colors.NC}")
                    failed_count += 1
        
        print()
        print("=" * 70)
        print("Done. All operations completed.")
        print("=" * 70)
        print()
        print("Final Summary:")
        print(f"- Total keys deleted: {deleted_count}")
        if failed_count > 0:
            print(f"- Failed deletions: {failed_count}")
        print("=" * 70)
    
    def run(self):
        """Main execution flow"""
        # Authenticate
        if not self.authenticate():
            sys.exit(1)
        
        # List users
        if not self.list_users_with_keys():
            sys.exit(1)
        
        # Select operation
        operation = self.select_operation()
        if operation is None:
            sys.exit(0)
        
        # If direct delete, skip to deletion
        if operation == "3":
            users_with_inactive, user_inactive_keys = self.list_disabled_keys()
            if users_with_inactive:
                self.delete_keys(users_with_inactive, user_inactive_keys)
            sys.exit(0)
        
        # Select users
        users_to_process = self.select_users()
        if users_to_process is None:
            sys.exit(1)
        
        # Process keys (enable or disable)
        stats = self.process_keys(users_to_process, operation)
        if stats is None:
            sys.exit(1)
        
        # Ask about deletion if operation was DISABLE
        if operation == "1":
            print()
            print("-" * 70)
            print("[6] Do you want to DELETE disabled keys?")
            print("-" * 70)
            print()
            
            proceed = input("Proceed to deletion phase? (yes/no): ").strip().lower()
            
            if proceed == "yes":
                users_with_inactive, user_inactive_keys = self.list_disabled_keys()
                if users_with_inactive:
                    self.delete_keys(users_with_inactive, user_inactive_keys)
            else:
                print("Deletion phase skipped.")


def main():
    """Entry point"""
    try:
        manager = IAMKeyManager()
        manager.run()
    except KeyboardInterrupt:
        print(f"\n\n{Colors.YELLOW}Operation cancelled by user{Colors.NC}")
        sys.exit(0)
    except Exception as e:
        print(f"\n{Colors.RED}Unexpected error: {e}{Colors.NC}")
        sys.exit(1)


if __name__ == "__main__":
    main()
