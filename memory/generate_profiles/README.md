# generate_profiles

Docker environment for generating Volatility/dwarf2json memory-forensics profiles from Linux kernel packages.

## Build

`dwarf2json` and `volatility` are Git submodules, so fetch them first:

```bash
git submodule update --init dwarf2json volatility
docker build -t generate_profiles .
```

## Usage

Run the container as your own user. The packages are extracted into the mounted directory, and the image's default user normally can't write there.

```bash
docker run --rm -it --user "$(id -u):$(id -g)" -v /path/to/kernel-rpms:/build generate_profiles
```

Inside the container, with the kernel `.rpm` packages mounted at `/build`:

- `./build.sh` extracts each kernel package with `rpm2cpio`/`cpio` and lists the kernel versions found.
- `./extract-vmlinux.sh <kernel-image> > /build/vmlinux` extracts an uncompressed `vmlinux` from a (possibly compressed) kernel image.
- `dwarf2json linux --elf <vmlinux> > /build/<version>.json` creates an ISF file for Volatility 3. It needs a `vmlinux` with debug symbols, normally from the kernel's debuginfo package.

The Volatility 2 source is in `/volatility`.
