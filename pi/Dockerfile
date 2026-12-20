ARG BASE_IMAGE=jzer7/agent:base-latest
FROM ${BASE_IMAGE}

# Cursor AI agent installed from offline/pinned repository installer script
# hadolint ignore=DL3022
COPY --from=assets --chmod=+x /pi-install.sh /tmp/pi-install.sh

# Pi
RUN <<EOT
    /tmp/pi-install.sh
EOT

WORKDIR /workspace
ENTRYPOINT ["pi"]
