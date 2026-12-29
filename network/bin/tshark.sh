#!/bin/bash
# Run capinfos and tshark protocol statistics on all files in pcap/.

# shellcheck source=network/bin/tools.sh
source "$(dirname "${0}")/tools.sh"

for file in pcap/* ; do
    [[ -f "${file}" ]] || continue
    name=$(basename "${file}")
    run_tshark "${PWD}/pcap" capinfos "/pcap/${name}" > output/"${name}".capinfo || exit 1
    run_tshark "${PWD}/pcap" tshark -r "/pcap/${name}" -q -z io,phs > output/"${name}".tshark-phs || exit 1
done
