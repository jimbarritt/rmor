default:
    @just --list

# smoke test: full MCP handshake, fetch https://jimbarritt.com, tail the log
smoke-local:
    @bash ops/local/smoke.sh
