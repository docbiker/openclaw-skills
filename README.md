# OpenClaw Skills — docbiker

Public OpenClaw skills maintained by Doc/Sidecar.

## Skills

### security-web-data-review

Reviews and hardens three web/data security controls:

- Supabase/Postgres Row Level Security (RLS)
- CORS allowlists for owned domains
- HTTP security headers

The skill is read-only first. RLS changes require explicit SQL diff/approval before applying.

## Install

Copy the desired folder under your OpenClaw agent workspace:

```bash
cp -a skills/security-web-data-review ~/.openclaw/agents/<agent>/workspace/skills/
```

Then restart/reload OpenClaw if needed.
