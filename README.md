# Linux, Networking & Server Automation Lab

A portfolio-grade Linux sysadmin, networking, security hardening, and automation project covering **Module 2 (Linux)**, **Module 3 (Networking)**, **Module 4 (Bash Scripting)**, and **Module 5 (Git)**.

| Attribute | Details |
| :--- | :--- |
| **Resource Source** | DevOps-Project-03 (Fun with Linux) + devops-exercises |
| **Syllabus Covered** | Linux, Networking, Bash Scripting, Git |
| **Environment** | Ubuntu on WSL2 (`systemd=true`) / Local VM / AWS EC2 Free Tier |
| **Key Deliverables** | Idempotent provisioning script, health audit script, cron job, custom `systemd` unit, SSH & UFW hardening |

---

## Repository Structure

```text
linux-server-automation-lab/
├── README.md                     # Architecture, lab walkthrough, verification & Errors/Fixes log
├── scripts/
│   ├── setup_env.sh              # Idempotent user, group & directory provisioning script
│   └── server_audit.sh           # System health, memory, disk, ports & failed-service audit
├── systemd/
│   └── server-audit.service      # Custom systemd oneshot service unit
└── screenshots/                  # Terminal proof (df -h, ss -tulpn, ufw status, systemctl)
```

---

## 1. Environment Setup

This lab requires a real Linux environment with `systemd`, `cron`, and kernel firewall support (plain Docker containers are avoided because `systemd` and `ufw`/`iptables` are restricted).

- **Option A — Local Ubuntu on WSL2 / VM (Used Here):**
  Ensure `systemd` is enabled in `/etc/wsl.conf`:
  ```ini
  [boot]
  systemd=true
  ```
- **Option B — AWS EC2 Free Tier (Required for EBS Volume Steps):**
  Launch a `t2.micro` or `t3.micro` Ubuntu 24.04 LTS instance with SSH (`22/tcp`) restricted to *My IP*, and terminate both the instance and EBS volume after cleanup.

---

## 2. Part 1 — Core Linux Lab Summary

### 2.1 Users, Groups, Ownership & The Permission Trap
- Created `user1`–`user3` with home directories and `/bin/bash`, plus groups `devops` and `aws` (`usermod -g devops` for primary group; `usermod -aG aws` to append secondary groups).
- **Real-World Permission Trap:** Normal non-root users receive `Permission denied` when creating directories/files directly under `/` or running `useradd`. Resolved intentionally in two ways instead of granting everyone root:
  1. **Scoped `sudo`:** Added `user1` to the `sudo` group (`usermod -aG sudo user1`) for delegated user/group administration (`user4`, `user5`, `app`, `database`).
  2. **Group Ownership & Permissions:** Used group-owned directories (`chgrp devops /opt/lab_data && chmod 770 /opt/lab_data`) so authorized group members can collaborate safely.

### 2.2 Relative Paths, Text Processing & System Search
- Practiced relative path traversal (`../../../../../opt/dir14/dir10/f1`), file moves, and recursive cleanup.
- **Non-Editor & `vi` Text Processing:** Replaced text in-place with `sed -i 's/DevOps/devops/g' /f3` and performed `vi` yank/paste (`yy`, `10p`) and global replace (`:%s/Engineer/engineer/g`).
- **System Search:** Audited files and users with `find / -name "f3" 2>/dev/null`, `ls -1A / | wc -l`, and `tail -n 1 /etc/passwd`.

### 2.3 Storage & EBS Volume Mounting (AWS EC2) & Cleanup
- Provisioned a 5 GB `gp3` EBS volume in the **same Availability Zone** as the EC2 instance, formatted with `mkfs.ext4`, mounted to `/data`, and verified capacity with `df -h`.
- **Cleanup:** Unmounted `/data` (`umount /data`), removed temporary lab directories/users/groups, and detached/deleted cloud resources to prevent billing.

---

## 3. Part 2 — Automation & Hardening Deliverables

### 3.1 Deliverable 1: Idempotent Provisioning Script (`scripts/setup_env.sh`)
Safely provisions groups (`devops`, `aws`, `app`, `database`), users (`user1`–`user5`), group memberships, and `/opt/lab_data` (`770`, `user1:devops`) using `set -euo pipefail` and existence checks (`getent group`, `id`) so it can be re-run without errors:

```bash
chmod +x scripts/setup_env.sh
sudo ./scripts/setup_env.sh
```

### 3.2 Deliverable 2: Server Health & Security Audit (`scripts/server_audit.sh`)
Collects a timestamped report of:
- Host & uptime (`uptime`)
- Memory usage in MB (`free -m`)
- Disk usage (`df -h --total`)
- Listening TCP/UDP ports (`ss -tulpn`)
- Failed `systemd` units (`systemctl --failed --no-pager`)

```bash
chmod +x scripts/server_audit.sh
sudo ./scripts/server_audit.sh
```

### 3.3 Deliverable 3: Cron Automation
Scheduled `server_audit.sh` in root's crontab to run every 15 minutes:

```bash
sudo crontab -e
# Add:
*/15 * * * * /home/ubuntu/Project1/linux-server-automation-lab/scripts/server_audit.sh

# Verify:
sudo crontab -l
```

### 3.4 Deliverable 4: SSH Key Hardening & UFW Firewall
1. **Ed25519 Key Authentication & Permissions:**
   ```bash
   ssh-keygen -t ed25519 -C "devops-lab"
   mkdir -p ~/.ssh && chmod 700 ~/.ssh
   chmod 600 ~/.ssh/authorized_keys
   ```
2. **Disable Password & Root Logins (`/etc/ssh/sshd_config.d/99-hardening.conf`):**
   ```ini
   PasswordAuthentication no
   PermitRootLogin no
   PubkeyAuthentication yes
   ```
   ```bash
   sudo sshd -t && sudo systemctl enable --now ssh && sudo systemctl restart ssh
   ```
3. **UFW Firewall Configuration:**
   ```bash
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow 22/tcp
   sudo ufw allow 80/tcp
   sudo ufw --force enable
   sudo ufw status verbose
   ```

### 3.5 Deliverable 5: Custom Systemd Service (`systemd/server-audit.service`)
Runs the audit script as a managed `oneshot` service after `network.target`:

```bash
sudo cp systemd/server-audit.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable server-audit.service
sudo systemctl start server-audit.service
sudo journalctl -u server-audit.service -n 20 --no-pager
```

---

## 4. Part 3 — Git Workflow

Followed feature-branch best practices instead of pushing a single commit directly to `main`:

```bash
git init -b main
git checkout -b feature/automation-scripts
git add README.md scripts/ systemd/ screenshots/
git commit -m "feat: add idempotent provisioning, audit script, systemd unit, and docs"
git checkout main
git merge feature/automation-scripts
git remote add origin https://github.com/<your-username>/linux-server-automation-lab.git
git push -u origin main
```

---

## 5. Verification Commands

```bash
# 1. Provisioned users, groups & shared directory
id user1 && id user2 && ls -ld /opt/lab_data

# 2. Disk, listening ports & firewall proof (saved in screenshots/)
df -h
ss -tulpn
sudo ufw status verbose

# 3. Systemd service & journal logs
systemctl status server-audit.service --no-pager
sudo journalctl -u server-audit.service -n 20 --no-pager

# 4. SSH hardening verification (key succeeds, password rejected)
ssh -i ~/.ssh/id_ed25519 ubuntu@localhost
ssh -o PubkeyAuthentication=no ubuntu@localhost
```

---

## 6. Errors & Fixes Log

| Error Encountered | Root Cause | Fix Applied |
| :--- | :--- | :--- |
| `Permission denied` when `user4` creates `/f3` | `/` is owned by `root:root` (`755`) | Used a group-owned directory (`/opt/lab_data` with `chmod 770`) or granted scoped `sudo` access. |
| SSH key rejected (`Permission denied (publickey)`) | `~/.ssh` or `authorized_keys` permissions were too open | Set `chmod 700 ~/.ssh` and `chmod 600 ~/.ssh/authorized_keys`. |
| `umount: /data: target is busy` | Shell `cwd` or an active process was still inside `/data` | Ran `cd ~` and checked `lsof /data` before unmounting. |
| Cron job runs script but commands fail | Cron uses a minimal `PATH` (`/usr/bin:/bin`) | Used absolute paths or set `PATH` explicitly inside the script. |
| `sshd_config` changes overridden on Ubuntu | Drop-in files under `/etc/ssh/sshd_config.d/` take precedence | Placed hardening rules in `/etc/ssh/sshd_config.d/99-hardening.conf` and verified with `sudo sshd -T`. |

---

## 7. Key Concepts & Takeaways

- **`usermod -g` vs `usermod -aG`:** `-g` sets the primary group; `-aG` appends a secondary group (omitting `-a` overwrites existing secondary groups).
- **`chmod 770` vs `755`:** `770` grants `rwx` to owner and group with zero access to others; `755` allows others to read and execute.
- **`ss -tulpn` vs `netstat`:** `ss` is the modern, faster replacement reading directly from kernel netlink sockets (TCP, UDP, listening, process, numeric).
- **`set -euo pipefail`:** Exits on non-zero status (`-e`), errors on unset variables (`-u`), and catches failures inside pipes (`-o pipefail`).
- **Systemd Troubleshooting:** Inspect unit state and logs with `systemctl status <svc>` and `journalctl -u <svc> -xe`.
- **AWS EBS AZ Scoping:** EBS volumes are Availability Zone-scoped and cannot be attached to an EC2 instance in a different AZ.
