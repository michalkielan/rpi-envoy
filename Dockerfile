FROM --platform=linux/amd64 ubuntu:22.04

ARG BAZELISK_VERSION=1.25.0
ARG ENVOY_REF=main

ENV DEBIAN_FRONTEND=noninteractive \
    BAZELISK_HOME=/root/.cache/bazelisk

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      clang \
      cmake \
      curl \
      git \
      libssl-dev \
      lld \
      ninja-build \
      pkg-config \
      python3 \
      unzip \
      zip \
      zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL \
      "https://github.com/bazelbuild/bazelisk/releases/download/v${BAZELISK_VERSION}/bazelisk-linux-amd64" \
      -o /usr/local/bin/bazelisk \
    && chmod 0755 /usr/local/bin/bazelisk

RUN git clone --depth 1 --branch "${ENVOY_REF}" \
      https://github.com/envoyproxy/envoy.git /workspace/envoy

COPY envoy_build_config /opt/envoy_build_config

RUN cat > /usr/local/bin/build-envoy <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

profile="${1:-pi3}"
jobs="${2:-32}"

if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then
  echo "jobs must be a positive integer" >&2
  exit 2
fi

case "$profile" in
  pi3)
    cpu=cortex-a53
    arch=armv8-a
    ;;
  pi4)
    cpu=cortex-a72
    arch=armv8-a
    ;;
  pi5)
    cpu=cortex-a76
    arch=armv8.2-a
    ;;
  custom)
    cpu="${TARGET_CPU:?Set TARGET_CPU for the custom profile}"
    arch="${TARGET_ARCH:?Set TARGET_ARCH for the custom profile}"
    ;;
  *)
    echo "Usage: build-envoy [pi3|pi4|pi5|custom] [jobs]" >&2
    exit 2
    ;;
esac

cd /workspace/envoy
bazelisk build \
  --override_repository=+envoy_build_config_ext+envoy_build_config=/opt/envoy_build_config \
  --platforms=@envoy//bazel/platforms/rbe:linux_arm64 \
  --jobs="$jobs" \
  -c opt \
  --define=no_debug_info=1 \
  --define=tcmalloc=disabled \
  --features=-per_object_debug_info \
  --copt="-mcpu=$cpu" \
  --copt="-march=$arch" \
  //source/exe:envoy-static.stripped

install -D -m 0755 bazel-bin/source/exe/envoy-static.stripped /out/envoy-static.stripped
echo "Built /out/envoy-static.stripped for $profile ($cpu, $arch)"
EOF

RUN chmod 0755 /usr/local/bin/build-envoy \
    && mkdir -p /out

VOLUME ["/root/.cache/bazel", "/out"]
WORKDIR /workspace/envoy
ENTRYPOINT ["/usr/local/bin/build-envoy"]
CMD ["pi3", "32"]
