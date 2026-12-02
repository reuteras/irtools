#checkov:skip=CKV_DOCKER_3: Loki needs root to read arbitrary files on scanned hosts/volumes
FROM debian:trixie@sha256:3cda3ca472ce45507a5109c6a3907093e24d9ae67d55954c9a07a45665dafba2
WORKDIR /opt

# hadolint ignore=DL3003,DL3005,DL3008,DL3027
RUN apt-get update && \
    apt-get -y dist-upgrade && \
    apt-get -y install --no-install-recommends \
        git \
        python-is-python3 \
        python3-pip \
        libssl-dev && \
    git clone https://github.com/Neo23x0/Loki.git && \
    cd Loki && \
    chmod a+x loki.py && \
    python3 -m pip install --break-system-packages --no-cache-dir -r requirements.txt && \
    git clone https://github.com/Neo23x0/signature-base.git && \
    apt-get auto-remove -qqy git apt-transport-https python3-pip python3-setuptools python3-dev && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /usr/share/doc && \
    rm -rf /usr/local/share/man /var/cache/debconf/*-old && \
    rm -rf /opt/Loki/.git*

HEALTHCHECK CMD ["test", "-f", "/opt/Loki/loki.py"]

#ENTRYPOINT [ "/usr/bin/python3", "/opt/Loki/loki.py" ]
CMD ["--help"]
