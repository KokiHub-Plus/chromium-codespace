FROM mcr.microsoft.com/devcontainers/base:ubuntu

ENV DEBIAN_FRONTEND=noninteractive
ENV DISPLAY=:99
ENV VNC_PORT=5900
ENV NOVNC_PORT=6080

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        chromium \
        curl \
        dbus-x11 \
        fonts-liberation \
        novnc \
        openbox \
        websockify \
        x11vnc \
        xvfb \
    && rm -rf /var/lib/apt/lists/*

COPY --chown=vscode:vscode .devcontainer/scripts /usr/local/bin
RUN chmod 0755 /usr/local/bin/start-chromium.sh \
    /usr/local/bin/stop-chromium.sh \
    /usr/local/bin/status-chromium.sh

USER vscode
WORKDIR /workspaces/chromium-codespace
