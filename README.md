# openssl-ios6

A recipe to build **OpenSSL 3.5 LTS for iOS 6** (armv7 and armv7s, static libraries) from Linux.

iOS 6 cannot talk TLS 1.2 with current ciphers, or TLS 1.3, to many of today's servers. Apps for old devices have to bring
their own library, and the usual choice, OpenSSL 1.1.1, no longer gets public fixes. OpenSSL 3.5 is supported until April 2030.

This repository contains scripts, one small patch and tests. It contains **no OpenSSL source and no prebuilt libraries**:
build your own, and rebuild when OpenSSL publishes a security release.

This is not an official OpenSSL project, and it is not affiliated with OpenSSL or Apple.

## Status

| | |
|---|---|
| OpenSSL | 3.5.10 |
| iPhone 3GS, iOS 6.1.6 (armv7) | `ssltest` passes, profile `tls`: same results as on a computer, TLS 1.3 connections |
| In an app | Used by [PLX6amp](https://github.com/drwerke/PLX6amp) 0.4.0: about 40 minutes of music streaming over TLS on the 3GS, no errors |
| | [Legacygram](https://github.com/drwerke/legacygram) (from 0.4.0, not released yet), profile `full`: crypto, DTLS and SRTP self-tests pass, one voice call |
| iPad 4, iOS 6.1.3 (armv7s) | Legacygram, profile `full`: the same self-tests pass. `ssltest` never run |

## Build

Linux x86_64 with bash, curl, perl, make, tar and xz.

    ./setup_toolchain.sh           # clang 11 + Apple linker (Theos) and the iPhoneOS 9.3 SDK, into toolchain/
    ./build.sh                     # out/tls/{include,lib/libssl.a,lib/libcrypto.a}
    ./check_symbols.sh             # nothing newer than iOS 6 is needed
    ./build_ssltest.sh             # out/ssltest, to run on the phone

If you already have the toolchain, set `TC=` to the folder that contains `linux/iphone` and `iPhoneOS9.3.sdk`.
The Apple SDK is not part of this repository: check that you are allowed to use it.

`./build.sh full` adds DTLS, SRTP and OCSP to the default profile `tls`. The options are in `common.sh`: TLS 1.2 and 1.3
only, no engines, modules, legacy ciphers, QUIC or post-quantum algorithms. Review them before relying on them.

## Test on a device

The device needs a root shell. `cacert.pem` can be the Mozilla list from https://curl.se/docs/caextract.html.

    scp out/ssltest cacert.pem root@DEVICE:/var/tmp/
    ssh root@DEVICE /var/tmp/ssltest /var/tmp/cacert.pem example.com

It ends with `ALL OK`. The lines that start with `same` depend only on the library: compare them with those printed on a
computer, where `./build_host.sh` builds the same version with the same options:

    ./build_host.sh asan
    gcc -fsanitize=address -Ihost/asan/include -o ssltest_pc tools/ssltest.c host/asan/libssl.a host/asan/libcrypto.a -lpthread -ldl

**Do this before you ship an app.** Our first build passed every test on the computer and crashed on the phone.

## What iOS 6 needs

- **Compiler bug.** The clang 11 used here can swap a store and a load of the same address in its last scheduling pass on
  armv7. In OpenSSL 3.5 at `-O3` it broke `ossl_sa_doall_arg`, and the program crashed while parsing the first certificate key.
  The build turns off the pass and the analysis it relies on:

      -mllvm -enable-aa-sched-mi=false -mllvm -post-RA-scheduler=false

  Consider the same options for **your own code** if you use this compiler for armv7. It looks like the bug that LLVM fixed
  in November 2026 ([llvm-project#226768](https://github.com/llvm/llvm-project/pull/226768)); we have not tested that fix.
- **Assembly.** `patches/0001` reaches `OPENSSL_armcap_P` through a non-lazy pointer; without it the ARMv4 files do not
  assemble as Mach-O. The same problem is discussed in [openssl#32856](https://github.com/openssl/openssl/pull/32856).
- **Atomics.** `-DBROKEN_CLANG_ATOMICS`, a definition that OpenSSL already provides for: 64-bit atomics use locks, because iOS
  has no libatomic.
- **Randomness.** `--with-rand-seed=devrandom` reads `/dev/urandom`; iOS 6 has no `getentropy`.
- **Security level.** OpenSSL 3.5 uses level 2 by default: it refuses RSA and DH keys under 2048 bits and SHA-1 signatures.

## Security

Report problems of these scripts in the issues, and problems of OpenSSL
[to OpenSSL](https://openssl-library.org/policies/general/security-policy/).
To update, change `VER` and `SHA` in `common.sh`, then repeat every check, on the device too.

## License

Apache License 2.0, the same as OpenSSL. See `LICENSE`. The patch modifies a file of OpenSSL, copyright The OpenSSL Project
Authors.
