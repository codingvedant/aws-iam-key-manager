# AWS IAM Access Key Manager (Python + Boto3)

A comprehensive Python tool to manage AWS IAM access keys with multiple authentication methods.

## Features

✅ **Multiple Authentication Methods**
- Default AWS credentials (environment variables or ~/.aws/credentials)
- AWS profile selection
- Manual access key input

✅ **Key Operations**
- Enable keys (make inactive keys active)
- Disable keys (make active keys inactive)
- Delete disabled keys permanently

✅ **Flexible User Selection**
- Exclude mode: Process all users EXCEPT specified ones
- Include mode: Process ONLY specified users
- Select by numbers: Choose specific users from numbered list

✅ **Safe & Interactive**
- Shows key counts before processing
- Displays creation dates for keys
- Requires confirmation before destructive operations
- Requires typing 'DELETE' for permanent deletions

---

## Installation

### Prerequisites
- Python 3.6 or higher
- pip (Python package installer)

### Install Dependencies

```bash
# Install required packages
pip install -r requirements.txt

# Or install manually
pip install boto3
```

### Make Script Executable (Linux/macOS)

```bash
chmod +x aws_iam_key_manager.py
```

---

## Usage

### Run the Script

```bash
# Using Python
python3 aws_iam_key_manager.py

# Or directly (if executable)
./aws_iam_key_manager.py
```

---

## Authentication Methods

### Method 1: Default Credentials

Uses credentials from:
- Environment variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`)
- `~/.aws/credentials` file
- IAM role (if running on EC2)

```
Choose authentication method:
1) Use default AWS credentials ← Select this
```

### Method 2: AWS Profile

Use a named profile from `~/.aws/credentials`:

```
Choose authentication method:
2) Use AWS profile ← Select this
Enter AWS profile name: production
```

### Method 3: Manual Entry

Enter credentials directly:

```
Choose authentication method:
3) Enter access key and secret key manually ← Select this
Enter AWS Access Key ID: AKIAIOSFODNN7EXAMPLE
Enter AWS Secret Access Key: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
Enter AWS region (default: us-east-1): us-west-2
```

---

## Complete Example Session

```bash
$ python3 aws_iam_key_manager.py

======================================================================
 AWS IAM Access Key Management Tool
======================================================================

Choose authentication method:
1) Use default AWS credentials (from ~/.aws/credentials or environment)
2) Use AWS profile
3) Enter access key and secret key manually
4) Exit

Choose option (1/2/3/4): 1

Using default AWS credentials...

Testing AWS credentials...
✓ Authentication successful!
Account ID: 123456789012
User ARN: arn:aws:iam::123456789012:user/admin

[1] Listing all IAM users with key status...

--------------------------------------------------------------------------------
No.   | Username                       | Active Keys     | Inactive Keys  
--------------------------------------------------------------------------------
1     | adminuser                      | 1               | 0              
2     | admin_cgidjlgtbiu3a8           | 0               | 1              
3     | arismita                       | 0               | 0              
4     | cloud-admin                    | 0               | 1              
5     | deekshaa                       | 0               | 0              
6     | developer_cgidjlgtbiu3a8       | 0               | 1              
7     | femi                           | 0               | 1              
8     | manager_cgidjlgtbiu3a8         | 0               | 1              
9     | vedant                         | 2               | 0              
--------------------------------------------------------------------------------
Total users found: 9

----------------------------------------------------------------------
[2] Select operation:
----------------------------------------------------------------------
1) DISABLE keys (make keys inactive)
2) ENABLE keys (make keys active)
3) DELETE disabled keys (skip enable/disable)
4) EXIT

Choose operation (1/2/3/4): 1

Operation selected: DISABLE keys

----------------------------------------------------------------------
[3] Select which users to process:
----------------------------------------------------------------------
1) EXCLUDE certain users (process all EXCEPT specified users)
2) INCLUDE certain users (process ONLY specified users)
3) SELECT by numbers (choose specific users by their numbers)

Choose mode (1/2/3): 1

Mode: EXCLUDE - All users will be processed EXCEPT the ones you specify
Enter usernames to EXCLUDE (separate with spaces): adminuser vedant

Users that will be EXCLUDED:
  - adminuser
  - vedant

----------------------------------------------------------------------
[4] Users that will be PROCESSED: 7
----------------------------------------------------------------------
  - admin_cgidjlgtbiu3a8
  - arismita
  - cloud-admin
  - deekshaa
  - developer_cgidjlgtbiu3a8
  - femi
  - manager_cgidjlgtbiu3a8

Continue to DISABLE keys? (yes/no): yes

[5] Processing users - DISABLING keys...

Processing admin_cgidjlgtbiu3a8...
  Already DISABLEd: AKIAIOSFODNN7EXAMPLE1
Processing arismita...
  No keys found for this user
Processing cloud-admin...
  Already DISABLEd: AKIAIOSFODNN7EXAMPLE2
Processing deekshaa...
  No keys found for this user
Processing developer_cgidjlgtbiu3a8...
  Already DISABLEd: AKIAIOSFODNN7EXAMPLE3
Processing femi...
  Already DISABLEd: AKIAIOSFODNN7EXAMPLE4
Processing manager_cgidjlgtbiu3a8...
  Already DISABLEd: AKIAIOSFODNN7EXAMPLE5

======================================================================
Keys DISABLEd for selected users.
======================================================================

Summary:
- Keys DISABLEd: 0
- Keys already DISABLEd: 5
- Users with no keys: 2
======================================================================

----------------------------------------------------------------------
[6] Do you want to DELETE disabled keys?
----------------------------------------------------------------------

Proceed to deletion phase? (yes/no): yes

----------------------------------------------------------------------
Listing users with DISABLED keys...
----------------------------------------------------------------------

[1] User: admin_cgidjlgtbiu3a8
    - Key: AKIAIOSFODNN7EXAMPLE1 (Created: 2024-01-15 10:30:45)

[2] User: cloud-admin
    - Key: AKIAIOSFODNN7EXAMPLE2 (Created: 2024-02-20 14:22:33)

[3] User: developer_cgidjlgtbiu3a8
    - Key: AKIAIOSFODNN7EXAMPLE3 (Created: 2023-11-05 08:15:12)

[4] User: femi
    - Key: AKIAIOSFODNN7EXAMPLE4 (Created: 2024-03-10 16:45:28)

[5] User: manager_cgidjlgtbiu3a8
    - Key: AKIAIOSFODNN7EXAMPLE5 (Created: 2023-12-18 11:30:55)

----------------------------------------------------------------------
Total users with disabled keys: 5
----------------------------------------------------------------------

WARNING: Deletion is PERMANENT and cannot be undone!

Do you want to delete disabled keys?
1) YES - Delete for ALL users shown above
2) YES - But let me EXCLUDE certain users
3) YES - But let me SELECT specific users only
4) NO - Skip deletion

Choose option (1/2/3/4): 3

Mode: SELECT - Enter usernames to DELETE keys for
Enter usernames to INCLUDE (separate with spaces): femi developer_cgidjlgtbiu3a8

----------------------------------------------------------------------
Users whose disabled keys will be DELETED:
----------------------------------------------------------------------
  - femi
      → AKIAIOSFODNN7EXAMPLE4 (Created: 2024-03-10 16:45:28)
  - developer_cgidjlgtbiu3a8
      → AKIAIOSFODNN7EXAMPLE3 (Created: 2023-11-05 08:15:12)

Total keys to be deleted: 2

Are you absolutely sure? Type 'DELETE' to confirm: DELETE

Processing users - DELETING disabled keys...

Processing femi...
  ✗ DELETED key: AKIAIOSFODNN7EXAMPLE4
Processing developer_cgidjlgtbiu3a8...
  ✗ DELETED key: AKIAIOSFODNN7EXAMPLE3

======================================================================
Done. All operations completed.
======================================================================

Final Summary:
- Total keys deleted: 2
======================================================================
```

---

## Operation Workflows

### Workflow 1: Enable Disabled Keys

```
Operation: 2 (ENABLE)
Mode: 2 (INCLUDE)
Include users: john.doe jane.smith
→ Enables all inactive keys for these users
→ No deletion phase
```

### Workflow 2: Disable All Keys (Except Admins)

```
Operation: 1 (DISABLE)
Mode: 1 (EXCLUDE)
Exclude users: admin-user root-user
→ Disables all active keys except for excluded users
→ Optional deletion phase follows
```

### Workflow 3: Delete Disabled Keys Only

```
Operation: 3 (DELETE disabled keys)
→ Shows all users with disabled keys
→ Choose which to delete
→ Requires 'DELETE' confirmation
```

### Workflow 4: Select Specific Users by Number

```
Operation: 1 (DISABLE)
Mode: 3 (SELECT by numbers)
Select numbers: 2 5 7 9
→ Processes only users #2, #5, #7, and #9
```

---

## Error Handling

The script handles:
- ✅ Invalid credentials
- ✅ Missing AWS CLI configuration
- ✅ Network timeouts
- ✅ Permission errors
- ✅ Invalid user input
- ✅ Non-existent users
- ✅ API rate limiting

---

## Security Best Practices

1. **Never hardcode credentials** - Use AWS profiles or IAM roles
2. **Use least privilege** - Grant only necessary IAM permissions
3. **Test in non-production first** - Try in dev/test environment
4. **Review before deletion** - Always check what will be deleted
5. **Keep audit logs** - Monitor CloudTrail for key changes

---

## Required IAM Permissions

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "iam:ListUsers",
                "iam:ListAccessKeys",
                "iam:UpdateAccessKey",
                "iam:DeleteAccessKey",
                "sts:GetCallerIdentity"
            ],
            "Resource": "*"
        }
    ]
}
```

---

## Comparison: Bash vs Python

| Feature | Bash Script | Python Script |
|---------|-------------|---------------|
| Authentication | AWS CLI only | Multiple methods |
| Dependencies | AWS CLI | Python + boto3 |
| Error Handling | Good | Excellent |
| Cross-platform | Linux/macOS | Windows/Linux/macOS |
| Code Structure | Procedural | Object-oriented |
| Readability | Good | Excellent |
| Extensibility | Moderate | High |

---

## Troubleshooting

### Error: "No module named 'boto3'"
```bash
pip install boto3
```

### Error: "No AWS credentials found"
```bash
# Configure AWS CLI
aws configure

# Or set environment variables
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
```

### Error: "Access Denied"
Ensure your IAM user/role has the required permissions listed above.

---

## License

MIT License - Use at your own risk

## Contributing

Contributions welcome! Please test thoroughly before submitting PRs.
