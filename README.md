# irtools

<img src="assets/logo.png" alt="irtools icon" width="96">

Tools for incident response investigations. Below are tools for different usecases.

| Directory | Use |
| --------- | --- |
| [bin](bin) | Parse [Cobalt Strike](#cobalt-strike) logs |
| [loki](loki/README.md) | Run the Loki IOC and YARA scanner in a container |
| [memory/generate_profiles](memory/generate_profiles/README.md) | Create Volatility profiles for Linux kernels |
| [network](network/README.md) | Analyze pcaps with Zeek, RITA and Elastic |
| [urlscan](#urlscan) | Submit URLs to urlscan.io and download screenshots |

The container tools use Git submodules. Clone with `git clone --recurse-submodules`, or run `git submodule update --init` in an existing clone.

## Cobalt Strike

- [parse_cs_bin.py][pcb] by ramen0x3f converts Cobalt Strike `.bin` logs to CSV files. Passwords are redacted unless you add `--show-passwords`.

Run it with [uv](https://docs.astral.sh/uv/), which installs the dependency for you:

```bash
uv run --no-project --with javaobj-py3 bin/parse_cs_bin.py <directory with .bin files>
```

  [pcb]: https://github.com/ramen0x3f/AggressorScripts/blob/master/parse_cs_bin.py

## urlscan

Add your [urlscan.io](https://urlscan.io/) API key to the configuration file and run the script from the `urlscan` directory:

```bash
cd urlscan
cp urlscan.conf.default urlscan.conf
uv run urlscan.py <url> [<url> ...]
```

Screenshots are saved in `images`. Scans are `unlisted` by default. Use `--visibility private` for sensitive URLs, or `--visibility public` to share the scan with everyone.

## Tests

```bash
uv run --project urlscan pytest tests
```

The scripts in `network/bin` are tested with [bats](https://github.com/bats-core/bats-core), and a stub instead of Docker. Run them on Linux:

```bash
bats tests/
```

## Roadmap

Planned work and ideas are in [ROADMAP.md](ROADMAP.md).
