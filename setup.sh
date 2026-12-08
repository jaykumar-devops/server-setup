#!/bin/bash
# Prepare a fresh Ubuntu server for the cicd-practice stack.
set -euo pipefail

echo "== Base packages =="
sudo apt-get update -y
sudo apt-get install -y unzip curl git

echo "== Docker (official packages, only if missing) =="
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sudo sh
fi
sudo usermod -aG docker "$USER"

echo "== Swap file (2 GB, only if missing) =="
if ! swapon --show | grep -q '/swapfile'; then
  if [ ! -f /swapfile ]; then
    sudo fallocate -l 2G /swapfile
    sudo chmod 600 /swapfile
    sudo mkswap /swapfile
  fi
  sudo swapon /swapfile
fi
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null

echo "== AWS CLI =="
if ! command -v aws >/dev/null 2>&1; then
  curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip -q -o /tmp/awscliv2.zip -d /tmp
  sudo /tmp/aws/install
fi

echo "== Backup script and daily cron job =="
cp "$(dirname "$0")/backup-db.sh" "$HOME/backup-db.sh"
chmod +x "$HOME/backup-db.sh"
mkdir -p "$HOME/backups"
CRON_LINE="0 2 * * * $HOME/backup-db.sh >> $HOME/backups/backup.log 2>&1"
( crontab -l 2>/dev/null || true ) | { grep -v 'backup-db.sh' || true; } > /tmp/cron.new
echo "$CRON_LINE" >> /tmp/cron.new
crontab /tmp/cron.new

echo "== Done. Log out and log in again so the docker group works. =="
