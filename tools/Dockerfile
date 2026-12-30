# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 yzddMr6
# What tools/build compiles with: Ubuntu 26.04 from a fixed archive snapshot with LLVM 21 and Mesa's build tools, Apple's linker for arm64e
# (apple-libtapi, apple-libdispatch, cctools-port ld64-957.1) and rcodesign.

FROM ubuntu@sha256:c098726dd9b9733f3e885f8de0ef375206a311b0a317eadc40d347b1115fb944 AS base
ARG SNAPSHOT=20261119T000000Z
RUN sed -i "s#http://archive.ubuntu.com/ubuntu/#https://snapshot.ubuntu.com/ubuntu/${SNAPSHOT}/#; s#http://security.ubuntu.com/ubuntu/#https://snapshot.ubuntu.com/ubuntu/${SNAPSHOT}/#" /etc/apt/sources.list.d/ubuntu.sources \
 && printf 'Package: *\nPin: origin snapshot.ubuntu.com\nPin-Priority: 1001\n' >/etc/apt/preferences.d/snapshot \
 && apt-get -o Acquire::https::Verify-Peer=false update -qq \
 && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::https::Verify-Peer=false install -y -qq --no-install-recommends ca-certificates >/dev/null \
 && DEBIAN_FRONTEND=noninteractive apt-get dist-upgrade -y -qq --allow-downgrades >/dev/null \
 && rm -f /etc/apt/preferences.d/snapshot \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    bison build-essential ccache clang-21 cmake curl flex git glslang-tools libssl-dev llvm-21 llvm-21-dev \
    meson ninja-build pkg-config python3 python3-mako python3-packaging python3-yaml uuid-dev zlib1g-dev >/dev/null \
 && rm -rf /var/lib/apt/lists/*

FROM base AS toolchain-builder
ARG JOBS=8
ARG LIBTAPI_COMMIT=2a5705470a92691520fa2ff589482ea6c4039740
ARG LIBDISPATCH_COMMIT=75d416fbffb9ef05e94559d193917ffb007c6f0d
ARG CCTOOLS_COMMIT=7c795a0577400813459beed403ac1399197cd9a5
ARG RCODESIGN_URL=https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign%2F0.29.0/apple-codesign-0.29.0-x86_64-unknown-linux-musl.tar.gz
ARG RCODESIGN_SHA256=dbe85cedd8ee4217b64e9a0e4c2aef92ab8bcaaa41f20bde99781ff02e600002

RUN set -eu; \
    mkdir -p /tmp/src /opt/apple-toolchain/bin; \
    fetch() { git init -q "$1" && git -C "$1" remote add origin "$2" && git -C "$1" fetch -q --depth 1 origin "$3" && git -C "$1" checkout -q FETCH_HEAD; }; \
    fetch /tmp/src/apple-libtapi https://github.com/tpoechtrager/apple-libtapi.git "${LIBTAPI_COMMIT}"; \
    cmake -G Ninja -S /tmp/src/apple-libtapi/src/llvm -B /tmp/build-tapi \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_COMPILER=/usr/lib/llvm-21/bin/clang \
      -DCMAKE_CXX_COMPILER=/usr/lib/llvm-21/bin/clang++ \
      -DLLVM_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF \
      -DLLVM_TARGETS_TO_BUILD=AArch64 -DLLVM_ENABLE_PROJECTS="tapi;clang" \
      -DCMAKE_INSTALL_PREFIX=/opt/apple-toolchain \
      -DTAPI_REPOSITORY_STRING=1600.0.11.8 -DTAPI_FULL_VERSION=1600.0.11.8; \
    ninja -C /tmp/build-tapi -j"${JOBS}" clangBasic vt_gen; \
    ninja -C /tmp/build-tapi -j"${JOBS}" libtapi; \
    ninja -C /tmp/build-tapi -j"${JOBS}" install-libtapi install-tapi-headers; \
    install -Dm644 /tmp/src/apple-libtapi/src/llvm/LICENSE.TXT /opt/apple-toolchain/share/doc/apple-libtapi/LICENSE.TXT; \
    rm -rf /tmp/src/apple-libtapi /tmp/build-tapi

RUN set -eu; \
    fetch() { git init -q "$1" && git -C "$1" remote add origin "$2" && git -C "$1" fetch -q --depth 1 origin "$3" && git -C "$1" checkout -q FETCH_HEAD; }; \
    fetch /tmp/src/apple-libdispatch https://github.com/tpoechtrager/apple-libdispatch.git "${LIBDISPATCH_COMMIT}"; \
    cmake -G Ninja -S /tmp/src/apple-libdispatch -B /tmp/build-dispatch \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_COMPILER=/usr/lib/llvm-21/bin/clang \
      -DCMAKE_CXX_COMPILER=/usr/lib/llvm-21/bin/clang++ \
      -DCMAKE_INSTALL_PREFIX=/opt/apple-toolchain -DENABLE_TESTING=OFF; \
    ninja -C /tmp/build-dispatch -j"${JOBS}" install; \
    install -Dm644 /tmp/src/apple-libdispatch/LICENSE /opt/apple-toolchain/share/doc/apple-libdispatch/LICENSE; \
    fetch /tmp/src/cctools-port https://github.com/tpoechtrager/cctools-port.git "${CCTOOLS_COMMIT}"; \
    mkdir -p /tmp/build-cctools && cd /tmp/build-cctools; \
    /tmp/src/cctools-port/cctools/configure \
      --prefix=/opt/apple-toolchain --target=aarch64-apple-darwin \
      --with-libtapi=/opt/apple-toolchain --with-libdispatch=/opt/apple-toolchain \
      --with-libblocksruntime=/opt/apple-toolchain \
      --with-llvm-config=/usr/lib/llvm-21/bin/llvm-config \
      CC=/usr/lib/llvm-21/bin/clang CXX=/usr/lib/llvm-21/bin/clang++; \
    make -j"${JOBS}" && make install; \
    install -Dm644 /tmp/src/cctools-port/cctools/APPLE_LICENSE /opt/apple-toolchain/share/doc/cctools-port/APPLE_LICENSE; \
    rm -rf /tmp/src /tmp/build-dispatch /tmp/build-cctools

RUN set -eu; \
    mkdir -p /opt/apple-toolchain/share/doc/apple-codesign; \
    curl -sSfL -o /tmp/rcodesign.tar.gz "${RCODESIGN_URL}"; \
    echo "${RCODESIGN_SHA256}  /tmp/rcodesign.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/rcodesign.tar.gz --wildcards --strip-components=1 -C /opt/apple-toolchain/bin '*/rcodesign'; \
    tar -xzf /tmp/rcodesign.tar.gz --wildcards --strip-components=1 -C /opt/apple-toolchain/share/doc/apple-codesign '*/COPYING'; \
    chmod 755 /opt/apple-toolchain/bin/rcodesign; \
    rm -f /tmp/rcodesign.tar.gz

FROM base
COPY --from=toolchain-builder /opt/apple-toolchain /opt/apple-toolchain
RUN echo /opt/apple-toolchain/lib >/etc/ld.so.conf.d/apple-toolchain.conf && ldconfig
ENV PATH=/opt/apple-toolchain/bin:/usr/lib/llvm-21/bin:$PATH

# What Apple's clang links from its runtime library for `@available`: compiler-rt/lib/builtins/os_version_check.c.
# Ubuntu's LLVM has no such library for macOS, and of its functions the SDK's libSystem exports the arithmetic but
# not this one. clang finds it here by itself; aarch64-apple-macos-ld is ld64 with it, for links without clang.
COPY <<'EOF' /tmp/available.c
#include <stdbool.h>
#include <stdint.h>
struct build_version { uint32_t platform, version; };
extern bool _availability_version_check(uint32_t count, const struct build_version *versions);
int32_t __isPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor, uint32_t patch)
{
    const struct build_version wanted = {platform, major << 16 | minor << 8 | patch};
    return _availability_version_check(1, &wanted);
}
EOF
RUN set -eu; cd /tmp; library=$(clang -print-resource-dir)/lib/darwin/libclang_rt.osx.a; mkdir -p "${library%/*}"; \
    for arch in arm64 arm64e; do \
      clang -target "$arch-apple-macos14.0" -ffreestanding -fvisibility=hidden -Os -Wall -Werror -c available.c -o "$arch.o"; done; \
    llvm-libtool-darwin -static -o "$library" arm64.o arm64e.o; rm available.c arm64.o arm64e.o; \
    linker=/opt/apple-toolchain/bin/aarch64-apple-macos-ld; \
    printf '#!/bin/sh\nexec /opt/apple-toolchain/bin/aarch64-apple-darwin-ld "$@" %s\n' "$library" >"$linker"; chmod 755 "$linker"
