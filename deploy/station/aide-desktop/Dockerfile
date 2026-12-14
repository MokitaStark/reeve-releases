FROM debian:trixie-slim

ARG APT_MIRROR=
ARG AIDE_UID=1001
ARG AIDE_GID=1001
ARG REEVE_CLI_REPO=MokitaStark/reeve-releases
ARG REEVE_CLI_GITEE_REPO=mokitaCheng/reeve-releases
ARG REEVE_CLI_VERSION=latest
ARG USE_CHINA_MIRROR=0

ENV DEBIAN_FRONTEND=noninteractive \
    DISPLAY=:99 \
    DISPLAY_WIDTH=1280 \
    DISPLAY_HEIGHT=720

RUN if [ -n "$APT_MIRROR" ]; then \
        for f in /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources; do \
            if [ -f "$f" ]; then \
                sed -i \
                    -e "s|https\\?://security\\.debian\\.org/debian-security|${APT_MIRROR%/}-security|g" \
                    -e "s|https\\?://deb\\.debian\\.org/debian-security|${APT_MIRROR%/}-security|g" \
                    -e "s|https\\?://deb\\.debian\\.org/debian|${APT_MIRROR%/}|g" \
                    "$f"; \
            fi; \
        done; \
    fi \
    && apt-get -o Acquire::ForceIPv4=true -o Acquire::http::Timeout=15 update \
    && apt-get -o Acquire::ForceIPv4=true -o Acquire::http::Timeout=30 install -y --no-install-recommends \
        ca-certificates \
        chromium \
        curl \
        fonts-dejavu-core \
        fonts-wqy-zenhei \
        git \
        jq \
        openbox \
        procps \
        python3 \
        scrot \
        tini \
        xdotool \
        xterm \
        xvfb \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid "${AIDE_GID}" aide \
    && useradd --uid "${AIDE_UID}" --gid "${AIDE_GID}" --create-home --shell /bin/bash aide \
    && mkdir -p /workspace /profile /pty \
    && chown -R aide:aide /workspace /profile /pty

COPY agent.py entrypoint.sh install-reeve-cli.sh reeve-cl* /tmp/aide-stage/
RUN mv /tmp/aide-stage/agent.py /usr/local/bin/aide_agent.py \
    && mv /tmp/aide-stage/entrypoint.sh /usr/local/bin/aide-desktop-entrypoint \
    && chmod 0755 /usr/local/bin/aide_agent.py /usr/local/bin/aide-desktop-entrypoint /tmp/aide-stage/install-reeve-cli.sh \
    && REEVE_CLI_REPO="${REEVE_CLI_REPO}" \
       REEVE_CLI_GITEE_REPO="${REEVE_CLI_GITEE_REPO}" \
       REEVE_CLI_VERSION="${REEVE_CLI_VERSION}" \
       USE_CHINA_MIRROR="${USE_CHINA_MIRROR}" \
       /tmp/aide-stage/install-reeve-cli.sh /tmp/aide-stage/reeve-cli \
    && rm -rf /tmp/aide-stage

USER aide:aide
WORKDIR /workspace

EXPOSE 18799 9222

HEALTHCHECK --interval=15s --timeout=5s --start-period=15s --retries=3 \
    CMD curl -fsS http://127.0.0.1:18799/health >/dev/null || exit 1

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/aide-desktop-entrypoint"]
