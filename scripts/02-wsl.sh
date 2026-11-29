#!/bin/bash

# Exit on errors, unset variables, and pipeline failures
set -euo pipefail

# Load logger functions: log(), error()
source "$(dirname "${BASH_SOURCE[0]}")/../lib/logger.sh"

log "=== WSL2 Configuration ==="

# BLOCK: Configure WSL2 system behavior
# PURPOSE: Prevent accidental use of Windows tools when Linux versions are intended
# DETAILS: Creates /etc/wsl.conf with one setting if no [interop] section exists already:
#          - [interop] appendWindowsPath=false: Prevents Windows PATH from being added to WSL PATH.
#            Keeps Linux PATH clean and avoids conflicts with Windows programs.
#          If an [interop] section already exists, the script skips changes and prints a note.
#          Requires WSL restart to take effect.
# IMPORTANCE: RECOMMENDED - Keeps Linux and Windows tools separated and prevents confusion.
#             Can be skipped if you intentionally want Windows programs on the WSL PATH.
log "Configuring WSL2 system behavior..."

# If an interop section already exists, leave it untouched
if [ -f /etc/wsl.conf ] && sudo grep -q "^\[interop\]" /etc/wsl.conf; then
	log "Existing [interop] section found in /etc/wsl.conf; skipping changes."
	log "  Note: Update it manually if you want appendWindowsPath=false."
	exit 0
fi

# Preserve existing wsl.conf before we append our block
if [ -f /etc/wsl.conf ]; then
	log "Backing up existing /etc/wsl.conf to /etc/wsl.conf.bak"
	sudo cp /etc/wsl.conf /etc/wsl.conf.bak
fi

# Append interop section (or create the file) without touching other settings
tmp_file=$(mktemp)
[ -f /etc/wsl.conf ] && sudo cat /etc/wsl.conf | tee "$tmp_file" >/dev/null
cat <<'EOF' >> "$tmp_file"

[interop]
appendWindowsPath=false
EOF

sudo mv "$tmp_file" /etc/wsl.conf
sudo chown root:root /etc/wsl.conf
sudo chmod 644 /etc/wsl.conf

# Verify wsl.conf was written correctly
log "Verifying wsl.conf configuration..."
if ! sudo grep -q "^\[interop\]" /etc/wsl.conf; then
    error "[interop] section not found in /etc/wsl.conf"
    exit 1
fi
if ! sudo grep -q "^appendWindowsPath=false" /etc/wsl.conf; then
    error "appendWindowsPath=false not found in /etc/wsl.conf"
    exit 1
fi

log "✓ WSL2 configuration complete"
log "  Note: Run 'wsl --shutdown' from Windows PowerShell to apply changes"
