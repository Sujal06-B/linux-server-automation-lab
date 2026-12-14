#!/usr/bin/env bash

set -euo pipefail
if [[ $EUID -ne 0 ]]; then
 echo "Error: Run this script as root or with sudo." >&2
 exit 1
fi

GROUPS=("devops" "aws" "app" "database")
for grp in "${GROUPS[@]}"; do
 if ! getent group "$grp" >/dev/null; then
 groupadd "$grp"
 echo "[OK] Created group: $grp"
 fi
done

USERS=("user1" "user2" "user3" "user4" "user5")
for usr in "${USERS[@]}"; do
 if ! id "$usr" >/dev/null 2>&1; then
 useradd -m -s /bin/bash "$usr"
 echo "[OK] Created user: $usr"
 fi
done

usermod -g devops user2
usermod -g devops user3
usermod -aG aws,sudo user1

mkdir -p /opt/lab_data
chown user1:devops /opt/lab_data
chmod 770 /opt/lab_data

echo "[DONE] Lab environment provisioned."
