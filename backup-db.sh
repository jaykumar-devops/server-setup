#!/bin/bash
set -euo pipefail

BACKUP_DIR="$HOME/backups"
BUCKET="s3://jay-cicd-db-backups-48213/db/"
REGION="us-east-1"
STAMP=$(date +%Y%m%d-%H%M%S)
FILE="$BACKUP_DIR/appdb-$STAMP.sql.gz"

mkdir -p "$BACKUP_DIR"
trap 'rm -f "$FILE.tmp"' ERR

docker exec cicd-practice-db-1 pg_dump -U appuser appdb | gzip > "$FILE.tmp"
mv "$FILE.tmp" "$FILE"

# keep only the 7 newest local backups
ls -1t "$BACKUP_DIR"/appdb-*.sql.gz | tail -n +8 | xargs -r rm --

# copy the new backup to S3
/usr/local/bin/aws s3 cp "$FILE" "$BUCKET" --region "$REGION" --only-show-errors

echo "$(date) backup ok: $FILE (uploaded to $BUCKET)"
