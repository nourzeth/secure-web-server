#!/bin/bash
URL="${1:-http://localhost/health}"
LOG="/var/log/secure-web-health.log"
TS=$(date '+%Y-%m-%d %H:%M:%S')

if curl -fsS --max-time 5 "$URL" > /dev/null; then
  echo "$TS OK $URL" >> "$LOG"
else
  echo "$TS FAIL $URL, restarting container" >> "$LOG"
  docker restart secure-web >> "$LOG" 2>&1
fi
