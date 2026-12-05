#!/usr/bin/env bash
set -euo pipefail
# Native daily backups are opt-in only for legacy hosts; NAS uses manual external backups.
[[ ${ENABLE_APP_BACKUP_TIMER:-false} != true || -f /run/lock/ali-release-retention.lock ]] || {
  echo 'Prepare the server-operations retention tmpfiles lock before installing this application.' >&2
  exit 1
}
if [[ ${ENABLE_APP_BACKUP_TIMER:-false} == true && -r /etc/server-maintenance-host && $(< /etc/server-maintenance-host) == nas ]]; then
  echo 'Scheduled internal application backups are disabled on NAS.' >&2; exit 1
fi
if [[ $EUID -ne 0 || $# -ne 1 ]]; then
  echo 'Usage: sudo bash deploy/install.sh <linux-binary>' >&2; exit 64
fi
nas=false
if [[ -r /etc/server-maintenance-host && $(< /etc/server-maintenance-host) == nas ]]; then
  nas=true
  for lock in /run/lock/server-maintenance.lock /run/lock/fabric-deploy.lock; do
    if [[ ! -f $lock || $(stat -c '%u:%g:%a' "$lock") != 0:0:644 ]]; then
      echo 'Prepare the root-owned NAS maintenance tmpfiles locks before installing this application.' >&2
      exit 1
    fi
  done
fi
binary=$(realpath "$1")
scripts=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ -e /opt/fabric || -e /etc/systemd/system/fabric.service ]] || id fabric >/dev/null 2>&1; then
  echo 'Existing installation or identity found; use the documented upgrade procedure.' >&2; exit 1
fi
if ss -H -ltn 'sport = :18082' | grep -q .; then echo 'Port 18082 is in use.' >&2; exit 1; fi
command -v vips >/dev/null
command -v vipsheader >/dev/null
useradd --system --home-dir /opt/fabric --shell /usr/sbin/nologin fabric
install -d -m 0755 /opt/fabric /opt/fabric/bin /opt/fabric/config /opt/fabric/docs /opt/fabric/releases
install -d -m 0700 -o fabric -g fabric /opt/fabric/data /opt/fabric/backups
install -m 0755 "$binary" /opt/fabric/bin/fabric
install -m 0644 "$scripts/nginx-location.conf" "$scripts/fabric.service" "$scripts/fabric-backup.service" "$scripts/fabric-backup.timer" "$scripts/fabric-cleanup.service" "$scripts/fabric-cleanup.timer" /opt/fabric/config/
runuser -u fabric -- /opt/fabric/bin/fabric init --data /opt/fabric/data
systemctl link /opt/fabric/config/fabric.service /opt/fabric/config/fabric-backup.service /opt/fabric/config/fabric-backup.timer /opt/fabric/config/fabric-cleanup.service /opt/fabric/config/fabric-cleanup.timer
systemctl daemon-reload
systemctl enable --now fabric.service
if [[ ${ENABLE_APP_BACKUP_TIMER:-false} == true ]]; then systemctl enable --now fabric-backup.timer;
else systemctl disable --now fabric-backup.timer; fi
if [[ $nas == true ]]; then systemctl enable --now fabric-cleanup.timer;
else systemctl disable --now fabric-cleanup.timer; fi
curl --fail --silent --retry 10 --retry-delay 1 --retry-connrefused http://127.0.0.1:18082/healthz
if [[ ${ENABLE_APP_BACKUP_TIMER:-false} == true ]]; then systemctl start fabric-backup.service; fi
echo 'Fabric installed. Add its Nginx location after local health verification.'
