Read `README.md` before doing anything else. It documents the project's purpose, setup, and commands.

## Project Overview

This is a personal toolkit for working with AI agents like Claude Code. The project uses Bun as the runtime and package manager. It contains skills following the [Agent Skills](https://agentskills.io/) specification and reusable documentation for agent workflows.

## Commands

- `bun check-types`: Run TypeScript type checking.
- `bun prettier --write <path>`: Format a file.

## Architecture

### Project Structure

This is a monorepo. Each plugin lives under `plugins/` as its own subdirectory. To see all plugins and their descriptions, read `.claude-plugin/marketplace.json`.

- **TypeScript Config**: `tsconfig.json` at root validates the entire project
- **Plugins**: Individual plugins under `plugins/`, each with a `.claude-plugin/plugin.json`, `skills/`, and optionally `commands/`

When asked to edit a skill in this repository, always edit the skill under `plugins/<plugin-name>/skills/` here—not an installed copy in an agent's own plugin or skills directory.

### Interactive Command Workflow

Some skills need to hand control to the user in a separate window and block until they're done, such as opening Neovim to edit a file. That building block is `ls-editor:editor`'s `run-command.sh`, which opens the given command in a new tab and waits for it to close. `ls-editor:interactive-edit` builds on it. `ls-editor:interactive-review` instead opens Hunk and returns immediately; decisions from the [`hunk-verdict`](https://github.com/LandonSchropp/hunk-verdict) extension arrive through the plugin's `hunk-verdict` hook.

### Editor Library

The scripts and Bash hooks in `ls-editor` control the user's editor through the functions in `plugins/ls-editor/skills/editor/lib/editor.sh`. The editor is currently herdr, with Sheprd on top of it. Put every herdr or Sheprd call the scripts need in that file. It lives inside the `editor` skill because that skill is uploaded to claude.ai without the rest of the plugin.

Supporting another editor also means changing what can't source the library. Run `rg -i 'herdr|sheprd' plugins` to find all of it.

- **The commit hook:** `require-review.rb` reads herdr's environment variables itself. It allows every commit without a review when `HERDR_ENV` isn't set.
- **Other plugins:** Hooks and monitors in `ls-git` and `ls-agent` can't reach another plugin's files, so they use herdr's variables and the user's own `herdr-*` commands.
- **Skill instructions:** Some skills tell the agent to run herdr's commands or describe its interface.

## Claude.ai Skills

Some skills here are also uploaded to claude.ai for Claude Duet. After merging into main and before closing the workspace, invoke the `ls-agent-toolkit:sync-claude-skills` skill with the pre-merge commit SHA.

## Documentation

- **Never use real examples in documentation.** Real file names, project names, and note titles pulled from the vault or from actual repositories go stale as soon as the underlying content changes, and then the documentation is wrong. Use generic placeholders such as `<Project Name>` instead.

## Code Quality

- Prettier configuration with import sorting and JSDoc plugins
- TypeScript strict mode enabled
- Consistent file naming: kebab-case for files, camelCase for exports
- **Always run `bun check-types` after updating any TypeScript file**
- **Never write test files for Bash scripts** (e.g. `*.test.sh`). Verify Bash scripts manually instead.
