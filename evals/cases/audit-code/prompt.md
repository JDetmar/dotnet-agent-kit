---
tags: [quality, audit]
runs: 2
max_turns: 16
timeout_seconds: 300
allowed_tools: [Read, Glob, Grep, Skill]
append_system_prompt: 'Answer in your reply with the code, file names and commands; do not create or edit files.'
---

This service passes its tests but misbehaves under load. Audit the code and tell me what is wrong.
