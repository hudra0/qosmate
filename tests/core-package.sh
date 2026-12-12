#!/bin/sh
# Exercise the SDK install recipe and the service gates without touching host networking.
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/qosmate-core.XXXXXX")
trap 'rm -rf "$work"' EXIT
touch "$work/rules.mk" "$work/package.mk"
make --no-print-directory -sf - TOPDIR="$work" INCLUDE_DIR="$work" dest="$work/root" <<'MAKE'
include Makefile
INSTALL_DIR = install -d -m0755
INSTALL_BIN = install -m0755
INSTALL_DATA = install -m0644
INSTALL_CONF = install -m0600
define StagePackage
stage:
	$(call Package/qosmate/install,$(dest))
endef
$(eval $(StagePackage))
MAKE

root=$work/root
for file in etc/init.d/qosmate etc/init.d/qosmate-autorate etc/qosmate.sh etc/qosmate-autorate.sh; do
    test -x "$root/$file"
done
for file in etc/qosmate-autorate-tc.sh etc/hotplug.d/iface/13-qosmateHotplug etc/uci-defaults/90-qosmate-package usr/lib/tc/*.dist; do
    test -s "$root/$file"
done
test ! -e "$root/usr/lib/tc/m_xt.so"
cmp "$root/etc/config/qosmate" "$root/etc/qosmate.d/qosmate-defaults"
sed -n '/^config global /,/^$/p' "$root/etc/config/qosmate" | grep -q "option enabled '0'"

busybox ash -e -s "$root" <<'ASH'
root=$1
set --
. "$root/etc/init.d/qosmate"
test "$UPD_CHANNEL" = package
test "$VERSION" != dev
QOSMATE_WAN_FILE=$root/wan

logger() { :; }
apk() {
    case "$*" in
        '--no-network list --installed qosmate luci-app-qosmate') echo "qosmate-$VERSION noarch" ;;
        '--no-network info --installed qosmate') return 0 ;;
        *) exit 44 ;;
    esac
}
global_enabled=0
uci() {
    case "$*" in
        '-q get qosmate.global.enabled') echo "$global_enabled" ;;
        'set qosmate.global.enabled=1') global_enabled=1 ;;
        'set qosmate.global.enabled=0') global_enabled=0 ;;
        'commit qosmate') return 0 ;;
        *) exit 45 ;;
    esac
}
# Any attempt to access GitHub, legacy file registries or shaping must fail this test.
prepare_legacy_installation() { exit 46; }
load_and_fix_config() { test "$1" = -nofix || exit 47; }
start_service
stop_service
health_check | grep -q 'service:disabled;config:ok;packages:ok;.*errors=0'
check_version | grep -q '^qosmate-'
if update -f -v snapshot; then exit 48; fi
# An enabled but idle installation must stay idle while apk runs post-install.
global_enabled=1
pkgname=qosmate start_service
pkgname=qosmate stop_service
test "$global_enabled" = 1
# rc.common hides this failure from start callers. Activation must report it and roll back.
start() { return 0; }
start_service() {
    test "$global_enabled" = 1 || exit 49
    return "$start_result"
}
global_enabled=0
start_result=7
if activate; then exit 50; else test "$?" = 7; fi
test "$global_enabled" = 0
start_result=0
activate
test "$global_enabled" = 1
ASH

echo "Core package checks passed"
