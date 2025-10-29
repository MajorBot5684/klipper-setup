# GitHub Setup Guide

Step-by-step instructions to upload this repository to GitHub.

## 📋 Prerequisites

- GitHub account
- Git installed locally (already done!)
- SSH key or personal access token for GitHub

## 🚀 Method 1: Upload via GitHub Web Interface (Easiest)

### Step 1: Create Repository on GitHub

1. Go to https://github.com/new
2. Fill in repository details:
   - **Repository name:** `klipper-setup` (or your preferred name)
   - **Description:** `Complete automated setup system for Klipper 3D printers with Happy Hare MMU support`
   - **Visibility:** 
     - ✅ **Public** - if you want to share with community
     - ✅ **Private** - if you want to keep it personal
   - ❌ **Don't** initialize with README, .gitignore, or license (we already have these)
3. Click **"Create repository"**

### Step 2: Push Your Local Repository

GitHub will show you commands. Use these:

```bash
cd /home/claude/klipper-setup

# Add GitHub as remote
git remote add origin https://github.com/YOUR-USERNAME/klipper-setup.git

# Push to GitHub
git branch -M main
git push -u origin main
```

**Replace `YOUR-USERNAME` with your actual GitHub username!**

### Step 3: Verify Upload

1. Refresh your GitHub repository page
2. You should see all files uploaded
3. README.md will display automatically

---

## 🔐 Method 2: Using SSH (More Secure)

### Step 1: Set Up SSH Key (if not already done)

```bash
# Generate SSH key
ssh-keygen -t ed25519 -C "your_email@example.com"

# Start SSH agent
eval "$(ssh-agent -s)"

# Add key to agent
ssh-add ~/.ssh/id_ed25519

# Copy public key to clipboard
cat ~/.ssh/id_ed25519.pub
```

### Step 2: Add SSH Key to GitHub

1. Go to https://github.com/settings/keys
2. Click **"New SSH key"**
3. Paste your public key
4. Click **"Add SSH key"**

### Step 3: Create Repository and Push

```bash
cd /home/claude/klipper-setup

# Add GitHub as remote (SSH)
git remote add origin git@github.com:YOUR-USERNAME/klipper-setup.git

# Push to GitHub
git branch -M main
git push -u origin main
```

---

## 🔄 Method 3: Using GitHub CLI (gh)

### Install GitHub CLI

```bash
# Debian/Ubuntu
sudo apt install gh

# Or download from https://cli.github.com/
```

### Authenticate and Push

```bash
cd /home/claude/klipper-setup

# Login to GitHub
gh auth login

# Create repository and push
gh repo create klipper-setup --public --source=. --remote=origin --push
```

---

## ✅ Verify Your Repository

After uploading, verify everything is correct:

1. **Check files are uploaded:**
   - All scripts (.sh files)
   - All documentation (.md files)
   - config.env
   - examples/

2. **Check file permissions:**
   - Scripts should be executable (GitHub preserves this)

3. **Test clone:**
   ```bash
   cd /tmp
   git clone https://github.com/YOUR-USERNAME/klipper-setup.git
   cd klipper-setup
   ls -la
   ```

---

## 📝 Update Documentation with Your Repo URL

After uploading, update these files with your actual GitHub URL:

### 1. README.md
Find and replace `<your-repo-url>` with your actual URL:
```bash
cd /home/claude/klipper-setup
sed -i 's|<your-repo-url>|https://github.com/YOUR-USERNAME/klipper-setup.git|g' *.md
```

### 2. Commit and Push Changes
```bash
git add *.md
git commit -m "Update documentation with repository URL"
git push
```

---

## 🎯 Quick Reference

### Common Git Commands

```bash
# Check status
git status

# View commits
git log --oneline

# Make changes and commit
git add .
git commit -m "Your commit message"
git push

# Pull latest changes
git pull

# View remotes
git remote -v

# Change remote URL
git remote set-url origin NEW_URL
```

---

## 🚀 Using the Repository

### For Fresh Installation:

```bash
# On your Raspberry Pi
cd ~
git clone https://github.com/YOUR-USERNAME/klipper-setup.git
cd klipper-setup
./make_executable.sh
nano config.env  # Configure settings
./install.sh
```

### For Updates:

```bash
cd ~/klipper-setup
git pull
./install.sh  # Re-run if needed
```

---

## 📦 Repository Information

Once uploaded, your repository will contain:

- **18 files**
- **~6,500 lines** of code and documentation
- **~180KB** total size
- **Complete setup system** for Klipper

### Main Files:
- `README.md` - Main documentation
- `QUICKSTART.md` - 5-minute setup guide
- `install.sh` - Main installer
- `config.env` - Configuration file
- `scripts/` - Component installers
- `examples/` - Example configurations

---

## 🎉 Next Steps

1. ✅ Upload repository to GitHub
2. ✅ Update documentation with your repo URL
3. ✅ Share with the community (if public)
4. ✅ Test installation on a fresh Raspberry Pi
5. ✅ Star your own repository! ⭐

---

## 💡 Pro Tips

### Make Repository Discoverable

Add these topics to your GitHub repository:
- `klipper`
- `3d-printing`
- `raspberry-pi`
- `happy-hare`
- `mmu`
- `automation`
- `mainsail`
- `moonraker`

### Add a License

Consider adding a license (MIT recommended for open source):

```bash
# In your repo directory
curl -o LICENSE https://raw.githubusercontent.com/licenses/license-templates/master/templates/mit.txt
# Edit LICENSE with your name and year
git add LICENSE
git commit -m "Add MIT license"
git push
```

### Create Releases

After testing, create a release:

1. Go to your repo on GitHub
2. Click "Releases" → "Create a new release"
3. Tag: `v1.0.0`
4. Title: `Version 1.0.0 - Initial Release`
5. Description: Copy from CHANGELOG.md
6. Publish release

---

## 🐛 Troubleshooting

### Push Rejected

If git push fails:

```bash
# Pull first, then push
git pull --rebase
git push
```

### Authentication Failed

For HTTPS:
```bash
# Use personal access token as password
# Get token from: https://github.com/settings/tokens
```

For SSH:
```bash
# Test SSH connection
ssh -T git@github.com
```

### Wrong Remote

If you added wrong remote:
```bash
git remote remove origin
git remote add origin CORRECT_URL
```

---

**Ready to share your amazing Klipper setup system!** 🎉
