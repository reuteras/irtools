#!/bin/bash

[[ -e rita.yaml ]] && exit

read -r -p "Enter C2 IP: " c2

if [[ ! "${c2}" =~ ^[0-9a-fA-F.:]+(/[0-9]+)?$ ]]; then
    echo "Error: not an IP address or range: ${c2}" >&2
    exit 1
fi

sed -e "s|CHANGEME|${c2}|" config/rita-default.yaml > rita.yaml
