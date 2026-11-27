#!/bin/bash
#
# This file is used by mdadm.conf PROGRAM to rely on kodi-notify.sh for notifications.
#
# See "Monitor Mode" in mdadm(8) for details. http://linux.die.net/man/8/mdadm

case ${1} in
    NewArray)
        # Routine, and raised again by every daily check: log it only
        logger -t mdadm-notify "New RAID array detected: ${2}"
        exit 0
        ;;
    ArrayStarted)
        TITLE="RAID Array Started"
        MESSAGE="The RAID array has been started: ${2}"
        ICON="info"
        ;;
    ArrayStopped)
        TITLE="RAID Array Stopped"
        MESSAGE="The RAID array has been stopped: ${2}"
        ICON="info"
        ;;
    ArrayResyncing)
        TITLE="RAID Array Resyncing"
        MESSAGE="The RAID array is resyncing: ${2}"
        ICON="info"
        ;;
    DeviceDisappeared)
        TITLE="RAID Device Disappeared"
        MESSAGE="A RAID device has disappeared: ${2}"
        ICON="error"
        ;;
    RebuildStarted)
        TITLE="RAID Rebuild Started"
        MESSAGE="Rebuilding RAID array: ${2}"
        ICON="warning"
        ;;
    RebuildFinished)
        TITLE="RAID Rebuild Finished"
        MESSAGE="Rebuilding RAID array finished: ${2}"
        ICON="warning"
        ;;
    Fail)
        TITLE="RAID Device Failure"
        MESSAGE="A RAID device has failed: ${2}"
        ICON="error"
        ;;
    FailSpare)
        TITLE="RAID Spare Failure"
        MESSAGE="A spare RAID device failed while rebuilding: ${2}"
        ICON="error"
        ;;
    SparesMissing)
        TITLE="RAID Spares Missing"
        MESSAGE="The RAID array has fewer spares than configured: ${2}"
        ICON="warning"
        ;;
    DegradedArray)
        TITLE="RAID Array Degraded"
        MESSAGE="The RAID array is degraded: ${2}"
        ICON="error"
        ;;
    Rebuild[0-9]*)
        TITLE="RAID Rebuild Progress"
        MESSAGE="${1#Rebuild} percent done: ${2}"
        ICON="info"
        ;;
    TestMessage)
        TITLE="RAID Alert Test"
        MESSAGE="This is a test alert for ${2}"
        ICON="info"
        ;;
    *)
        TITLE="MDADM Notification"
        MESSAGE="Unhandled event type: ${1} (${2})"
        ICON="warning"
        ;;
esac
logger -t mdadm-notify "${TITLE}: ${MESSAGE}"
# The notify scripts are taken from this directory, so copies in /storage work too
"$(dirname "$0")/kodi-notify.sh" "${TITLE}" "${MESSAGE}" 30000 "${ICON}"

# Events that need someone to act also go to the phone
case ${1} in
    Fail|FailSpare|DegradedArray|DeviceDisappeared|SparesMissing)
        "$(dirname "$0")/pushover-notify.sh" "${TITLE}" "${MESSAGE}" 1
        ;;
    TestMessage)
        "$(dirname "$0")/pushover-notify.sh" "${TITLE}" "${MESSAGE}" 0
        ;;
esac
