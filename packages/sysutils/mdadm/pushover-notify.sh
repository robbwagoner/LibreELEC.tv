#!/bin/sh
# Sends a phone notification through Pushover. https://pushover.net/api
# Usage: pushover-notify.sh "Title" "Message" [priority -1..1]
# Credentials come from /storage/.config/pushover.env; create it with pushover-setup.sh.

ENV_FILE=/storage/.config/pushover.env

if [ ! -f "${ENV_FILE}" ]; then
  logger -t pushover-notify "${ENV_FILE} is missing; no phone alert sent: $1"
  exit 1
fi
. "${ENV_FILE}"

REPLY=$(curl -sS --max-time 20 --retry 3 \
  --form-string "token=${PUSHOVER_TOKEN}" \
  --form-string "user=${PUSHOVER_USER}" \
  --form-string "title=$1" \
  --form-string "message=$2" \
  --form-string "priority=${3:-0}" \
  https://api.pushover.net/1/messages.json 2>&1)
logger -t pushover-notify "Pushover replied: ${REPLY}"

case "${REPLY}" in
  *'"status":1'*) exit 0 ;;
  *) exit 1 ;;
esac
