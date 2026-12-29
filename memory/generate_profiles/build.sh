#!/bin/bash

cd /build || exit

if [[ ! -w . ]]; then
    echo "Error: /build is not writable. Run the container with --user \"\$(id -u):\$(id -g)\"."
    exit 1
fi

shopt -s nullglob
kernels=(*.rpm)
if [[ ${#kernels[@]} -eq 0 ]]; then
    echo "Error: no .rpm files in /build."
    exit 1
fi

for kernel in "${kernels[@]}" ; do
    rpm2cpio "${kernel}" | cpio -idmv
done

versions=$(printf '%s\n' "${kernels[@]}" | sed -E "s/^[-a-z]+//" | sed -E "s/\.rpm//" | sort | uniq )

echo "${versions}"
