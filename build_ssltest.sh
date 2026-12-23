#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Copyright (C) 2026 openssl-ios6 contributors
# Builds tools/ssltest.c for the phone:  ./build_ssltest.sh [tls|full]     result: out/ssltest (armv7)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"; O="${OUT_ROOT:-$ROOT}/out"; D="$O/${1:-tls}"
TC="$(cd "${TC:-$ROOT/toolchain}" && pwd)"; B="$TC/linux/iphone/bin"
"$B/clang" -target armv7-apple-ios6.0 -isysroot "${SDK:-$TC/iPhoneOS9.3.sdk}" -miphoneos-version-min=6.0 -std=gnu99 -O2 \
    -mllvm -enable-aa-sched-mi=false -mllvm -post-RA-scheduler=false -Wall -isystem "$D/include" -fuse-ld="$B/ld" -Wl,-dead_strip \
    -o "$O/ssltest" "$ROOT/tools/ssltest.c" "$D/lib/libssl.a" "$D/lib/libcrypto.a" -framework CoreFoundation 2>&1 | { grep -v 'iOS Simulator\|deprecated' || true; }
"$B/strip" -S -x "$O/ssltest"
echo "Ready: $O/ssltest"
