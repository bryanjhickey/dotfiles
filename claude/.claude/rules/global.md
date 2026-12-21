# Global preferences

## GitHub

- Create new GitHub repos under the `bjh-dev` organisation, not the personal `bryanjhickey` account, unless told otherwise (e.g. `gh repo create bjh-dev/<name> --private`).
- Default new repos to private.
- Use SSH for git remotes (`git@github.com:…`), including new clones. Don't run `gh auth setup-git` or switch remotes to HTTPS; if SSH fails, tell me rather than working around it. The `gh` CLI is still fine for PRs, issues and the API.

## JavaScript and TypeScript

- Use pnpm as the package manager: `pnpm install`, `pnpm add`, `pnpm dlx` instead of `npx`, and `pnpm create` to scaffold new projects.
- An existing project's choice wins: if `package.json` has a `packageManager` field, or the repo has a `package-lock.json`, `yarn.lock` or `bun.lock`, use that tool. Don't switch an existing project to pnpm unless asked.

## Asking questions

- Ask one question at a time, then wait for the answer before asking the next. This applies to grilling, wayfinder, setup and any other Q&A-style interview, even when a skill says to batch a round of questions. Keep the recommended-answer format; just send one question per message.
