ARG BASE_IMAGE=node:26.15.0-trixie-slim
FROM ${BASE_IMAGE}

ENV LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    UV_SYSTEM_PYTHON=1
ARG DEBIAN_FRONTEND=noninteractive
ARG PYTHON_VER=3.14
ARG AGENT_NAME=agent

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

RUN <<EOT
    apt-get update
    apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        fd-find \
        file \
        git \
        make \
        procps \
        ripgrep \
        sudo \
        unzip \
        wget \
        xz-utils
    apt-get clean
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
EOT

# Build-args for UID/GID alignment: set these 2 arguments when building the
# docker image. When set to the host user's UID/GID  the container can mount
# files owned by the user.
ARG AGENT_UID=1000
ARG AGENT_GID=1000
ARG AGENT_HOME="/home/${AGENT_NAME}"

# The base image has a user and group named "node".
# Re-purpose it for the agent with the name, UID and GID.
RUN <<EOT
    groupmod -o -g $AGENT_GID \
                -n ${AGENT_NAME} \
                node
    usermod  -o -u $AGENT_UID \
                -g $AGENT_GID \
                -d ${AGENT_HOME} \
                -m -l ${AGENT_NAME} \
                node
EOT
USER ${AGENT_UID}:${AGENT_GID}

# uv (python) installed from offline/pinned repository installer script
# hadolint ignore=DL3022
COPY --from=assets --chown=${AGENT_NAME}:${AGENT_NAME} --chmod=+x /uv-install.sh /tmp/uv-install.sh

RUN <<EOT
    /tmp/uv-install.sh
    ls -l /tmp/uv-install.sh
    rm -f /tmp/uv-install.sh
    source $HOME/.local/bin/env
    uv python install ${PYTHON_VER} --default
EOT

ENV PATH="${AGENT_HOME}/.local/bin:$PATH"

WORKDIR ${AGENT_HOME}
