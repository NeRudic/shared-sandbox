# ==============================================================================
# Dev environment image — Debian 12 + Node.js LTS + Python 3 + Claude CLI.
#
# Build:  docker compose build
# Run:    docker compose up -d
# Shell:  docker compose exec shared-dev bash
# ==============================================================================

FROM debian:12-slim

# ---- system packages ---------------------------------------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        git \
        gnupg \
        python3 \
        python3-pip \
        python3-venv \
        jq \
        unzip \
        wget \
        bash \
    ; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# ---- Node.js LTS (NodeSource) ------------------------------------------------
RUN set -eux; \
    mkdir -p /etc/apt/keyrings; \
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
        | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg; \
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" \
        > /etc/apt/sources.list.d/nodesource.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends nodejs; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# ---- global npm packages -----------------------------------------------------
RUN npm install -g \
    typescript \
    ts-node \
    nodemon \
    @anthropic-ai/claude-code

# ---- non-root user -----------------------------------------------------------
RUN groupadd --gid 1000 dev; \
    useradd --uid 1000 --gid 1000 --shell /bin/bash --create-home dev

# ---- writable directories ----------------------------------------------------
RUN mkdir -p \
    /home/dev/.npm \
    /home/dev/.cache \
    /home/dev/.local \
    /home/dev/projects \
    ; \
    chown -R dev:dev /home/dev

# ---- environment docs --------------------------------------------------------
COPY CLAUDE.md /home/dev/CLAUDE.md
RUN chown dev:dev /home/dev/CLAUDE.md

# ---- entrypoint --------------------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /home/dev/projects
USER dev
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
