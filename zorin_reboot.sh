#!/usr/bin/env bash

# ==============================================================================
# Zorin OS Reboot & Schedule Script (RMM / Action1 Compatible)
# ==============================================================================
# Purpose:
#   Reboots a Zorin OS (Ubuntu-based) endpoint immediately, schedules a delayed
#   or timed reboot, cancels a pending reboot, or runs a safe dry-run test.
#
# Execution Context:
#   Designed to run as root from an RMM automation engine (such as Action1)
#   or via sudo on a Linux workstation.
#
# Usage:
#   ./zorin_reboot.sh now                 -> Reboot immediately
#   ./zorin_reboot.sh +15                 -> Reboot in 15 minutes
#   ./zorin_reboot.sh 22:30               -> Reboot at 22:30 (endpoint local time)
#   ./zorin_reboot.sh cancel              -> Cancel an active scheduled reboot
#   ./zorin_reboot.sh dry-run +15         -> Simulate scheduling without rebooting
# ==============================================================================

set -euo pipefail

MODE="${1:-+15}"
TARGET="${2:-+15}"
LOG_FILE="/var/log/action1-zorin-reboot.log"
MSG="System maintenance reboot scheduled by IT (${MODE}). Please save your work."

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S %Z') - $*" \vert{} tee -a "$LOG_FILE"
}

send_desktop_notice() {
  local notice_text="$1"

  while IFS= read -r line; do
    uid=$(echo "$line" | awk '{print $1}')
    user=$(echo "$line" | awk '{print $2}')
    runtime_dir="/run/user/${uid}"

    if [[ -d "$runtime_dir" && -S "${runtime_dir}/bus" ]]; then
      su -s /bin/bash "$user" -c \
        "DBUS_SESSION_BUS_ADDRESS=unix:path=${runtime_dir}/bus notify-send -u critical 'Scheduled Reboot' '${notice_text}'" \
        2>/dev/null || true
    fi
  done < <(loginctl list-users --no-legend 2>/dev/null || true)
}

if [[ "$MODE" == "dry-run" ]]; then
  log "[DRY-RUN] Simulating reboot scheduling with target argument: '${TARGET}'"

  if [[ -f /var/run/reboot-required ]]; then
    pkgs=$(tr '\n' ',' < /var/run/reboot-required.pkgs 2>/dev/null || echo 'unknown')
    log "[DRY-RUN] /var/run/reboot-required is PRESENT (packages: ${pkgs%,})"
  else
    log "[DRY-RUN] /var/run/reboot-required is NOT present (no pending OS update reboot flag)."
  fi

  if [[ -f /run/systemd/shutdown/scheduled ]]; then
    log "[DRY-RUN] A system shutdown/reboot is currently scheduled on this host."
  else
    log "[DRY-RUN] No system shutdown/reboot is currently queued."
  fi

  log "[DRY-RUN] Skipping 'shutdown' and desktop notification calls. Test completed cleanly."
  exit 0
fi

if [[ "$MODE" == "cancel" ]]; then
  log "Cancelling any scheduled shutdown/reboot..."
  shutdown -c || true
  send_desktop_notice "Scheduled system reboot has been cancelled."
  log "Cancel complete."
  exit 0
fi

if [[ "$MODE" == "now" || "$MODE" =~ ^\+[0-9]+$ || "$MODE" =~ ^([0-1][0-9]\vert{}2[0-3]):[0-5][0-9]$ ]]; then
  log "Scheduling reboot with parameter: '$MODE'"
  send_desktop_notice "$MSG"
  shutdown -r "$MODE" "$MSG"
  log "Shutdown command accepted for '$MODE'."
else
  log "ERROR: Invalid mode '$MODE'. Use 'now', '+minutes', 'HH:MM' (00:00-23:59), 'cancel', or 'dry-run'."
  exit 1
fi