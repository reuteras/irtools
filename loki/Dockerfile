#checkov:skip=CKV_DOCKER_3: Loki needs root to read arbitrary files on scanned hosts/volumes
FROM debian:13.8-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
WORKDIR /opt

# Git submodules, pinned here and updated by Dependabot
COPY Loki /opt/Loki
COPY signature-base /opt/Loki/signature-base

# hadolint ignore=DL3003,DL3005,DL3008,DL3027
RUN apt-get update && \
    apt-get -y dist-upgrade && \
    apt-get -y install --no-install-recommends \
        python-is-python3 \
        python3-pip && \
    cd Loki && \
    chmod a+x loki.py && \
    python3 -m pip install --break-system-packages --no-cache-dir -r requirements.txt && \
    apt-get auto-remove -qqy apt-transport-https python3-pip python3-setuptools python3-dev && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /usr/share/doc && \
    rm -rf /usr/local/share/man /var/cache/debconf/*-old

HEALTHCHECK CMD ["test", "-f", "/opt/Loki/loki.py"]

ENTRYPOINT [ "/usr/bin/python3", "/opt/Loki/loki.py" ]
CMD ["--help"]
