# Samba Alpine Container

Minimal Alpine-based Docker image running Samba. Provides an authenticated share at container path ` /storage`.

## Key files

- `Dockerfile` — builds the image.
- `docker-entrypoint.sh` — creates user/group, enforces ownership/permissions and adds Samba user using `SMB_PASS`.
- `smb.conf` — Samba configuration shipped into the image.

## Quick start

1. Build the image (see below).
2. Run the container making sure to provide `SMB_PASS` (required).

Important: `SMB_PASS` is required at container runtime. The entrypoint will exit if it is not set.

## Environment variables

- `SMB_PASS` (required) — password for Samba user.
- `SMB_USER` (default: `smbshare`)
- `SMB_GROUP` (default: `smbgroup`)
- `SMB_UID` (default: `1000`)
- `SMB_GID` (default: `1000`)
- `SMB_CONF` (default: `/etc/samba/smb.conf`)

You can override these at `docker run` time (examples below).

## smb.conf notes and improvements

- `read only = no` is the canonical option to make a share writable. `writable = yes` is a synonym and will also work,
  but Samba processes the last parsed option; keep only one to avoid confusion.
- `valid users = @smbgroup` restricts access to members of the group `smbgroup` (preferred if you create a system
  group).
- The share uses:
    - `create mask = 0664`
    - `directory mask = 0775`
    - `inherit permissions = yes`
      These are reasonable when the underlying filesystem and ownership allow group write access.
- The container's entrypoint ensures `/storage` exists, sets owner to `SMB_USER:SMB_GROUP` and runs
  `chmod 2775 /storage` by default. If you prefer more restrictive access, adjust the entrypoint or mount point
  permissions.

## Permission mask difference (brief)

- `2775` (e.g., as a directory mode):
    - Octal: `2` = setgid bit; `7` owner = `rwx`; `7` group = `rwx`; `5` others = `r-x`.
    - Effect: files/dirs created inside inherit the group, and group members get full read/write/execute for
      directories.
- `0700`:
    - Owner only: `rwx` for owner; no permissions for group or others.
    - Effect: only owner can access — not suitable for multi-user Samba shares.

## Security notes

- Passing `SMB_PASS` via environment variables is convenient but exposes the secret in `docker inspect` and process
  lists. For production, use Docker secrets, a bind-mounted credential file, or a secrets manager.
- Avoid leaving `guest ok = yes` if authentication is required.

## Docker build

Build the image from the directory containing `Dockerfile`, `smb.conf`, and `docker-entrypoint.sh`:

```bash
docker build -t samba-alpine .
```

## Docker run

Basic run example (host folder `/host/storage` mapped to container `/storage`):

```bash
docker run -d \
  --name samba \
  -p 139:139 -p 445:445 \
  -v /host/storage:/storage \
  -e SMB_PASS='YourStrongPassword' \
  samba-alpine
```

Alternative: use an env file (`.env`) containing `SMB_PASS=YourStrongPassword`:

```bash
docker run -d \
  --name samba \
  -p 139:139 -p 445:445 \
  -v /host/storage:/storage \
  --env-file .env \
  samba-alpine
```

For improved secret handling (Docker swarm or Docker Compose with secrets) use the platform's secrets feature rather
than plain environment variables.
