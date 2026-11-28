#!/bin/bash

# This script mounts Linux RAID MD devices to /var/media/{LABEL}
# Started by udev through systemd-run when a RAID device is added
# Usage: mount-md-device.sh md127

MD_DEVICE="/dev/$1"
MOUNT_BASE="/var/media"
# The notify scripts are taken from this directory, so copies in /storage work too
NOTIFY_DIR="$(dirname "$0")"
KODI_NOTIFY="${NOTIFY_DIR}/kodi-notify.sh"
PUSHOVER_NOTIFY="${NOTIFY_DIR}/pushover-notify.sh"
ALERT_TRIES_MAX=30
ALERT_RETRY_SECONDS=10
IS_TTY=false

# Check if the script is being run in a terminal
if test -t 0 ; then
    IS_TTY=true
fi

# Function to print debug messages if running in a terminal
debug(){
    if ${IS_TTY} ; then
        echo -e "\e[1;34m$@\e[0m"  # Blue text for debug messages
    fi
}

# Log function to handle both logging and debugging
log() {
    logger -t mount-md "$@"
    debug "$@"
}

# At boot, Kodi, the network and the clock may not be ready yet, so repeat an
# alert until it gets through (for about five minutes)
deliver() {
    local try=1
    while [ ${try} -le ${ALERT_TRIES_MAX} ]; do
        "$@" && return 0
        sleep ${ALERT_RETRY_SECONDS}
        try=$(( try + 1 )) # busybox has no C-style for loop
    done
    log "Gave up sending an alert with $1"
    return 1
}

# Check if device is already mounted
if grep -q "^${MD_DEVICE} " /proc/mounts; then
    log "${MD_DEVICE} is already mounted."
    exit 0
fi

# Exit if device doesn't exist
if [ ! -b "${MD_DEVICE}" ]; then
    log "Device ${MD_DEVICE} does not exist"
    exit 1
fi

# Wait a moment for device to be fully available
sleep 2

# Try to get filesystem label
LABEL=$(blkid -s LABEL -o value "${MD_DEVICE}")
if [ -z "${LABEL}" ]; then
    # If no label, use device name
    LABEL=$(basename "${MD_DEVICE}")
fi

SYSTEMD_UNIT_NAME="var-media-${LABEL}.mount"
debug "Systemd unit name: ${SYSTEMD_UNIT_NAME}"

# Create mount point
MOUNT_POINT="${MOUNT_BASE}/${LABEL}"
mkdir -p "${MOUNT_POINT}"

# Mount with retries - due to Systemd bug 1741
MOUNT_TRIES=1
MOUNT_TRIES_MAX=3

until [[ ${MOUNT_TRIES} -gt ${MOUNT_TRIES_MAX} ]] ; do
    log "Attempting to mount ${MD_DEVICE} at ${MOUNT_POINT} [${MOUNT_TRIES}/${MOUNT_TRIES_MAX}]"
    # mount -o defaults,noatime "${MD_DEVICE}" "${MOUNT_POINT}"
    systemd-mount --options noatime "${MD_DEVICE}" "${MOUNT_POINT}"
    MOUNT_TRIES=$(( MOUNT_TRIES + 1 )) # busybox shell-compatible increment
    sleep 1 # Give it a moment to settle

    log "Unit '${SYSTEMD_UNIT_NAME}' status: $(systemctl is-active ${SYSTEMD_UNIT_NAME})"

    if systemctl is-active --quiet "${SYSTEMD_UNIT_NAME}" ; then
        log "Successfully mounted ${MD_DEVICE} at ${MOUNT_POINT}"
        ${KODI_NOTIFY} "Mount MD Successful" "Mounted ${MD_DEVICE} at ${MOUNT_POINT}" 20000 info
        chmod 755 "${MOUNT_POINT}"
        exit 0
    else
        log "Systemd unit ${SYSTEMD_UNIT_NAME} is not active; doing systemd daemon-reload to handle Systemd bug 1741."
        systemctl daemon-reload
    fi
    sleep 1
done

MESSAGE="Failed to mount ${MD_DEVICE} at ${MOUNT_POINT} after ${MOUNT_TRIES_MAX} attempts."
log "${MESSAGE}"
# Side by side, so that one waiting doesn't delay the other
deliver "${PUSHOVER_NOTIFY}" "Mount MD Failed" "${MESSAGE}" 1 &
deliver "${KODI_NOTIFY}" "Mount MD Failed" "${MESSAGE}" 20000 error &
wait
exit 1
