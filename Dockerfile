FROM cm2network/steamcmd

USER root

RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends wget unzip ca-certificates wine wine64 wine32 net-tools openssl bash xvfb xauth

RUN mkdir -p /tmp/bellwright /home/steam/.local/share/Steam \
    && chown -R steam:steam /tmp/bellwright /home/steam

RUN mkdir -p /opt/bellwright \
    && chown -R steam:steam /opt/bellwright

RUN mkdir -p /opt/wineprefix \
    && chown -R steam:steam /opt/wineprefix

USER steam
ENV HOME=/home/steam

RUN /home/steam/steamcmd/steamcmd.sh +@sSteamCmdForcePlatformType windows +force_install_dir /tmp/bellwright +login anonymous +app_info_update 1 +app_info_print 4664430 +app_update 4664430 +quit || true && \
    cp -r /tmp/bellwright/Bellwright /opt/bellwright/ && \
    cp -r /tmp/bellwright/Engine /opt/bellwright/ && \
    rm -rf /tmp/bellwright

RUN WINEPREFIX=/opt/wineprefix WINEDEBUG=-all xvfb-run -a sh -c "wine wineboot -u"

WORKDIR /opt/bellwright
EXPOSE 7850/udp 27165/udp 27265/udp
VOLUME /data

# entrypoint.sh (same as draft in §10.2)
COPY --chown=steam:steam --chmod=755 entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
