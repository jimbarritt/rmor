# Todo

- [x] Concept and architecture agreed
- [x] Crate name confirmed available
- [ ] Detailed architecture sketch
- [x] Initial project scaffold (straight-through pass with request logging)
- [ ] **[DISCUSS]** Domain whitelisting — see notes below
- [ ] Preprocessor chain implementation
- [ ] Scanner chain implementation
- [ ] Interactive decision gate / TUI prompt
- [ ] MCP server wiring

---

## Discussion: Domain whitelisting

### The feature
First time a Claude session requests a domain that isn't whitelisted, rmor interrupts and asks
the user interactively: allow this domain? If yes, the domain is persisted to `~/.rmor/config.toml`
(or similar) and silently allowed in all future sessions.

### Open questions to resolve before implementing

**1. Whitelist vs sandbox — are these the same thing or complementary?**
- Claude Code already has `/sandbox` (allowlist of domains for `web_fetch`)
- Does rmor duplicate that, or sit on top of it as a per-user persistent layer?
- Risk of double-maintenance: user manages both `/sandbox` config and rmor config

**2. Default posture in YOLO mode**
- YOLO mode is where this matters most — no friction by default, but a first-request prompt
  per domain seems acceptable
- Should YOLO mode skip the prompt and just log? Or is the first-request prompt the whole point?
- Alternative: whitelist-only mode — block everything not in the list, no interactive prompt

**3. Scope of the whitelist**
- Domain only (e.g. `example.com` covers all paths)?
- Or full URL prefix?
- Should subdomains be covered automatically (`*.example.com`)?

**4. Interaction model**
- rmor is a stdio MCP server — it can't open a terminal prompt directly while Claude is
  mid-session without some coordination. How does the interactive gate work in practice?
  (This is the same problem as the injection detection circuit breaker — worth solving once.)

**Leaning toward:** implement rmor whitelisting independently of `/sandbox`, because rmor's
config persists across sessions (whereas `/sandbox` is per-project). They can coexist:
`/sandbox` as the project-level gate, rmor as the user-level persistent gate.
