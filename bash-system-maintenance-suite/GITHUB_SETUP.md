# GitHub Setup and Push Instructions

## Prerequisites
- Git installed on your system
- GitHub account
- GitHub repository (create one if you don't have it)

## Step-by-Step Instructions

### 1. Check Git Status

First, check if git is initialized and see what files have changed:

```bash
# Navigate to project directory
cd bash-system-maintenance-suite

# Check git status
git status
```

### 2. Initialize Git Repository (if not already initialized)

```bash
# Initialize git repository
git init

# Add all files to git
git add .

# Create initial commit
git commit -m "Initial commit: Bash System Maintenance Suite"
```

### 3. Create GitHub Repository

1. Go to [GitHub.com](https://github.com)
2. Click the "+" icon in the top right
3. Select "New repository"
4. Name your repository (e.g., `bash-system-maintenance-suite`)
5. Choose public or private
6. **DO NOT** initialize with README, .gitignore, or license (if you already have files)
7. Click "Create repository"

### 4. Connect Local Repository to GitHub

After creating the repository on GitHub, you'll see instructions. Use these commands:

```bash
# Add remote repository (replace with your GitHub username and repo name)
git remote add origin https://github.com/YOUR_USERNAME/bash-system-maintenance-suite.git

# Verify remote was added
git remote -v
```

**Alternative: Using SSH (if you have SSH keys set up)**
```bash
git remote add origin git@github.com:YOUR_USERNAME/bash-system-maintenance-suite.git
```

### 5. Stage All Changes

```bash
# Check what files have changed
git status

# Add all modified and new files
git add .

# Or add specific files
git add bin/
git add lib/
git add config/
git add *.md
git add install.sh
```

### 6. Commit Changes

```bash
# Commit with a descriptive message
git commit -m "Fix: Resolve library path issues and improve execution

- Fixed path resolution in all modules (backup.sh, system_update.sh, log_monitor.sh)
- Resolved readonly variable conflicts in library files
- Added is_monitoring_running function stub to common.sh
- Fixed syntax error in log_monitor.sh
- Improved error handling and command availability checks
- All modules now execute correctly without errors
- Added comprehensive documentation and running instructions"

# For multiple commits with different changes:
git commit -m "Fix: Resolve library path resolution issues"
git commit -m "Fix: Resolve readonly variable conflicts"
git commit -m "Fix: Add missing is_monitoring_running function"
git commit -m "Docs: Add running instructions and GitHub setup guide"
```

### 7. Push to GitHub

#### First Time Push
```bash
# Push to main branch (or master, depending on your default)
git push -u origin main

# If your default branch is master:
git push -u origin master
```

#### Subsequent Pushes
```bash
# Push changes
git push

# Or specify branch explicitly
git push origin main
```

### 8. Verify Push

1. Go to your GitHub repository in a web browser
2. Verify all files are present
3. Check that your commits are visible in the commit history

## Complete Workflow Example

Here's a complete example of the workflow:

```bash
# 1. Navigate to project directory
cd bash-system-maintenance-suite

# 2. Check status
git status

# 3. Add all changes
git add .

# 4. Commit changes
git commit -m "Fix: Resolve execution issues and add documentation

- Fixed library path resolution in all modules
- Resolved variable conflicts
- Added missing functions
- Improved error handling
- Added comprehensive documentation"

# 5. Push to GitHub
git push origin main

# 6. Verify (check GitHub website)
```

## Creating a .gitignore File

Create a `.gitignore` file to exclude unnecessary files:

```bash
# Create .gitignore file
cat > .gitignore << 'EOF'
# Logs
*.log
/var/log/maintenance-suite/

# Backups
*.tar
*.tar.gz
*.tar.bz2
*.tar.xz
/var/backups/maintenance-suite/

# Temporary files
*.tmp
*.temp
/tmp/maintenance-suite/

# OS files
.DS_Store
Thumbs.db
*.swp
*.swo
*~

# Editor files
.vscode/
.idea/
*.sublime-*

# Test files
test_output/
*.test

# Personal configuration (if needed)
config/local.conf
EOF

# Add .gitignore
git add .gitignore
git commit -m "Add .gitignore file"
git push origin main
```

## Branching Strategy (Optional)

For better organization, you can use branches:

```bash
# Create a new branch for fixes
git checkout -b fix/execution-issues

# Make your changes
# ... edit files ...

# Commit changes
git add .
git commit -m "Fix: Resolve execution issues"

# Push branch to GitHub
git push -u origin fix/execution-issues

# Create pull request on GitHub
# Then merge to main branch

# Switch back to main
git checkout main

# Pull latest changes
git pull origin main

# Delete local branch (after merging)
git branch -d fix/execution-issues
```

## Updating Existing Repository

If you already have a GitHub repository and want to update it:

```bash
# 1. Fetch latest changes from GitHub
git fetch origin

# 2. Check current branch
git branch

# 3. Pull latest changes (if any)
git pull origin main

# 4. Make your changes
# ... edit files ...

# 5. Stage changes
git add .

# 6. Commit changes
git commit -m "Update: Describe your changes"

# 7. Push changes
git push origin main
```

## Handling Conflicts

If you encounter conflicts:

```bash
# Pull latest changes
git pull origin main

# Resolve conflicts in files
# ... edit conflicted files ...

# Mark conflicts as resolved
git add .

# Commit resolution
git commit -m "Resolve: Merge conflicts"

# Push changes
git push origin main
```

## Useful Git Commands

```bash
# View commit history
git log

# View changes in a file
git diff filename

# View status
git status

# View remote repositories
git remote -v

# Remove file from git (but keep local)
git rm --cached filename

# Rename a file
git mv oldname newname

# Create a tag (for releases)
git tag -a v1.0.0 -m "Version 1.0.0"
git push origin v1.0.0
```

## Authentication

### Using Personal Access Token (Recommended)

1. Go to GitHub → Settings → Developer settings → Personal access tokens
2. Generate new token (classic)
3. Select scopes: `repo` (full control)
4. Copy the token
5. Use token as password when pushing:

```bash
git push origin main
# Username: your_username
# Password: your_token (not your GitHub password)
```

### Using SSH Keys

```bash
# Generate SSH key (if you don't have one)
ssh-keygen -t ed25519 -C "your_email@example.com"

# Add SSH key to ssh-agent
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519

# Copy public key
cat ~/.ssh/id_ed25519.pub

# Add to GitHub: Settings → SSH and GPG keys → New SSH key
# Paste your public key

# Test connection
ssh -T git@github.com

# Use SSH URL for remote
git remote set-url origin git@github.com:YOUR_USERNAME/bash-system-maintenance-suite.git
```

## Troubleshooting

### Permission Denied
```bash
# Check remote URL
git remote -v

# Update remote URL if needed
git remote set-url origin https://github.com/YOUR_USERNAME/REPO_NAME.git
```

### Large Files
```bash
# Check file sizes
find . -type f -size +10M

# Use Git LFS for large files (if needed)
git lfs install
git lfs track "*.tar.gz"
git add .gitattributes
```

### Authentication Issues
```bash
# Clear cached credentials
git credential-cache exit

# Or on Windows
git credential-manager-core erase
```

## Summary

Quick reference for common tasks:

```bash
# Initial setup
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/USERNAME/REPO.git
git push -u origin main

# Regular updates
git add .
git commit -m "Description of changes"
git push origin main

# Check status
git status
git log
git remote -v
```

## Next Steps

After pushing to GitHub:

1. **Create a README**: Ensure README.md is comprehensive
2. **Add License**: Add LICENSE file if needed
3. **Create Releases**: Tag releases for version control
4. **Enable Issues**: Allow users to report issues
5. **Add Documentation**: Ensure all docs are up to date
6. **Add CI/CD**: Consider adding GitHub Actions for testing

## Need Help?

- GitHub Documentation: https://docs.github.com
- Git Documentation: https://git-scm.com/doc
- GitHub Support: https://support.github.com

