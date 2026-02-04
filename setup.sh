#!/bin/bash

#===============================================================================
# Claude Code VPS Setup Script v1.0
# For Ubuntu 24.04 LTS
# 
# Quick install:
#   curl -fsSL https://raw.githubusercontent.com/bwapr777-jpg/claude-code-vps-setup/main/setup.sh -o setup.sh && chmod +x setup.sh && ./setup.sh
#===============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'

print_step() { echo -e "${BLUE}[STEP]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

clear
echo -e "${CYAN}"
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║           Claude Code VPS Setup Script v1.0                   ║"
echo "║           Ubuntu 24.04 LTS - Interactive                      ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

if [ "$EUID" -ne 0 ]; then
    print_error "This script must be run as root"
    echo "Please run: sudo bash setup.sh"
    exit 1
fi

#===============================================================================
# Interactive Prompts
#===============================================================================
echo -e "${YELLOW}Please answer the following questions:${NC}"
echo ""

# Username
while true; do
    read -p "$(echo -e ${CYAN}Enter username to create: ${NC})" USERNAME
    if [ -z "$USERNAME" ]; then
        print_error "Username cannot be empty"
    elif [[ ! "$USERNAME" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        print_error "Invalid username. Use lowercase letters, numbers, underscore, hyphen"
    else
        break
    fi
done

# Password
while true; do
    read -s -p "$(echo -e ${CYAN}Enter password for $USERNAME: ${NC})" PASSWORD
    echo ""
    if [ -z "$PASSWORD" ]; then
        print_error "Password cannot be empty"
        continue
    fi
    if [ ${#PASSWORD} -lt 6 ]; then
        print_error "Password must be at least 6 characters"
        continue
    fi
    read -s -p "$(echo -e ${CYAN}Confirm password: ${NC})" PASSWORD_CONFIRM
    echo ""
    if [ "$PASSWORD" != "$PASSWORD_CONFIRM" ]; then
        print_error "Passwords do not match"
    else
        break
    fi
done

# Anthropic API Key (optional)
echo ""
echo -e "${YELLOW}Claude Code Authentication:${NC}"
echo "  Option 1: Enter API key now (recommended for headless servers)"
echo "  Option 2: Leave blank to authenticate via browser later"
echo ""
read -s -p "$(echo -e ${CYAN}Anthropic API Key [leave blank to skip]: ${NC})" API_KEY
echo ""

# Node.js version
echo ""
read -p "$(echo -e ${CYAN}Node.js version [22]: ${NC})" NODE_VERSION
NODE_VERSION=${NODE_VERSION:-22}

# Install pnpm?
read -p "$(echo -e ${CYAN}Install pnpm? [Y/n]: ${NC})" INSTALL_PNPM
INSTALL_PNPM=${INSTALL_PNPM:-Y}

# System update?
read -p "$(echo -e ${CYAN}Update & upgrade system packages? [Y/n]: ${NC})" DO_UPDATE
DO_UPDATE=${DO_UPDATE:-Y}

# Confirmation
echo ""
echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}Configuration Summary:${NC}"
echo -e "  Username:        ${GREEN}$USERNAME${NC}"
echo -e "  Password:        ${GREEN}$(echo $PASSWORD | sed 's/./*/g')${NC}"
echo -e "  API Key:         ${GREEN}$([ -n "$API_KEY" ] && echo "Provided" || echo "Will authenticate later")${NC}"
echo -e "  Node.js:         ${GREEN}v$NODE_VERSION${NC}"
echo -e "  Install pnpm:    ${GREEN}$INSTALL_PNPM${NC}"
echo -e "  System update:   ${GREEN}$DO_UPDATE${NC}"
echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
echo ""

read -p "$(echo -e ${CYAN}Proceed with installation? [Y/n]: ${NC})" CONFIRM
CONFIRM=${CONFIRM:-Y}

if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

echo ""
print_step "Starting installation..."
echo ""

#===============================================================================
# Step 1: System Update & Upgrade
#===============================================================================
if [[ "$DO_UPDATE" =~ ^[Yy]$ ]]; then
    print_step "Updating and upgrading system packages..."
    apt update -y
    apt upgrade -y
    print_success "System updated and upgraded"
else
    print_warning "Skipping system update"
fi

#===============================================================================
# Step 2: Create user
#===============================================================================
print_step "Creating user '$USERNAME'..."

if id "$USERNAME" &>/dev/null; then
    print_warning "User '$USERNAME' already exists, updating password"
    echo "$USERNAME:$PASSWORD" | chpasswd
else
    useradd -m -s /bin/bash "$USERNAME"
    echo "$USERNAME:$PASSWORD" | chpasswd
    print_success "User '$USERNAME' created"
fi

#===============================================================================
# Step 3: Add user to sudo group
#===============================================================================
print_step "Adding '$USERNAME' to sudo group..."

if groups "$USERNAME" | grep -q "\bsudo\b"; then
    print_warning "User '$USERNAME' is already in sudo group"
else
    usermod -aG sudo "$USERNAME"
    print_success "User added to sudo group"
fi

#===============================================================================
# Step 4: Install Node.js
#===============================================================================
print_step "Installing Node.js ${NODE_VERSION}.x LTS..."

if command -v node &>/dev/null; then
    CURRENT_NODE=$(node --version)
    print_warning "Node.js already installed: $CURRENT_NODE"
else
    curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION}.x | bash -
    apt-get install -y nodejs
    print_success "Node.js $(node --version) installed"
fi

#===============================================================================
# Step 5: Install essential tools
#===============================================================================
print_step "Installing essential development tools..."

apt-get install -y git build-essential curl wget unzip > /dev/null 2>&1

print_success "Development tools installed"

#===============================================================================
# Step 6: Configure npm and install Claude Code
#===============================================================================
print_step "Configuring npm and installing Claude Code for '$USERNAME'..."

INSTALL_PNPM_FLAG="$INSTALL_PNPM"
API_KEY_VALUE="$API_KEY"

USER_HOME=$(eval echo ~$USERNAME)

USER_SETUP_SCRIPT=$(mktemp)
cat > "$USER_SETUP_SCRIPT" << USERSCRIPT
#!/bin/bash
set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "\${BLUE}[USER SETUP]\${NC} Configuring npm global directory..."

mkdir -p ~/.npm-global
npm config set prefix '~/.npm-global'

# Setup .bashrc
cat >> ~/.bashrc << 'BASHRC'

# npm global packages
export PATH=~/.npm-global/bin:\$PATH

# Claude Code aliases
alias cc='claude'
alias ccb='claude --dangerously-skip-permissions'
alias ccr='claude /resume'

# Start in projects folder
cd ~/projects 2>/dev/null || true
BASHRC

# Add API key if provided
if [ -n "$API_KEY_VALUE" ]; then
    echo "" >> ~/.bashrc
    echo "# Anthropic API Key" >> ~/.bashrc
    echo "export ANTHROPIC_API_KEY=\"$API_KEY_VALUE\"" >> ~/.bashrc
fi

export PATH=~/.npm-global/bin:\$PATH

echo -e "\${BLUE}[USER SETUP]\${NC} Installing Claude Code..."
npm install -g @anthropic-ai/claude-code

if [[ "$INSTALL_PNPM_FLAG" =~ ^[Yy]$ ]]; then
    echo -e "\${BLUE}[USER SETUP]\${NC} Installing pnpm..."
    npm install -g pnpm
fi

echo -e "\${BLUE}[USER SETUP]\${NC} Creating projects directory..."
mkdir -p ~/projects

echo -e "\${GREEN}[USER SETUP]\${NC} User configuration complete!"
USERSCRIPT

chmod +x "$USER_SETUP_SCRIPT"
su - "$USERNAME" -c "bash $USER_SETUP_SCRIPT"
rm "$USER_SETUP_SCRIPT"

print_success "Claude Code installed for '$USERNAME'"

#===============================================================================
# Step 7: Setup SSH directory
#===============================================================================
print_step "Setting up SSH directory..."

mkdir -p "$USER_HOME/.ssh"
chmod 700 "$USER_HOME/.ssh"
touch "$USER_HOME/.ssh/authorized_keys"
chmod 600 "$USER_HOME/.ssh/authorized_keys"
chown -R "$USERNAME:$USERNAME" "$USER_HOME/.ssh"

print_success "SSH directory configured"

#===============================================================================
# Get installed versions
#===============================================================================
NODE_VER=$(node --version)
NPM_VER=$(npm --version)
CLAUDE_VER=$(su - "$USERNAME" -c "export PATH=~/.npm-global/bin:\$PATH && claude --version 2>/dev/null" || echo "installed")
SERVER_IP=$(hostname -I | awk '{print $1}')

#===============================================================================
# Final Summary
#===============================================================================
clear
echo ""
echo -e "${GREEN}"
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║                    SETUP COMPLETE!                            ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${MAGENTA}                    INSTALLATION DETAILS                       ${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Server:${NC}"
echo -e "  IP Address:      ${GREEN}$SERVER_IP${NC}"
echo ""
echo -e "${YELLOW}Credentials:${NC}"
echo -e "  Username:        ${GREEN}$USERNAME${NC}"
echo -e "  Password:        ${GREEN}$PASSWORD${NC}"
echo ""
echo -e "${YELLOW}Installed:${NC}"
echo -e "  Node.js:         ${GREEN}$NODE_VER${NC}"
echo -e "  npm:             ${GREEN}$NPM_VER${NC}"
echo -e "  Claude Code:     ${GREEN}$CLAUDE_VER${NC}"
[[ "$INSTALL_PNPM_FLAG" =~ ^[Yy]$ ]] && echo -e "  pnpm:            ${GREEN}installed${NC}"
echo ""
echo -e "${YELLOW}API Key:${NC}"
if [ -n "$API_KEY_VALUE" ]; then
    echo -e "  Status:          ${GREEN}Configured in ~/.bashrc${NC}"
    echo -e "  Key:             ${GREEN}${API_KEY_VALUE:0:10}...${API_KEY_VALUE: -4}${NC}"
else
    echo -e "  Status:          ${YELLOW}Not set - authenticate on first run${NC}"
fi
echo ""
echo -e "${YELLOW}Directories:${NC}"
echo -e "  Home:            ${GREEN}/home/$USERNAME${NC}"
echo -e "  Projects:        ${GREEN}/home/$USERNAME/projects${NC} (auto cd on login)"
echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${MAGENTA}                      HOW TO USE                               ${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Connect:${NC}"
echo -e "  ${CYAN}ssh $USERNAME@$SERVER_IP${NC}"
echo -e "  or: ${CYAN}su - $USERNAME${NC}"
echo ""
echo -e "${YELLOW}Claude Code Commands:${NC}"
echo ""
echo -e "  ${GREEN}claude${NC}                              - Start normally"
echo -e "  ${GREEN}claude --dangerously-skip-permissions${NC} - Auto-approve commands"
echo -e "  ${GREEN}claude /resume${NC}                      - Resume last session"
echo -e "  ${GREEN}claude --help${NC}                       - See all options"
echo ""
echo -e "${YELLOW}Shortcuts (aliases):${NC}"
echo ""
echo -e "  ${GREEN}cc${NC}   = claude"
echo -e "  ${GREEN}ccb${NC}  = claude --dangerously-skip-permissions"
echo -e "  ${GREEN}ccr${NC}  = claude /resume"
echo ""
if [ -z "$API_KEY_VALUE" ]; then
    echo -e "${YELLOW}First-time Authentication:${NC}"
    echo -e "  Run 'claude' and it will show a URL to authenticate in browser."
    echo -e "  Or set API key: ${CYAN}export ANTHROPIC_API_KEY=your_key${NC}"
    echo ""
fi
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${GREEN}Save these details somewhere safe!${NC}"
echo ""
echo -e "${GREEN}Happy coding with Claude! 🚀${NC}"
echo ""
