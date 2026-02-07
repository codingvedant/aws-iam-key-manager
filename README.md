# AWS IAM Access Key Manager

A comprehensive toolkit for managing AWS IAM access keys with both **Bash** and **Python** implementations.

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Python](https://img.shields.io/badge/python-3.6+-green.svg)
![Bash](https://img.shields.io/badge/bash-4.0+-orange.svg)

## 🎯 Features

- ✅ **Enable/Disable/Delete** AWS IAM access keys
- ✅ **Multiple authentication methods** (profiles, environment, manual)
- ✅ **Flexible user selection** (exclude, include, or select by numbers)
- ✅ **Safety confirmations** before destructive operations
- ✅ **Detailed reporting** with key creation dates
- ✅ **Two implementations:** Bash (AWS CLI) and Python (boto3)

---

## 📦 What's Included

| File | Description |
|------|-------------|
| `aws_iam_key_manager_final.sh` | Bash implementation using AWS CLI |
| `aws_iam_key_manager.py` | Python implementation using boto3 |
| `requirements.txt` | Python dependencies |
| `README_PYTHON.md` | Detailed Python documentation |

---

## 🚀 Quick Start

### Bash Version

```bash
# Prerequisites: AWS CLI installed and configured
aws configure

# Make executable
chmod +x aws_iam_key_manager_final.sh

# Run
./aws_iam_key_manager_final.sh
```

### Python Version

```bash
# Install dependencies
pip install -r requirements.txt

# Make executable (Linux/macOS)
chmod +x aws_iam_key_manager.py

# Run
python3 aws_iam_key_manager.py
```

---

## 🔐 Authentication

### Bash Script
- Uses AWS CLI credentials (`~/.aws/credentials`)
- Supports AWS CLI profiles via `AWS_PROFILE` environment variable

### Python Script
Supports three methods:
1. **Default credentials** - from `~/.aws/credentials` or environment variables
2. **AWS Profile** - named profile from AWS config
3. **Manual entry** - direct access key input

---

## 📋 Operations

### 1. **Disable Keys** (Make keys inactive)
- Disable all keys for selected users
- Keys remain in AWS but cannot be used
- Reversible by enabling them later

### 2. **Enable Keys** (Make keys active)
- Re-activate previously disabled keys
- Useful for restoring access

### 3. **Delete Keys** (Permanent removal)
- Shows all disabled keys with creation dates
- Requires typing 'DELETE' to confirm
- **Warning:** This is permanent and cannot be undone!

---

## 🎛️ User Selection Modes

Both scripts support three flexible selection modes:

### Mode 1: EXCLUDE
Process all users **except** the ones you specify
```
Exclude users: admin-user root-user
→ Processes everyone EXCEPT admin-user and root-user
```

### Mode 2: INCLUDE
Process **only** the users you specify
```
Include users: john.doe jane.smith old-contractor
→ Processes ONLY these three users
```

### Mode 3: SELECT BY NUMBERS
Choose specific users from the numbered list
```
Select numbers: 1 3 5 7
→ Processes users #1, #3, #5, and #7
```

---

## 📊 Example Output

```
------------------------------------------------------------------------
No.   | Username                       | Active Keys     | Inactive Keys  
------------------------------------------------------------------------
1     | adminuser                      | 1               | 0              
2     | admin_cgidjlgtbiu3a8           | 0               | 1              
3     | developer                      | 2               | 0              
4     | old-contractor                 | 0               | 2              
------------------------------------------------------------------------

Choose operation:
1) DISABLE keys (make keys inactive)
2) ENABLE keys (make keys active)
3) DELETE disabled keys (skip enable/disable)
4) EXIT
```

---

## 🔑 Required IAM Permissions

Your AWS user/role needs these permissions:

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

## 🔄 Common Workflows

### Workflow 1: Offboard an Employee
```
1. Operation: DISABLE
2. Mode: INCLUDE
3. Users: john.doe
4. Proceed to deletion: YES
5. Delete for: john.doe
6. Confirm: DELETE
```

### Workflow 2: Security Audit - Disable All Keys
```
1. Operation: DISABLE
2. Mode: EXCLUDE
3. Exclude: admin-user emergency-access
4. Review and confirm
5. Optional: Delete old disabled keys
```

### Workflow 3: Re-enable Access
```
1. Operation: ENABLE
2. Mode: INCLUDE
3. Users: contractor-returning
4. Confirm
```

---

## 📖 Documentation

- **Bash Script:** See comments in `aws_iam_key_manager_final.sh`
- **Python Script:** See detailed guide in `README_PYTHON.md`

---

## ⚖️ Bash vs Python: Which to Use?

| Feature | Bash Script | Python Script |
|---------|-------------|---------------|
| **Prerequisites** | AWS CLI | Python + boto3 |
| **Authentication** | AWS CLI profiles | Multiple methods |
| **Platform** | Linux/macOS/WSL | Windows/Linux/macOS |
| **Speed** | Fast | Slightly slower |
| **Error Handling** | Good | Excellent |
| **Extensibility** | Moderate | High |
| **Learning Curve** | Easy | Easy-Moderate |

**Recommendation:**
- Use **Bash** if you already have AWS CLI configured
- Use **Python** for Windows or if you need more flexibility

---

## 🛡️ Safety Features

- ✅ **No hardcoded credentials** - Uses secure authentication methods
- ✅ **Confirmation prompts** - Asks before making changes
- ✅ **Exclusion lists** - Protect critical accounts
- ✅ **Deletion safeguard** - Requires typing 'DELETE'
- ✅ **Timeouts** - Prevents hanging on network issues
- ✅ **Error handling** - Graceful failures with clear messages

---

## 🐛 Troubleshooting

### Bash Script Issues

**Error: "AWS CLI not found"**
```bash
# Install AWS CLI
# macOS
brew install awscli

# Linux
pip install awscli
```

**Error: "AWS CLI not configured"**
```bash
aws configure
```

### Python Script Issues

**Error: "No module named 'boto3'"**
```bash
pip install boto3
```

**Error: "No AWS credentials found"**
```bash
# Option 1: Configure AWS CLI
aws configure

# Option 2: Set environment variables
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
```

**Error: "Access Denied"**
- Ensure your IAM user has required permissions (see above)

---

## 🧪 Testing

**Always test in a non-production environment first!**

1. Create a test AWS account or use a development environment
2. Create test IAM users
3. Run the script with different options
4. Verify the results in AWS Console

---

## 🤝 Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## ⚠️ Disclaimer

**Use at your own risk!** This tool can permanently delete AWS access keys. Always:
- Test in non-production first
- Review what will be changed before confirming
- Keep backups of critical access keys
- Follow your organization's security policies

---

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- Built with [boto3](https://boto3.amazonaws.com/v1/documentation/api/latest/index.html) (AWS SDK for Python)
- Uses [AWS CLI](https://aws.amazon.com/cli/) for Bash implementation

---

## 📧 Contact

If you have questions or suggestions, please open an issue on GitHub.

---

## ⭐ Star This Repository

If you find this tool useful, please consider giving it a star! It helps others discover the project.
