# The SolidPing binary comes from the released image, unchanged. Renovate bumps
# this tag; scripts/bump.sh then bumps the package version and CHANGELOG.
FROM ghcr.io/fclairamb/solidping:0.71.0 AS solidping

FROM cloudron/base:6.0.3@sha256:ea744c8ea9444a4a04a5e73de8e9dff6e40c69f6c7d1992147e7674710d00979

RUN mkdir -p /app/code
WORKDIR /app/code

COPY --from=solidping /app/solidping /app/code/solidping

# ICMP checks need a raw socket. The manifest's "ping" capability gives the
# container NET_RAW; this file capability lets the binary keep it after
# start.sh drops to the cloudron user. COPY does not keep it from the image.
RUN setcap cap_net_raw+p /app/code/solidping && getcap /app/code/solidping

COPY start.sh /app/code/start.sh

CMD [ "/app/code/start.sh" ]
