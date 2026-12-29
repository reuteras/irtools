#!/bin/bash
# Generate zeek logs for more then one pcap files in specified directory.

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

# Docker treats a relative path as a volume name
PCAP_DIR=$(cd "${PCAP_DIR}" && pwd) || exit 1

# Requires capinfos
if ! which capinfos > /dev/null ; then
    echo "Error: capinfos not installed."
    exit 1
fi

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

# Process pcaps in directory.
for pcap in "${PCAP_DIR}"/* ; do
    pcap_basename=$(basename "$pcap")
    docker run -it --rm -v "${PCAP_DIR}":/pcap:ro -v "${PWD}/output":/output -w /output reuteras/container-zeek zeek -C -r /pcap/"${pcap_basename}"
    time=$(capinfos "${pcap}" | grep -E "(First|Earliest) packet time" | awk '{print $4"-"$5}' | cut -f1 -d,)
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
rm -rf "${LOG_DIR}"
