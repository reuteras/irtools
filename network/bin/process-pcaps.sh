#!/bin/bash
# Generate zeek logs for more then one pcap files in specified directory.

# shellcheck source=network/bin/tools.sh
source "$(dirname "${0}")/tools.sh"

if [[ "${#}" != "1" ]]; then
    echo "Usage: $0 <directory with pcaps>"
    exit 1
fi

PCAP_DIR="${1}"
LOG_DIR=logs

if [[ ! -d "${PCAP_DIR}" ]]; then
    echo "Error: Not a directory: ${1}"
    exit 1
fi

# Docker needs an absolute path
PCAP_DIR=$(cd "${PCAP_DIR}" && pwd) || exit 1

[[ -d output ]] || mkdir output

# Only run if output directory is empty
if ! find output -type f | wc -l | grep -E "^0" > /dev/null ; then
    echo "Directory output not empty"
    exit 1
fi

# Temporary dir for logs
if [[ -d "$LOG_DIR" ]] ; then
    echo "Error: Log dir exists: ${LOG_DIR}"
    exit 1
else
    mkdir "${LOG_DIR}"
fi

# Remove the results of a failed run, so that it can be started again. The
# directory output was empty when this run started.
cleanup() {
    local status=$?
    rm -rf "${LOG_DIR}"
    [[ "${status}" -eq 0 ]] || rm -f output/*
}
trap cleanup EXIT

# Process pcaps in directory.
for pcap in "${PCAP_DIR}"/* ; do
    pcap_basename=$(basename "$pcap")
    run_zeek "${PCAP_DIR}" "${PWD}/output" -r "/pcap/${pcap_basename}" || exit 1
    time=$(run_tshark "${PCAP_DIR}" capinfos "/pcap/${pcap_basename}" | grep -E "(First|Earliest) packet time" | awk '{print $4"-"$5}' | cut -f1 -d, | cut -f1 -d.)
    for log in output/*; do
        logname=$(basename "${log}" | cut -f1 -d.)
        if [[ -e "${LOG_DIR}"/"${logname}.${time}.log" ]]; then
            echo "Log exists! ${LOG_DIR}/${logname}.${time}.log"
            exit 1
        fi
        mv "${log}" "${LOG_DIR}"/"${logname}.${time}.log"
    done
done

# Move files to output directory for use in other scripts
cp "${LOG_DIR}"/* output || exit 1
