#!/usr/bin/env bash
set -euo pipefail
if [[ $EUID -ne 0 || $# -ne 1 ]]; then echo 'Usage: sudo bash deploy/setup-deploy.sh <public-key.pub>' >&2; exit 64; fi
public_key=$(realpath "$1")
scripts=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ssh-keygen -l -f "$public_key" >/dev/null
if [[ $(wc -l < "$public_key") -ne 1 ]] || ! grep -q '^ssh-ed25519 ' "$public_key"; then echo 'Expected one Ed25519 public key.' >&2; exit 64; fi
test -x /opt/fabric/bin/fabric
if id fabric-deploy >/dev/null 2>&1 || [[ -e /etc/sudoers.d/fabric-deploy ]]; then echo 'Local deployment identity already exists.' >&2; exit 1; fi
useradd --system --home-dir /opt/fabric/deploy-user --shell /bin/bash fabric-deploy
install -d -m 0755 /opt/fabric/deploy-user /opt/fabric/deploy-user/.ssh
install -m 0755 "$scripts/deploy-ssh.sh" "$scripts/deploy-release.sh" /opt/fabric/bin/
printf 'restrict,command="/opt/fabric/bin/deploy-ssh.sh" %s\n' "$(< "$public_key")" > /opt/fabric/deploy-user/.ssh/authorized_keys
chmod 0644 /opt/fabric/deploy-user/.ssh/authorized_keys
printf 'fabric-deploy ALL=(root) NOPASSWD: /opt/fabric/bin/deploy-release.sh\n' > /etc/sudoers.d/fabric-deploy
chmod 0440 /etc/sudoers.d/fabric-deploy
visudo -cf /etc/sudoers.d/fabric-deploy
