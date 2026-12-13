#!/bin/sh
# Run with: busybox ash tests/selective-offload.sh (no router required).
set -eu
cd "$(dirname "$0")/.."
# Source only the pure generator from the OpenWrt init script.
eval "$(sed -n '/^generate_selective_offload_rules() (/,/^prepare_selective_offload() {/p' etc/init.d/qosmate | sed '$d')"
log_msg() { :; }
config_get() {
    local var="$1" section="$2" key="$3" default="${4:-}" val
    case "$key" in
        name) val="${section}" ;;
        target) val="${TARGET:-}" ;;
        download_limit) val="${DOWN:-0}" ;;
        upload_limit) val="${UP:-0}" ;;
        *) val="$default" ;;
    esac
    export "$var=$val"
}
config_get_bool() { export "$1=${ENABLED:-1}"; }
config_foreach() { "$1" first; }

expect_contains() {
    case "$1" in *"$2"*) ;; *) printf 'FAIL: expected %s in %s\n' "$2" "$1" >&2; exit 1 ;; esac
}
expect_empty() { [ -z "$1" ] || { printf 'FAIL: expected empty: %s\n' "$1" >&2; exit 1; }; }

rules=$(TARGET='10.1.1.2 2001:db8::2 10.1.2.0/24 10.1.3.1-10.1.3.9' DOWN=1000 generate_selective_offload_rules)
expect_contains "$rules" 'ip saddr 10.1.1.2 counter return'
expect_contains "$rules" 'ip daddr 10.1.1.2 counter return'
expect_contains "$rules" 'ip6 saddr 2001:db8::2 counter return'
expect_contains "$rules" 'ip6 daddr 2001:db8::2 counter return'
expect_contains "$rules" 'ip saddr 10.1.2.0/24 counter return'
expect_contains "$rules" 'ip daddr 10.1.3.1-10.1.3.9 counter return'
expect_contains "$(TARGET='10.1.1.2' UP=1000 generate_selective_offload_rules)" 'ip daddr 10.1.1.2 counter return'
expect_empty "$(TARGET='10.1.1.2' DOWN=0 UP=0 generate_selective_offload_rules)"
expect_empty "$(TARGET='10.1.1.2' DOWN=1000 ENABLED=0 generate_selective_offload_rules)"
for target in '@guests' '!=10.1.1.2' '00:11:22:33:44:55' '10.1.1.2;flush' '*'; do
    rules=$(TARGET="$target" DOWN=1000 generate_selective_offload_rules)
    [ "$rules" = 'counter return comment "qosmate-selective-offload-fallback"' ] || exit 1
done
printf '%s\n' 'Selective offload generator tests passed.'
