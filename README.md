# Envoy Proxy for RHEL 8

Builds Envoy v1.36.4 as a static binary compatible with RHEL 8 (and derivatives like AlmaLinux 8, Rocky Linux 8).

Upstream Envoy releases are built against a newer glibc and won't run on RHEL 8. This container build uses GCC Toolset 13 on AlmaLinux 8 to produce a binary that works on RHEL 8's glibc.

## Prerequisites

- [Podman](https://podman.io/) (or Docker — substitute `docker` for `podman` in the commands below)
- ~16 GB of free disk space for the build
- A multi-core machine is recommended; the build is CPU-intensive

## Build the Container Image

```bash
podman build -t envoy-rhel8:v1.36.4 -f Containerfile .
```

> **Note:** The build compiles Envoy from source with Bazel and can take 30+ minutes depending on hardware. Use `--no-cache` to force a clean rebuild if needed.

## Verify the Build

```bash
podman run --rm envoy-rhel8:v1.36.4 --version
```

## Extract the Binary

To copy the static binary out of the image:

```bash
podman create --name tmp-envoy envoy-rhel8:v1.36.4
podman cp tmp-envoy:/usr/local/bin/envoy ./envoy
podman rm tmp-envoy
```

The extracted `envoy` binary can be placed on any RHEL 8 compatible host.

## Run with the Container Image

```bash
podman run --rm -v /path/to/envoy.yaml:/etc/envoy/envoy.yaml:ro \
  -p 10000:10000 \
  envoy-rhel8:v1.36.4 -c /etc/envoy/envoy.yaml
```
