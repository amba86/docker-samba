# This `Dockerfile` builds a minimal Alpine-based image that runs the Samba server (`smbd`).
# It installs `samba` and `samba-client`, prepares `\storage` and `\etc\samba`, copies configuration
# and entrypoint files, exposes SMB ports `139` and `445`, and defines a `HEALTHCHECK` using `smbclient`.
# The container executes `smbd` in the foreground to forward signals and remain running.
# The following links were used as references to build this Dockerfile:
# https://docs.docker.com/build/concepts/dockerfile/
# https://wiki.alpinelinux.org/wiki/Setting_up_a_Samba_server
# https://github.com/dockur/samba
# https://www.samba.org/samba/docs/current/man-html/smb.conf.5.html

# Dockerfile
FROM alpine:latest

LABEL org.opencontainers.image.title="samba-alpine" \
      org.opencontainers.image.description="Minimal Alpine image running Samba" \
      org.opencontainers.image.maintainer="amba86"

ENV SMB_USER=smbshare \
    SMB_GROUP=smbgroup \
    SMB_UID=1000 \
    SMB_GID=1000 \
    SMB_CONF=/etc/samba/smb.conf \
    ENTRYPOINT_PATH=/usr/local/bin/docker-entrypoint.sh

# Install server + client (for healthcheck), create dirs and set minimal permissions
RUN apk add --no-cache samba samba-client \
    && mkdir -p /storage /etc/samba

VOLUME ["/storage"]

# Copy samba config and entrypoint
COPY smb.conf $SMB_CONF
COPY docker-entrypoint.sh $ENTRYPOINT_PATH
RUN chmod 0644 $SMB_CONF \
    && chmod +x $ENTRYPOINT_PATH

EXPOSE 139/tcp 445/tcp

# Adjust user/password when needed
HEALTHCHECK --interval=60s --timeout=30s --start-period=10s \
  CMD smbclient --configfile=/etc/samba/smb.conf -L //localhost -U% -m SMB3 || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

# Exec smbd to forward signals
CMD sh -c 'exec smbd --configfile="$SMB_CONF" --foreground --debug-stdout -d 1 --no-process-group'
