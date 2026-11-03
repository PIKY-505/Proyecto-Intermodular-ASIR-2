FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       bind9 \
       bind9-utils \
       dnsutils \
       ca-certificates \
    && mkdir -p /var/cache/bind /etc/bind/zones \
    && chown -R bind:bind /var/cache/bind \
    && rm -rf /var/lib/apt/lists/*

EXPOSE 53/udp
EXPOSE 53/tcp

ENTRYPOINT ["/usr/sbin/named"]
CMD ["-g", "-u", "bind", "-c", "/etc/bind/named.conf"]

