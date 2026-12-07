#!/bin/bash
set -eu
D=/work/ddv-voice-diag
T=/tmp/evo-ddv
cd "$D/src"
export PATH="$T/prebuilts/clang/kernel/linux-x86/clang-r416183b/bin:$T/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin:$T/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin:/usr/local/bin:/usr/bin:/bin"
export KBUILD_BUILD_USER=android KBUILD_BUILD_HOST=local-ddv
args=(O="$D/obj" ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- CLANG_TRIPLE=aarch64-linux-gnu- CC=clang HOSTCC=gcc HOSTCXX=g++ DTC_EXT=/tmp/evo-out/host/linux-x86/bin/dtc)
make "${args[@]}" olddefconfig
make "${args[@]}" -j8 Image.gz-dtb
