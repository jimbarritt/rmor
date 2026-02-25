#!/usr/bin/env bash
set -euo pipefail

BINARY="${BINARY:-./target/debug/rmor}"
URL="${URL:-https://jimbarritt.com}"

# --- preflight ---
[[ -x "$BINARY" ]] || {
  echo "error: binary not found: $BINARY"
  echo "       run: cargo build"
  exit 1
}
command -v jq >/dev/null || { echo "error: jq is required"; exit 1; }

echo "binary : $BINARY"
echo "url    : $URL"
echo

# --- setup ---
WORK=$(mktemp -d)
OUT="$WORK/out.jsonl"
touch "$OUT"

cleanup() {
  kill "$SERVER_PID" 2>/dev/null || true
  rm -rf "$WORK"
}
trap cleanup EXIT

# Use a named pipe for server stdin so we can keep it open while waiting
mkfifo "$WORK/in"

# Start server: reads from named pipe, appends to regular file
# (regular file avoids FIFO buffer limits on large responses)
"$BINARY" < "$WORK/in" >> "$OUT" &
SERVER_PID=$!

# Open write end of named pipe — server can now start reading
exec 3>"$WORK/in"

send() { printf '%s\n' "$1" >&3; }

# Wait for the N-th line to appear in the output file (30s timeout)
recv() {
  local n=$1
  local i=0
  while true; do
    local count
    count=$(wc -l < "$OUT" 2>/dev/null | tr -d ' ')
    [[ "$count" -ge "$n" ]] && { sed -n "${n}p" "$OUT"; return; }
    sleep 0.1
    i=$((i + 1))
    [[ $i -lt 300 ]] || { echo "timeout waiting for response $n" >&2; exit 1; }
  done
}

# --- 1. initialize ---
send '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke-test","version":"0.1"}}}'

INIT=$(recv 1)
SERVER_INFO=$(printf '%s' "$INIT" | jq -r '.result.serverInfo | "\(.name) \(.version)"')
PROTOCOL=$(printf '%s' "$INIT"   | jq -r '.result.protocolVersion')
echo "[init]   server=${SERVER_INFO}  protocol=${PROTOCOL}"

# --- 2. initialized notification (no response) ---
send '{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}'

# --- 3. web_fetch tool call ---
send "$(printf '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"web_fetch","arguments":{"url":"%s"}}}' "$URL")"

echo "[fetch]  waiting..."
TOOL=$(recv 2)

IS_ERROR=$(printf '%s' "$TOOL" | jq -r '.result.isError')
TEXT=$(printf '%s' "$TOOL"     | jq -r '.result.content[0].text')
CHARS=${#TEXT}

echo "[fetch]  isError=${IS_ERROR}  chars=${CHARS}"
echo
printf '%s' "$TEXT" | head -5
echo
echo "..."

# Close server stdin so it can exit cleanly
exec 3>&-
wait "$SERVER_PID" 2>/dev/null || true

echo
echo "[log]    last 5 entries in ~/.rmor/rmor.log:"
tail -5 ~/.rmor/rmor.log
