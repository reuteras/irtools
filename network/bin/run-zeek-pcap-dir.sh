#!/bin/bash
# Merge all files in pcap/ and create Zeek logs in output/, or as JSON in
# output-json/ if the first argument is json.

# shellcheck source=network/bin/tools.sh
source "$(dirname "${0}")/tools.sh"

files=()
for file in pcap/* ; do
    [[ -f "${file}" ]] && files+=("/pcap/$(basename "${file}")")
done

if [[ ${#files[@]} -eq 0 ]]; then
    echo "Error: no files in pcap/"
    exit 1
fi

rm -rf input
mkdir input
trap 'rm -rf input' EXIT

run_tshark "${PWD}/pcap" mergecap -w - "${files[@]}" > input/input.pcap || exit 1

if [[ "${1}" == "json" ]]; then
    run_zeek "${PWD}/input" "${PWD}/output-json" -r /pcap/input.pcap local
else
    run_zeek "${PWD}/input" "${PWD}/output" -r /pcap/input.pcap
fi
