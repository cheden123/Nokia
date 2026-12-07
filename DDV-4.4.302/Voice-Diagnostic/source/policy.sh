#!/bin/bash
set -eu
cd /work/ddv-voice-diag
O=/tmp/evo-out
P=$O/target/product/DDV
s=$P/system/etc/selinux
e=$P/system/system_ext/etc/selinux
p=$P/system/product/etc/selinux
v=$P/vendor/etc/selinux
cat >diagnostic.cil <<'CIL'
(type vendor_ddv_voice_diag)
(roletype object_r vendor_ddv_voice_diag)
(typeattributeset fs_type (vendor_ddv_voice_diag))
(typeattributeset sysfs_type (vendor_ddv_voice_diag))
(genfscon sysfs "/kernel/ddv_voice" (u object_r vendor_ddv_voice_diag ((s0) (s0))))
(allow shell_202404 vendor_ddv_voice_diag (file (getattr open read)))
CIL
cat "$v/vendor_sepolicy.cil" diagnostic.cil >vendor_sepolicy.cil
for mode in original diagnostic; do
 f=$v/vendor_sepolicy.cil
 if [ "$mode" = diagnostic ]; then f=$PWD/vendor_sepolicy.cil; fi
 "$O/host/linux-x86/bin/secilc" -m -M true -G -c 30 "$s/plat_sepolicy.cil" "$v/plat_pub_versioned.cil" "$e/system_ext_sepolicy.cil" "$p/product_sepolicy.cil" "$f" "$O/soong/.intermediates/system/sepolicy/odm_sepolicy.cil/android_common/DDV/odm_sepolicy.cil" "$s/mapping/202404.cil" "$e/mapping/202404.cil" "$p/mapping/202404.cil" -o "$mode.policy" -f /dev/null
done
sha256sum *.policy "$v/precompiled_sepolicy"
