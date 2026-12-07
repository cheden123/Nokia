#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export DDV_SOURCE_ROOT=/tmp/evo-ddv OUT_DIR=/work/out-native GOMAXPROCS=4 GOMEMLIMIT=12GiB GOGC=50 NINJA_HIGHMEM_NUM_JOBS=1 USE_CCACHE=false CCACHE_DISABLE=1 CCACHE_EXEC=/usr/bin/ccache
cd /tmp/evo-ddv || exit 1
export BUILD_HOSTNAME="$(cat /work/logs/build-hostname.txt)"
source build/envsetup.sh || exit 1
lunch lineage_DDV-bp1a-userdebug || exit 1
m audio.primary.sdm660 -j3
