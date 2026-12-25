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
# The package ships the files the updater installs, at the same paths and with the same modes.
# It adds the UCI config and the migration script.
busybox ash "$root/etc/init.d/qosmate" print_file_list BACKEND ALL | sort > "$work/updater"
busybox ash "$root/etc/init.d/qosmate" print_file_list BACKEND EXEC > "$work/exec"
(cd "$root" && find . -type f | sed 's|^\.||') | grep -Fxv -e /etc/config/qosmate \
    -e /etc/uci-defaults/90-qosmate-package | sort > "$work/staged"
diff "$work/updater" "$work/staged"
while read -r file; do
    test -s "$root$file"
    if grep -Fxq "$file" "$work/exec"; then test -x "$root$file"; else test ! -x "$root$file"; fi
done < "$work/updater"
test -s "$root/etc/uci-defaults/90-qosmate-package"
cmp "$root/etc/config/qosmate" "$root/usr/share/qosmate/qosmate-defaults"
sed -n '/^config global /,/^$/p' "$root/etc/config/qosmate" | grep -q "option enabled '0'"

busybox ash -e -s "$root" <<'ASH'
root=$1
set --
. "$root/etc/init.d/qosmate"
test "$UPD_CHANNEL" = package
test "$VERSION" != dev
QOSMATE_WAN_FILE=$root/wan
QOSMATE_HOTPLUG_SCRIPT=$root/hotplug
QOSMATE_NFT_INCLUDE=$root/dscptag.nft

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
# The only nft call an idle package may make removes a table left from before a reboot.
nft() { test "$*" = 'destroy table inet dscptag' || exit 51; nft_cleanup=1; }
prepare_legacy_installation() { exit 46; }
load_and_fix_config() { test "$1" = -nofix || exit 47; }
start_service
# A hotplug script, the nft include and the dscptag table can be left from before a reboot.
# An idle stop removes them.
: > "$QOSMATE_HOTPLUG_SCRIPT"
: > "$QOSMATE_NFT_INCLUDE"
stop_service
test ! -e "$QOSMATE_HOTPLUG_SCRIPT"
test ! -e "$QOSMATE_NFT_INCLUDE"
test "$nft_cleanup" = 1
health_check | grep -q 'service:disabled;config:ok;packages:ok;.*errors=0'
check_version | grep -q '^qosmate-'
if update -f -v snapshot; then exit 48; fi
# An enabled but idle installation must stay idle while apk runs post-install.
global_enabled=1
pkgname=qosmate start_service
pkgname=qosmate stop_service
test "$global_enabled" = 1
# rc.common hides this failure from start callers. Activation must report it and roll back,
# which removes the hotplug script that start_service creates before its checks.
start() { return 0; }
procd_open_service() { :; }
procd_close_service() { :; }
start_service() {
    test "$global_enabled" = 1 || exit 49
    : > "$QOSMATE_HOTPLUG_SCRIPT"
    return "$start_result"
}
global_enabled=0
start_result=7
if activate; then exit 50; else test "$?" = 7; fi
test "$global_enabled" = 0
test ! -e "$QOSMATE_HOTPLUG_SCRIPT"
start_result=0
activate
test "$global_enabled" = 1
# A failed sysupgrade.conf cleanup must fail the uci-defaults script, so that it runs again.
remove_legacy_files() { :; }
migrate_config() { :; }
preserve_config_files() { return 1; }
if post_update_2; then exit 52; fi
preserve_config_files() { :; }
post_update_2
ASH

echo "Core package checks passed"
