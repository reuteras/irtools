#!/usr/bin/env bats
# Tests for network/bin. They run on a copy in a temporary directory, with a
# stub for docker that writes the files Zeek and tshark would write.
#
# Bugs that are not fixed yet have a test named "known bug: ...", which checks
# the wrong result. Change it to the right one together with the fix.
# shellcheck disable=SC2016 # code for the stub is in single quotes

setup() {
    export ROOT=$BATS_TEST_TMPDIR/root CALLS=$BATS_TEST_TMPDIR/calls
    mkdir -p "$ROOT/pcap" "$ROOT/output" "$BATS_TEST_TMPDIR/stubs"
    cp -R "$BATS_TEST_DIRNAME"/../network/{bin,config,docker-compose-tools.yml} "$ROOT/"
    : >"$CALLS"
    cat >"$BATS_TEST_TMPDIR/stubs/docker" <<'EOF'
#!/bin/bash
echo "docker $*" >>"$CALLS"
while [[ $# -gt 0 ]]; do
    case "$1" in
    *:/pcap:ro) pcap=${1%:/pcap:ro} ;;
    *:/output) output=${1%:/output} ;;
    zeek | capinfos | mergecap | tshark)
        # "zeek zeek" and "tshark tshark": the service, then the program.
        case "$2" in zeek | capinfos | mergecap | tshark) shift ;; esac
        break
        ;;
    esac
    shift
done
program=$1
[[ "${FAIL:-}" != "$program" ]] || exit 1
# A pcap file here has its start time as content.
last=${*: -1}
case "$program" in
zeek)
    [[ -d "$output" ]] || { echo "docker created $output" >>"$CALLS"; mkdir "$output"; }
    echo "conn $*" >"$output/conn.log"
    echo "dns $*" >"$output/dns.log"
    ;;
capinfos) echo "Earliest packet time:     $(cat "$pcap/${last#/pcap/}")" ;;
mergecap) echo "merged ${*:4}" ;;
tshark) echo "statistics $*" ;;
esac
EOF
    chmod +x "$BATS_TEST_TMPDIR/stubs/docker"
    PATH=$BATS_TEST_TMPDIR/stubs:$PATH
    cd "$ROOT" || exit 1
    echo "2026-01-02 03:04:05,678901" >"pcap/a.pcap"
    echo "2026-01-03 06:07:08.900000" >"pcap/b c.pcap"
}

called() { grep -qF -- "$1" "$CALLS"; }

@test "process-pcaps: each pcap gets its own logs, named after its start" {
    run bin/process-pcaps.sh pcap
    [ "$status" -eq 0 ]
    [ "$(ls output)" = "conn.2026-01-02-03:04:05.log
conn.2026-01-03-06:07:08.log
dns.2026-01-02-03:04:05.log
dns.2026-01-03-06:07:08.log" ]
    [ "$(cat "output/conn.2026-01-03-06:07:08.log")" = "conn zeek -C -r /pcap/b c.pcap" ]
    [ ! -e logs ]
    called "-v $ROOT/pcap:/pcap:ro -v $ROOT/output:/output"
}

@test "process-pcaps: older time format, and output/ is created" {
    rm -r output "pcap/b c.pcap"
    sed -i 's/Earliest/First/' "$BATS_TEST_TMPDIR/stubs/docker"
    run bin/process-pcaps.sh "$ROOT/pcap"
    [ "$status" -eq 0 ]
    [ -f "output/conn.2026-01-02-03:04:05.log" ]
    [ "$(grep -c "docker created" "$CALLS")" -eq 0 ]
}

@test "process-pcaps: logs with the same name are not overwritten" {
    cp pcap/a.pcap "pcap/b c.pcap"
    run bin/process-pcaps.sh pcap
    [ "$status" -eq 1 ]
    [[ "$output" == *"Log exists! logs/conn.2026-01-02-03:04:05.log"* ]]
    [ "$(cat "logs/conn.2026-01-02-03:04:05.log")" = "conn zeek -C -r /pcap/a.pcap" ]
}

@test "process-pcaps: wrong arguments and earlier results stop it" {
    run bin/process-pcaps.sh
    [ "$status" -eq 1 ]
    [[ "$output" == Usage:* ]]
    run bin/process-pcaps.sh missing
    [ "$status" -eq 1 ]
    [[ "$output" == *"Not a directory: missing"* ]]
    mkdir logs
    run bin/process-pcaps.sh pcap
    [ "$status" -eq 1 ]
    [[ "$output" == *"Log dir exists"* ]]
    rmdir logs
    touch output/old.log
    run bin/process-pcaps.sh pcap
    [ "$status" -eq 1 ]
    [[ "$output" == *"output not empty"* ]]
    [ ! -s "$CALLS" ]
}

@test "known bug: process-pcaps: a failed run stops the next one" {
    FAIL=zeek run bin/process-pcaps.sh pcap
    [ "$status" -eq 1 ]
    [ "$(wc -l <"$CALLS")" -eq 1 ]
    run bin/process-pcaps.sh pcap
    [ "$status" -eq 1 ] # should be 0
    [[ "$output" == *"Log dir exists"* ]]
}

@test "run-zeek-pcap-dir: all files are merged first" {
    mkdir pcap/directory input
    touch input/old
    # Look at the input while Zeek runs, since it is removed afterwards.
    sed -i 's#^zeek)#zeek) ls "$pcap" >"$ROOT/seen"; cat "$pcap/input.pcap" >>"$ROOT/seen"#' \
        "$BATS_TEST_TMPDIR/stubs/docker"
    run bin/run-zeek-pcap-dir.sh
    [ "$status" -eq 0 ]
    [ "$(cat seen)" = "input.pcap
merged /pcap/a.pcap /pcap/b c.pcap" ]
    [ "$(cat output/conn.log)" = "conn zeek -C -r /pcap/input.pcap" ]
    [ ! -e input ]
}

@test "run-zeek-pcap-dir: JSON logs" {
    run bin/run-zeek-pcap-dir.sh json
    [ "$status" -eq 0 ]
    [ "$(cat output-json/conn.log)" = "conn zeek -C -r /pcap/input.pcap local" ]
    called "$ROOT/bin/../config/local.zeek:" || called "$ROOT/config/local.zeek:"
    [ -z "$(ls output)" ]
}

@test "run-zeek-pcap-dir: no files, or a failed merge" {
    FAIL=mergecap run bin/run-zeek-pcap-dir.sh
    [ "$status" -eq 1 ]
    [ ! -e input ]
    [ -z "$(ls output)" ]
    rm pcap/*
    run bin/run-zeek-pcap-dir.sh
    [ "$status" -eq 1 ]
    [[ "$output" == *"no files in pcap/"* ]]
}

@test "tshark: information about each pcap" {
    mkdir pcap/directory
    run bin/tshark.sh
    [ "$status" -eq 0 ]
    [ "$(ls output)" = "a.pcap.capinfo
a.pcap.tshark-phs
b c.pcap.capinfo
b c.pcap.tshark-phs" ]
    [[ "$(cat "output/b c.pcap.capinfo")" == *"2026-01-03 06:07:08"* ]]
    [ "$(cat output/a.pcap.tshark-phs)" = "statistics tshark -r /pcap/a.pcap -q -z io,phs" ]
    called "--user $(id -u):$(id -g)"
    FAIL=tshark run bin/tshark.sh
    [ "$status" -eq 1 ]
}

@test "c2: the address is added to the RITA configuration" {
    run bin/c2.sh <<<192.0.2.1
    [ "$status" -eq 0 ]
    [ "$(diff config/rita-default.yaml rita.yaml | grep '^[<>]')" = "<     - CHANGEME
>     - 192.0.2.1" ]
    run bin/c2.sh <<<192.0.2.2
    grep -q 192.0.2.1 rita.yaml
}

@test "known bug: c2: a range leaves a broken configuration" {
    run bin/c2.sh <<<10.0.0.0/8
    [ "$status" -ne 0 ] # should be 0
    grep -q CHANGEME rita.yaml
    # The next run takes the file for a finished one.
    run bin/c2.sh <<<192.0.2.1
    [ "$status" -eq 0 ]
    grep -q CHANGEME rita.yaml
}
