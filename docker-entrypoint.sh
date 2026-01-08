#!/bin/sh
set -eu

: "${SMB_USER:=smbshare}"
: "${SMB_GROUP:=smbgroup}"
: "${SMB_UID:=1000}"
: "${SMB_GID:=1000}"
: "${SMB_CONF:=/etc/samba/smb.conf}"

if [ -z "${SMB_PASS:-}" ]; then
  echo "Error: SMB_PASS environment variable is required" >&2
  exit 1
fi

# Create group if needed
if ! getent group "$SMB_GROUP" >/dev/null 2>&1; then
  addgroup -g "$SMB_GID" "$SMB_GROUP" || addgroup "$SMB_GROUP"
fi

# Create user if needed
if ! id -u "$SMB_USER" >/dev/null 2>&1; then
  adduser -D -u "$SMB_UID" -G "$SMB_GROUP" "$SMB_USER"
fi

# Ensure /storage exists and has correct ownership/permissions
mkdir -p /storage
chown "$SMB_USER:$SMB_GROUP" /storage || true
chmod 2775 /storage || true

# Add samba user (idempotent)
if ! pdbedit -L -w | grep -q "^$SMB_USER:"; then
  (printf '%s\n%s\n' "$SMB_PASS" "$SMB_PASS") | smbpasswd -s -a "$SMB_USER"
fi

# Exec final command
exec "$@"
