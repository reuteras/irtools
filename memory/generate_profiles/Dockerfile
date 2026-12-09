# Build dwarf2json with a current Go (static binary), so the image does not
# ship the distro's older Go toolchain and its stdlib vulnerabilities.
FROM golang:1.27.4-trixie@sha256:0265811751813d84b20ece57dc7af6c2f9832595c5e8dc3d138f05aca9f9bf28 AS dwarf2json
# hadolint ignore=DL3003
RUN git clone https://github.com/volatilityfoundation/dwarf2json /src/dwarf2json && \
    cd /src/dwarf2json && \
    CGO_ENABLED=0 go build -o /out/dwarf2json .

FROM debian:13.8-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

WORKDIR /

COPY build.sh .

# hadolint ignore=DL3008,DL3027
RUN apt-get update --fix-missing && \
    apt-get upgrade -qqy && \
    apt-get install -qqy --no-install-recommends \
        build-essential \
        ca-certificates \
        cpio \
        dwarfdump \
        git \
        libelf-dev \
        rpm2cpio && \
    git clone https://github.com/volatilityfoundation/volatility.git && \
    rm -rf /var/lib/apt/lists

# Same paths as before: /dwarf2json/dwarf2json, and dwarf2json on PATH.
COPY --from=dwarf2json /out/dwarf2json /dwarf2json/dwarf2json
COPY --from=dwarf2json /out/dwarf2json /usr/local/bin/dwarf2json

COPY extract-vmlinux.sh .

RUN useradd --create-home --uid 10001 --shell /bin/bash profiles
USER 10001

HEALTHCHECK CMD ["test", "-x", "/extract-vmlinux.sh"]

CMD [ "/bin/bash" ]
