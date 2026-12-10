#!/usr/bin/env bash
set -euo pipefail

status_directory=/var/lib/pdd-health
certificate=/etc/letsencrypt/live/pdd-drive-direct/fullchain.pem
failures=()

if ! systemctl is-active --quiet nginx; then
    failures+=(nginx)
elif ! curl --fail --silent --max-time 7 --output /dev/null \
    --resolve pdd-drive.app:443:127.0.0.1 https://pdd-drive.app/refund.html; then
    failures+=(site)
fi

if ! payment_status=$(curl --fail --silent --max-time 7 \
    --resolve api.pdd-drive.app:443:127.0.0.1 https://api.pdd-drive.app/api/pay/status) ||
    ! jq -e '.ok == true and (.available | type == "boolean")' <<< "$payment_status" >/dev/null; then
    failures+=(payment_api)
elif ! jq -e '.available' <<< "$payment_status" >/dev/null; then
    failures+=(payments_disabled)
fi

if ! systemctl is-active --quiet pdd-sync-site.timer || systemctl is-failed --quiet pdd-sync-site.service; then
    failures+=(sync)
fi

usage=$(df -P /var | awk 'NR==2 {sub(/%$/, "", $5); print $5}')
if (( usage >= 85 )); then
    failures+=(disk)
fi

if ! systemctl is-active --quiet certbot.timer ||
    ! openssl x509 -in "$certificate" -checkend $((14 * 86400)) -noout >/dev/null 2>&1; then
    failures+=(certificate)
fi

install -d -m 0755 "$status_directory"
snapshot=$(mktemp "$status_directory/.status.XXXXXXXX")
trap 'rm -f "$snapshot"' EXIT
updated_at=$(( $(date +%s) * 1000 ))
jq -cn --argjson updatedAt "$updated_at" '$ARGS.positional as $failures | {updatedAt: $updatedAt, failures: $failures}' --args "${failures[@]}" > "$snapshot"
chmod 0644 "$snapshot"
mv "$snapshot" "$status_directory/status.json"
