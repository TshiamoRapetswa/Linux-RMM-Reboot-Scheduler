
# Zorin OS Reboot & Schedule Automation

A defensive Bash utility for managing reboots on Zorin OS (Ubuntu-based) endpoints through an RMM platform (such as Action1) or an administrative shell.

The script supports immediate reboots, relative delays, 24-hour clock scheduling, safe dry-runs, reboot cancellation, desktop notifications for active user sessions, and local audit logging.

## Features

- **Flexible Scheduling Modes:** Reboot immediately (`now`), after a specified delay (`+15`), or at a specific local time (`HH:MM`).
- **Safe Dry-Run Mode:** Checks `/var/run/reboot-required` and `/run/systemd/shutdown/scheduled` without triggering a reboot or notifying users.
- **Instant Cancellation:** Cancels queued reboots using `shutdown -c` and notifies logged-in users.
- **Desktop Session Awareness:** Uses `loginctl` and each active user's `DBUS_SESSION_BUS_ADDRESS` with `notify-send` to display desktop notifications when scripts are executed as root through an RMM platform. Also supports terminal notifications using `wall`.
- **Audit Logging:** Records timestamped execution details in `/var/log/action1-zorin-reboot.log` and outputs messages to `stdout` for RMM task logs.

## Installation

### 1. Copy the Script

Create the installation directory and copy the script to `/usr/local/sbin/`.

```bash
sudo mkdir -p /usr/local/sbin
sudo cp zorin_reboot.sh /usr/local/sbin/zorin_reboot.sh
```

### 2. Set Ownership and Permissions

Assign ownership to root and configure executable permissions.

```bash
sudo chown root:root /usr/local/sbin/zorin_reboot.sh
sudo chmod 0750 /usr/local/sbin/zorin_reboot.sh
```

## Usage Examples

### Safe Dry-Run

Simulates reboot scheduling without initiating a reboot or displaying desktop notifications.

```bash
sudo /usr/local/sbin/zorin_reboot.sh dry-run +15
```

### Schedule a Reboot in 15 Minutes

Notifies active users before scheduling the reboot.

```bash
sudo /usr/local/sbin/zorin_reboot.sh +15
```

### Schedule a Reboot at a Specific Time

Schedules a reboot for 22:30 using the endpoint's local timezone.

```bash
sudo /usr/local/sbin/zorin_reboot.sh 22:30
```

### Cancel a Scheduled Reboot

Cancels any pending shutdown or reboot.

```bash
sudo /usr/local/sbin/zorin_reboot.sh cancel
```

### Reboot Immediately

Initiates an immediate reboot. Recommended only during approved maintenance windows.

```bash
sudo /usr/local/sbin/zorin_reboot.sh now
```

## RMM Integration (Action1)

The script can be deployed and executed remotely through an RMM platform such as Action1.

In the Action1 script execution **Parameters** field, pass the required mode directly without quotation marks.

| Parameter | Description |
|---|---|
| `dry-run +15` | Performs a safe validation run. |
| `+15` | Schedules a reboot with a 15-minute warning window. |
| `+30` | Schedules a reboot with a 30-minute warning window. |
| `22:30` | Schedules a reboot at 22:30 local endpoint time. |
| `cancel` | Cancels a pending scheduled reboot. |
| `now` | Initiates an immediate reboot. |

## Sanitized Sample Output

### 1. Dry-Run Execution

```text
admin@workstation-01:~$ sudo /usr/local/sbin/zorin_reboot.sh dry-run +15

2026-12-02 11:15:19 SAST - [DRY-RUN] Simulating reboot scheduling with target argument: '+15'
2026-12-02 11:15:19 SAST - [DRY-RUN] /var/run/reboot-required is NOT present (no pending OS update reboot flag).
2026-12-02 11:15:19 SAST - [DRY-RUN] No system shutdown/reboot is currently queued.
2026-12-02 11:15:19 SAST - [DRY-RUN] Skipping 'shutdown' and desktop notification calls. Test completed cleanly.
```

### 2. Scheduled Reboot

```text
admin@workstation-01:~$ sudo /usr/local/sbin/zorin_reboot.sh +5

2026-12-02 11:19:03 SAST - Scheduling reboot with parameter: '+5'
Reboot scheduled for Wed 2026-12-02 11:24:04 SAST, use 'shutdown -c' to cancel.
2026-12-02 11:19:04 SAST - Shutdown command accepted for '+5'.
```

### 3. Reboot Cancellation

```text
admin@workstation-01:~$ sudo /usr/local/sbin/zorin_reboot.sh cancel

2026-12-02 11:19:57 SAST - Cancelling any scheduled shutdown/reboot...
2026-12-02 11:20:01 SAST - Cancel complete.
```

## Safety & Operational Notes

- **Test Before Deployment:** Always test the `dry-run` and `cancel` functions on a single test endpoint before deploying to larger endpoint groups.
- **Timezone Awareness:** `HH:MM` scheduling uses the endpoint's local system time, not the RMM console's timezone.
- **Avoid Unplanned Reboots:** Avoid using `now` on actively used workstations. Use `+15` or `+30` to give users sufficient time to save their work.
- **Maintenance Windows:** Schedule immediate reboots only during approved maintenance windows.
- **Log Management:** Review `/var/log/action1-zorin-reboot.log` when troubleshooting script execution.
- **Data Sanitization:** Never commit internal hostnames, usernames, IP addresses, credentials, or unredacted organizational logs to public repositories.

## Disclaimer

This utility is intended for authorized system administration and endpoint management. Always validate the script in a controlled environment before production deployment.
