FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

COPY tor-version /tmp/tor-version

RUN apk add --no-cache "tor=$(cat /tmp/tor-version)" tini util-linux shadow lyrebird \
 && rm -f /etc/tor/torrc /tmp/tor-version && chown -R tor:tor /etc/tor

COPY --chmod=755 entrypoint.sh /entrypoint.sh

VOLUME [ "/var/lib/tor" ]

RUN groupmod -g 3000 tor && usermod -u 3000 -g tor tor
ENTRYPOINT ["/sbin/tini", "--", "/entrypoint.sh"]
CMD ["tor", "-f", "/etc/tor/torrc"]
