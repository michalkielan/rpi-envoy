# Raspberry Pi Envoy builder

This repository contains a minimal custom Envoy extension configuration and a container image for cross-compiling Envoy's stripped ARM64 binary on an x86-64 host.

Build the image and compile Envoy with Docker:

```sh
$ docker build -t envoy-arm64-builder .
$ mkdir -p out
$ docker run --rm \
  -v "$PWD/out:/out" \
  -v envoy-bazel-cache:/root/.cache/bazel \
  envoy-arm64-builder <profile> <jobs>
```

Available profiles: 
* `pi3` (Cortex-A53)
* `pi4` (Cortex-A72)
* `pi5` (Cortex-A76).

`<jobs>` is the Bazel job count. The binary is written to `out/envoy-static.stripped`.

Replace `docker` with `podman` in the commands above to use podman. On SELinux systems, add `:Z` to the output mount (`-v "$PWD/out:/out:Z"`).

The image clones Envoy's `main` branch by default. To build another branch or tag, pass `--build-arg ENVOY_REF=<ref>` to the image build command.
