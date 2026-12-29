# Loki in a container

This container is based on an [entry][ent] on the Internet Storm Center blog.

## Build

Loki and its signatures are Git submodules, so fetch them before building the image:

```bash
git submodule update --init Loki signature-base
docker build --tag loki .
```

## Usage

```bash
docker run --rm -it -v "$(pwd)":/evidences loki -p /evidences --noprocscan
```

## Updates

Dependabot opens a pull request when Loki or signature-base has new commits. To get the latest signatures right away, run this before building:

```bash
git submodule update --remote signature-base
```

`git submodule status` shows the exact versions an image is built from.

  [ent]: https://isc.sans.edu/diary/29788
