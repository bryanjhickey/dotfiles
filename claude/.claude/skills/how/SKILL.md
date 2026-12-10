---
name: how
description: "Use for \"how does X work\", code walkthroughs before changing something, and placement / ownership / layering questions (\"where should this live\", \"which package owns this\", \"is this the right layer\"). Explains subsystem architecture, runtime flow, onboarding mental models. Use why for motivation."
disable-model-invocation: true
---

<!-- Adapted for Claude Code from pstack by Lauren Tan (MIT, see LICENSE):
     https://github.com/cursor/plugins/tree/main/pstack/skills/how -->

# How

Explore the codebase to answer "how does X work?" questions.

If the scope is ambiguous, state your interpretation and explore. The user can redirect.

## 1. Explain

If you're in a git repo, first record `git status --porcelain --ignored; git diff HEAD | shasum` (the hash catches edits to files that were already modified).

Spawn one `general-purpose` subagent that explores and explains in one pass. Give it the user's question and this brief:

> You are writing an architectural explanation for a senior engineer. Explore the codebase and write an explanation that a senior engineer unfamiliar with this area could read and walk away with a solid mental model. They should understand the architecture well enough to start working in it confidently. You have read-only access to the codebase: do not edit, create or delete files.

When it returns, run the same command again and compare. If the output differs, tell the user which files changed before presenting anything.

## 2. Present

Present the subagent's output. Light edits for clarity or context from the conversation are fine. Do not substantially rewrite it.
