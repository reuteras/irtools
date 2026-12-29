FROM debian:13.8-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

# hadolint ignore=DL3008
RUN apt-get update && \
    apt-get upgrade -qqy && \
    apt-get install -qqy --no-install-recommends tshark && \
    rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --uid 10001 tshark
USER 10001
ENV HOME=/tmp

HEALTHCHECK CMD ["tshark", "--version"]

CMD ["tshark", "--help"]
