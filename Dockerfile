FROM cm2network/steamcmd

USER root

RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends wget unzip ca-certificates wine wine64 wine32 net-tools openssl bash xvfb xauth

# steamcmd's own data dir must be writable at runtime (it runs as steam)
RUN mkdir -p /home/steam/.local/share/Steam && chown -R steam:steam /home/steam

# Game install location.
# Populated at first container start by entrypoint.sh via steamcmd,
# so the image itself stays small.
RUN mkdir -p /opt/bellwright && chown -R steam:steam /opt/bellwright

# Pre-initialized Wine prefix (kept in the image; small compared to the game)
RUN mkdir -p /opt/wineprefix && chown -R steam:steam /opt/wineprefix

USER steam
ENV HOME=/home/steam

RUN WINEPREFIX=/opt/wineprefix WINEDEBUG=-all xvfb-run -a sh -c "wine wineboot -u"

WORKDIR /opt/bellwright
EXPOSE 7850/udp 27165/udp 27265/udp
VOLUME /data
# Game files persist in a named volume so a re-download only happens once,
# even if the image/container is recreated. Override with a bind mount
# (e.g. ./game:/opt/bellwright) if you want them on the host.
VOLUME /opt/bellwright

COPY --chown=steam:steam --chmod=755 entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
