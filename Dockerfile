# Non-hardened alternative
#FROM debian:stable-slim

# Hardened
FROM dhi.io/debian-base:trixie-debian13-dev

# Build arguments
ARG TARGETARCH
ARG TARGETOS

ARG CONTAINER_USER=user
ARG CONTAINER_GROUP=user

ARG CONTAINER_USER_ID=1000
ARG CONTAINER_GROUP_ID=1000

ARG DEBIAN_FRONTEND=noninteractive

ARG WORKSPACE_ROOT_DIR="/home/${CONTAINER_USER}"

ARG COPILOT_CLI_RELEASE_VERSION="latest"

WORKDIR "${WORKSPACE_ROOT_DIR}"

# OCI Standard Labels
# https://github.com/opencontainers/image-spec/blob/main/annotations.md
LABEL org.opencontainers.image.description="GitHub Copilot CLI container and tooling"

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    bash \
    bash-completion \
    bc \
    ca-certificates \
    curl \
    dnsutils \
    git \
    gzip \
    iproute2 \
    iputils-ping \
    jq \
    kmod \
    less \
    lsof \
    openssh-client \
    pigz \
    procps \
    psmisc \
    ripgrep \
    rsync \
    socat \
    unzip \
    wget \
    whois \
  && apt-get clean \
  && apt-get autoremove -y \
  && rm -rf /var/lib/apt/lists/* \
  && update-alternatives --set pager /usr/bin/less \
  && sed -i 's/ID=.*/ID=debian/' /etc/os-release

COPY "./tools.yaml" "/usr/local/bin/tools.yaml"

RUN if getent group "${CONTAINER_GROUP_ID}" > /dev/null; then \
      _existing_group="$(getent group "${CONTAINER_GROUP_ID}" | cut -d: -f1)"; \
      if [ "${_existing_group}" != "${CONTAINER_GROUP}" ]; then \
        groupmod -n "${CONTAINER_GROUP}" "${_existing_group}"; \
      fi; \
    else \
      groupadd --gid "${CONTAINER_GROUP_ID}" "${CONTAINER_GROUP}"; \
    fi \
    && if getent passwd "${CONTAINER_USER_ID}" > /dev/null; then \
         _existing_user="$(getent passwd "${CONTAINER_USER_ID}" | cut -d: -f1)"; \
         if [ "${_existing_user}" != "${CONTAINER_USER}" ]; then \
           if [ -d "/home/${_existing_user}" ]; then \
             mv "/home/${_existing_user}" "/home/${CONTAINER_USER}"; \
           fi; \
           usermod -d "/home/${CONTAINER_USER}" -l "${CONTAINER_USER}" "${_existing_user}"; \
         fi; \
       else \
         useradd \
           --uid "${CONTAINER_USER_ID}" \
           --gid "${CONTAINER_GROUP_ID}" \
           --groups "${CONTAINER_GROUP}" \
           -M -d "${WORKSPACE_ROOT_DIR}" \
           -s /bin/bash \
           "${CONTAINER_USER}"; \
       fi \
    && mkdir -p /workspace \
    && chown -R "${CONTAINER_USER}:${CONTAINER_GROUP}" "${WORKSPACE_ROOT_DIR}" /workspace \
  # Install development tools and configure Docker-in-Docker
  && if [ "${TARGETARCH}" = "amd64" ]; then \
  TOOLBOX_VERSION=$(git ls-remote --refs --sort='version:refname' \
      --tags "https://github.com/googleapis/mcp-toolbox" \
      | grep -vE 'alpha|beta|rc|dev|None|list|nightly|\{' | cut -d'/' -f3 \
      | tail -n 1) \
  && curl -fsSL -o "/usr/local/bin/toolbox" \
       "https://storage.googleapis.com/mcp-toolbox-for-databases/${TOOLBOX_VERSION}/${TARGETOS}/${TARGETARCH}/toolbox" \
  && chmod +x "/usr/local/bin/toolbox"; \
  fi \
  && curl -fsSL "https://raw.githubusercontent.com/github/copilot-cli/refs/heads/main/install.sh" \
     | VERSION="${COPILOT_CLI_RELEASE_VERSION}" bash \
  # Install uv (Python package manager)
  && curl -LsSf "https://astral.sh/uv/install.sh" \
      | UV_INSTALL_DIR=/usr/local/bin bash \
  # Install bun (all-in-one JS toolkit)
  && curl -fsSL "https://bun.com/install" \
      | BUN_INSTALL=/usr/local bash \
  # Install mdflow
  && BUN_INSTALL=/usr/local bun install --global mdflow \
  # Install fabric
  && curl -fsSL "https://raw.githubusercontent.com/danielmiessler/fabric/main/scripts/installer/install.sh" \
     | INSTALL_DIR=/usr/local/bin bash \
  # Install Docker-in-Docker (pre-release)
  # Note: DinD via QEMU on ARM64 not supported
  # (ARM64 requires ARM64 kernel from host, not available on AMD64 host)
  && curl -fsSL "https://test.docker.com" | sh; \
  getent group docker >/dev/null 2>&1 || groupadd --system docker; \
  if getent group docker > /dev/null 2>&1; then \
    usermod -aG docker "${CONTAINER_USER}"; \
  fi

# Switch to non-root user
USER "${CONTAINER_USER}:${CONTAINER_GROUP}"

RUN cp /etc/skel/.bashrc "${HOME}"

WORKDIR /workspace

CMD ["copilot"]
