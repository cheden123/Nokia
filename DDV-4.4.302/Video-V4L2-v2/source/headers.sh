#!/bin/bash
set -eu
cd /work/ddv-video2
k=/work/ddv-cvp4/src
mkdir -p scripts include/{linux,media}
cc -O2 "$k/scripts/unifdef.c" -o scripts/unifdef
sh "$k/scripts/headers_install.sh" include/linux "$k/include/uapi/linux" v4l2-common.h v4l2-controls.h videodev2.h msm_vidc_enc.h msm_vidc_dec.h ion.h msm_ion.h
sh "$k/scripts/headers_install.sh" include/media "$k/include/uapi/media" msm_vidc.h msm_media_info.h
