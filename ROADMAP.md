# Roadmap and ideas

Remaining work, most important first in each section. Remove items when they are done.

## Next

- **RITA prompt asks for the wrong address.** `network/bin/c2.sh` asks for "C2 IP", but the answer is used as RITA's `InternalSubnets`. If no traffic involves that address, the report is empty. Ask for the internal network instead, accept ranges such as `10.0.0.0/8` (the `/` breaks the `sed` command today) and default to the private networks.
- **Turn off online hash lookups in Zeek by default.** `network/config/local.zeek` loads `frameworks/files/detect-MHR`, which sends hashes of files seen in the traffic to Team Cymru over DNS. That can reveal an investigation. Make it an explicit choice.
- **Test the network scripts in CI.** Run `run-zeek-pcap-dir.sh` (normal and JSON mode), `tshark.sh` and `process-pcaps.sh` on a small generated pcap, as part of `Checks passed`. Zeek 9 broke `local.zeek`, and nothing in CI would catch the next such update from Dependabot.
- **Remove the outdated exception in `.osv-scanner.toml`.** `GHSA-5239-wwwm-4pmq` (Pygments) is fixed in 2.20.0, and `urlscan/uv.lock` has a newer version.

## Elastic upgrade

Elastic 7.17 is end-of-life. Dependabot skips major versions in `network/`, so this has to be done by hand.

- First check that logs from Zeek 9 import into the current version, with both zeek2es and Filebeat.
- Newer versions turn on authentication and TLS by default. Decide whether to configure them or turn them off for a local-only setup.
- `network/bin/create_index.sh` writes directly to the `.kibana` index. Use the Kibana API instead, and stop waiting after a while if Elastic doesn't start.
- Decide what to do with zeek2es. The copy in `network/zeek2es.py` is older than upstream, and upstream has had no commits since August 2022. Using only Filebeat would be simpler.

## Smaller improvements

- Test parsing of Cobalt Strike `archives.bin` files in `bin/parse_cs_bin.py`.
- Test `memory/generate_profiles` with a real kernel package, from RPM to finished ISF file.
- Consider dropping Volatility 2 from `memory/generate_profiles` if only Volatility 3 is used.
- Run bandit from the uv dev group in `urlscan/Justfile`, so that Dependabot tracks its version, or remove the target.
- Test the `network` tools on macOS and arm64.

## Ideas

- Include [Sigma](https://github.com/SigmaHQ/sigma) rules, for example with the [Sigma CLI](https://github.com/SigmaHQ/sigma-cli).
  - [How to hunt with Zeek using Sigma rules for your SIEM](https://www.youtube.com/watch?v=B20u53S72zA)
  - Sigma rules for Cobalt Strike (but no pcap) are in [Cobalt Strike, a Defender's Guide](https://thedfirreport.com/2021/08/29/cobalt-strike-a-defenders-guide/) and [Part 2](https://thedfirreport.com/2022/01/24/cobalt-strike-a-defenders-guide-part-2/) by The DFIR Report.
- Configure local networks for Zeek, preferably from the same setting as RITA's internal networks.
- Look at RITA 5, which is a rewrite with a different database and interface.
