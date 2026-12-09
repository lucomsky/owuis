FROM ghcr.io/open-webui/open-terminal:latest

USER root

RUN apt-get update && apt-get install -y --no-install-recommends \
    dbus-x11 \
    gnome-keyring \
    libsecret-1-0 \
    libsecret-tools \
    && rm -rf /var/lib/apt/lists/*

COPY keyring-entrypoint.sh /usr/local/bin/keyring-entrypoint.sh
RUN chmod +x /usr/local/bin/keyring-entrypoint.sh

USER user

# Shared D-Bus session socket so both PID 1 (open-terminal -> agy acp)
# and `docker compose exec` (agy acp --login) see the same unlocked keyring.
ENV DBUS_SESSION_BUS_ADDRESS="unix:path=/tmp/owuis-dbus-session"

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/keyring-entrypoint.sh"]
CMD ["run"]
