# Claude Code VPS Setup Script

Automated **interactive** setup script for Claude Code on Ubuntu 24.04 LTS VPS servers.

## Quick Start

SSH into your VPS as root and run:

```bash
curl -fsSL https://raw.githubusercontent.com/bwapr777-jpg/claude-code-vps-setup/main/setup.sh -o setup.sh && chmod +x setup.sh && ./setup.sh
```

## Features

- ✅ System update & upgrade (optional)
- ✅ Creates non-root user with sudo
- ✅ Sets password (prompted securely)
- ✅ Optional Anthropic API key setup
- ✅ Installs Node.js 22 LTS (configurable)
- ✅ Installs Claude Code + pnpm
- ✅ Creates ~/projects folder (auto cd on login)
- ✅ Adds handy aliases
- ✅ Shows full summary with credentials at end

## Prompts

The script will ask you for:
- Username
- Password (with confirmation)
- Anthropic API Key (optional)
- Node.js version (default: 22)
- Install pnpm? (default: yes)
- Update system? (default: yes)

## After Setup

```bash
ssh username@server-ip
claude
```

## Claude Code Commands

| Command | Description |
|---------|-------------|
| `claude` | Start normally |
| `claude --dangerously-skip-permissions` | Auto-approve all commands |
| `claude /resume` | Resume last session |
| `claude --help` | See all options |

## Aliases

| Alias | Command |
|-------|---------|
| `cc` | `claude` |
| `ccb` | `claude --dangerously-skip-permissions` |
| `ccr` | `claude /resume` |

## Tested On

- Hostinger VPS
- DigitalOcean Droplets
- Vultr VPS
- Hetzner Cloud

## License

MIT
