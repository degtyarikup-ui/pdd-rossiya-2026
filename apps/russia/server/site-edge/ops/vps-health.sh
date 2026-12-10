#!/usr/bin/env bash
set -euo pipefail
umask 077

status_directory=/var/lib/pdd-health
certificate=/etc/letsencrypt/live/pdd-drive-direct/fullchain.pem
settings=/etc/pdd-ops
billing_cache="$status_directory/invoices.json"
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
payload=$(mktemp "$status_directory/.ops.XXXXXXXX")
trap 'rm -f "$snapshot" "$payload"' EXIT
updated_at=$(( $(date +%s) * 1000 ))
jq -cn --argjson updatedAt "$updated_at" '$ARGS.positional as $failures | {updatedAt: $updatedAt, failures: $failures}' --args "${failures[@]}" > "$snapshot"
chmod 0644 "$snapshot"
mv "$snapshot" "$status_directory/status.json"

if [[ -s "$settings/billing-password" && -s "$settings/service-id" ]]; then
    last_billing_update=$(stat -c %Y "$billing_cache" 2>/dev/null || printf 0)
    if (( updated_at / 1000 - last_billing_update >= 900 )); then
        read -r billing_password < "$settings/billing-password"
        read -r service_id < "$settings/service-id"
        if printf 'user = "pdd-billing:%s"\n' "$billing_password" |
            curl -4 --config - --fail --silent --max-time 7 \
                --resolve vps30847.mnogoweb.in:443:127.0.0.1 'https://vps30847.mnogoweb.in/_internal/vps-billing' |
            jq -ce --arg service "$service_id" --argjson updatedAt "$updated_at" '
                select(.status == true and (.response.invoices | type == "array"))
                | {updatedAt: $updatedAt, invoices: [.response.invoices[] |
                    select((.service_id | tostring) == $service and .status == 1 and .type == "Services" and .amount_total > 0) |
                    {id, service_id, type, status, paid_date, amount_total, curr}]}
            ' > "$payload"; then
            if balance=$(printf 'user = "pdd-billing:%s"\n' "$billing_password" |
                curl -4 --config - --fail --silent --max-time 7 \
                    --resolve vps30847.mnogoweb.in:443:127.0.0.1 'https://vps30847.mnogoweb.in/_internal/vps-billing-balance' |
                jq -ce --argjson updatedAt "$updated_at" '
                    select(.status == true and (.response.balance | type == "number"))
                    | {updatedAt: $updatedAt, amount: .response.balance, currency: .response.balance_curr}
                    | select(.currency == "RUR" or .currency == "KZT")
                '); then
                jq --argjson balance "$balance" '. + {balance: $balance}' "$payload" > "$snapshot"
                payload_to_cache="$snapshot"
            else
                payload_to_cache="$payload"
            fi
            install -m 0600 "$payload_to_cache" "$billing_cache"
        fi
    fi
fi

if [[ -s "$billing_cache" ]]; then
    jq --slurpfile billing "$billing_cache" '. + {billing: $billing[0]}' "$status_directory/status.json" > "$payload"
else
    cp "$status_directory/status.json" "$payload"
fi

if [[ -s "$settings/heartbeat-token" ]]; then
    read -r token < "$settings/heartbeat-token"
    printf 'header = "Authorization: Bearer %s"\n' "$token" |
        curl -4 --config - --fail --silent --show-error --max-time 12 --output /dev/null \
            --header 'Content-Type: application/json' --data-binary "@$payload" \
            'https://edge.pdd-drive.app/_internal/vps-ops'
fi
