#!/bin/bash
# Functions to run the tools in docker-compose-tools.yml. Source this file.

TOOLS_COMPOSE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/docker-compose-tools.yml"

# Usage: run_zeek <pcap directory> <output directory> <zeek arguments>
function run_zeek() {
    local pcap_dir="${1}" output_dir="${2}"
    shift 2
    docker compose -f "${TOOLS_COMPOSE}" run --rm -T \
        -v "${pcap_dir}":/pcap:ro -v "${output_dir}":/output \
        -v "$(dirname "${TOOLS_COMPOSE}")/config/local.zeek":/usr/local/zeek/share/zeek/site/local.zeek:ro \
        zeek zeek -C "${@}"
}

# Usage: run_tshark <pcap directory> <capinfos|mergecap|tshark> <arguments>
# Runs as the current user to be able to read the pcaps. Write to stdout.
function run_tshark() {
    local pcap_dir="${1}"
    shift
    docker compose -f "${TOOLS_COMPOSE}" run --rm -T --user "$(id -u):$(id -g)" \
        -v "${pcap_dir}":/pcap:ro -w /pcap tshark "${@}"
}
