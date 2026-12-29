# Build dwarf2json with a current Go (static binary), so the image does not
# ship the distro's older Go toolchain and its stdlib vulnerabilities.
FROM golang:1.27.5-trixie@sha256:9e90ede802d84ae4c908cea5ebd9751386bd5c925d94e51c45b38844341e4e50 AS dwarf2json
# Git submodule, pinned here and updated by Dependabot
COPY dwarf2json /src/dwarf2json
WORKDIR /src/dwarf2json
RUN CGO_ENABLED=0 go build -o /out/dwarf2json .

FROM debian:13.8-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

WORKDIR /

COPY build.sh .
# Git submodule, pinned here and updated by Dependabot
COPY volatility /volatility

# hadolint ignore=DL3008,DL3027
RUN apt-get update --fix-missing && \
    apt-get upgrade -qqy && \
    apt-get install -qqy --no-install-recommends \
        build-essential \
        ca-certificates \
        cpio \
        dwarfdump \
        libelf-dev \
        rpm2cpio && \
    rm -rf /var/lib/apt/lists

# Same paths as before: /dwarf2json/dwarf2json, and dwarf2json on PATH.
COPY --from=dwarf2json /out/dwarf2json /dwarf2json/dwarf2json
COPY --from=dwarf2json /out/dwarf2json /usr/local/bin/dwarf2json

COPY extract-vmlinux.sh .

RUN useradd --create-home --uid 10001 --shell /bin/bash profiles
USER 10001

HEALTHCHECK CMD ["test", "-x", "/extract-vmlinux.sh"]

CMD [ "/bin/bash" ]
