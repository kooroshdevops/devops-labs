#!/bin/sh
set -eu

node() {
    target=$1
    shift
    docker exec -e LC_ALL=C "clab-linux-acl-$target" "$@"
}

actor() {
    target=$1
    account=$2
    shift 2
    node "$target" runuser -u "$account" -- "$@"
}

deny() {
    label=$1
    shift
    if detail=$("$@" 2>&1); then
        printf 'FAIL: %s unexpectedly succeeded\n' "$label" >&2
        exit 1
    fi
    case "$detail" in
        *'Permission denied'*) printf 'PASS: %s was denied\n' "$label" ;;
        *) printf 'FAIL: %s returned an unexpected error:\n%s\n' "$label" "$detail" >&2; exit 1 ;;
    esac
}

[ "$(actor backup-client svc-backup id -u)" = 2101 ]
[ "$(actor monitor-client svc-monitor id -u)" = 2102 ]
[ "$(actor app-client svc-app id -u)" = 2103 ]

# Create a fresh fixture at each run. Never overwrite an existing backup.
fixture=$(node acl-server mktemp -d /shared/acl-probe.XXXXXXXX)
sample=$fixture/backup.txt
node acl-server chown 2101:2101 "$fixture"
node acl-server setfacl -m u:2102:--x,u:2103:--- "$fixture"
node acl-server setfacl -d -m u::rwx,u:2102:r-x,u:2103:---,g::---,m::rwx,o::--- "$fixture"

actor backup-client svc-backup sh -c 'printf "%s\n" "Backup test" > "$1"' sh "$sample"
printf 'PASS: Backup created the sample\n'

[ "$(actor monitor-client svc-monitor cat "$sample")" = 'Backup test' ]
printf 'PASS: Monitoring read the sample\n'
deny 'Monitoring append' actor monitor-client svc-monitor sh -c 'printf "%s\n" "Unexpected write" >> "$1"' sh "$sample"
deny 'Application read' actor app-client svc-app cat "$sample"
deny 'Application create' actor app-client svc-app touch "$fixture/unauthorized.txt"

[ "$(actor backup-client svc-backup cat "$sample")" = 'Backup test' ]
mode=$(node acl-server stat -c '%u:%g %a' "$sample")
[ "$mode" = '2101:2101 660' ]
acl=$(node acl-server getfacl -n -c "$sample")
printf '%s\n' "$acl" | grep -Eq '^user:2102:r-x[[:space:]]+#effective:r--$'
printf '\nOwner:group and mode: %s\n%s\nFixture: %s\n' "$mode" "$acl" "$fixture"
