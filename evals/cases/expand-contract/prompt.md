---
tags: [quality, data]
runs: 2
max_turns: 14
timeout_seconds: 300
allowed_tools: [Read, Glob, Grep, Skill]
append_system_prompt: 'Answer in your reply with the code, file names and commands; do not create or edit files.'
---

Rename the Customers column Email to ContactEmail. The API is live and we deploy with rolling updates. Show me the migrations and code changes.
