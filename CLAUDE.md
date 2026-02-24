# rmor

Secure web fetch MCP server for Claude Code CLI, written in Rust.

## Problem

Claude Code's built-in `web_fetch` passes web content directly into the LLM context with no sanitisation or injection detection. This is especially dangerous in YOLO mode — a malicious page can inject instructions that hijack the agent mid-session.

## Solution

A local MCP server that replaces `web_fetch`. Not a transparent proxy — the key design requirement is the ability to go **interactive** when suspicious content is detected, so the user can decide before anything enters Claude's context.

## Core Flow

1. Fetch URL
2. **Preprocessor chain** — strip JS, hidden elements, decode entities, convert to clean text/markdown
3. **Scanner chain** — detect prompt injection patterns, structural anomalies (hidden divs, zero-size text, white-on-white, unusual encoding)
4. **Decision gate**:
   - Clean → pass through silently (zero friction normal path)
   - Suspicious → flag and go interactive (user decides before content enters context)

## Key Design Decisions

- **Rejected transparent proxy** — a proxy can't interrupt the flow to ask the user. The interactive circuit breaker on suspicious content is the whole point.
- **Plugin pipeline architecture** — inspired by ArmorLib (Rust crate): preprocessor modules + scan modules, composable and extensible.
- **Normal path is seamless** — only interrupts when confidence is low. Must not add friction to clean fetches.

## Threat Model Focus

- Prompt injection via web content (primary)
- Hidden/invisible text (CSS tricks: white-on-white, zero font size, off-screen elements)
- Unusual encoding (base64, unicode homoglyphs, HTML entity abuse)
- Structural anomalies in HTML

## Crate Name

`rmor` — confirmed available on crates.io.

## Relevant Crates (Research)

- `rmcp` ^0.16.0 — MCP protocol layer (official Rust SDK from modelcontextprotocol)
- `fast_html2md` ^0.0.48 — HTML to markdown conversion
- `reqwest` ^0.12 — HTTP client
- `tokio` ^1 — async runtime
- `armorlib` — pipeline architecture inspiration (preprocessor + scan module pattern)

## Prior Art

`mcp-server-fetch` (crates.io) — similar fetch-to-markdown tool but no security scanning, no interactive circuit breaker. Confirms the niche is real and unoccupied.

## Status

See [doc/todo.md](doc/todo.md).

## Development Notes

- Use `cargo` (Rust toolchain)
- Target: macOS primary, Linux compatible
- Designed for use with Claude Code CLI in YOLO mode
