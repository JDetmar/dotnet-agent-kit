---
tags: [quality, architecture]
runs: 2
max_turns: 14
timeout_seconds: 300
allowed_tools: [Read, Glob, Grep, Skill]
append_system_prompt: 'Answer in your reply with the code, file names and commands; do not create or edit files.'
---

Add an endpoint that cancels an order. A shipped order can't be cancelled.
