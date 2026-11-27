#!/bin/sh
# Asks for the Pushover credentials, saves them readable by root only, and sends a test.
# Run it in a terminal; nothing you type is shown.

ENV_FILE=/storage/.config/pushover.env

ask() {
  printf '%s: ' "$1" >&2
  read -r -s value
  echo >&2
  case "${value}" in
    ''|*[!A-Za-z0-9]*) echo "Expected letters and digits only; nothing saved." >&2; return 1 ;;
  esac
  printf '%s' "${value}"
}

token=$(ask "Pushover application API token") || exit 1
user=$(ask "Pushover user key") || exit 1

(umask 077; printf 'PUSHOVER_TOKEN=%s\nPUSHOVER_USER=%s\n' "${token}" "${user}" > "${ENV_FILE}")
chmod 600 "${ENV_FILE}"

if "$(dirname "$0")/pushover-notify.sh" "Pi alerts" "Phone alerts from LibreELEC are set up."; then
  echo "Saved. Pushover accepted a test message; check your phone."
else
  echo "Saved, but the test failed. See: journalctl -t pushover-notify" >&2
  exit 1
fi
