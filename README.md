# benjys-ponytail

My take on the extremely popular [ponytail project](https://github.com/dietrichgebert/ponytail) thats been going around over the last few months, which drastically reduces the amount of code LLMs output, and reduce the number of tokens they use.

> You know him. Long ponytail. Oval glasses. Has been at the company longer than the version control. You show him fifty lines; he looks at them, says nothing, and replaces them with one.

> Ponytail puts him inside your AI agent.

We've all seen it, a simple website with 50k lines of code because a product manager decided to buy a GPT Astra subscription. This is the central idea of ponytail, agents have the capacity to output a huge amount of code, and with that very commonly comes bloat.

I have been really enjoying using this project in my own development, however there were 3 things that I wanted to change about it since it didn't work as well as it could have out of the box for my particular workflow.

### 1. No Dependencies

Given you have git (and therefore bash) and claude code, benjys-ponytail has no dependencies.

I work at a cybersecurity company and we have a strict policy against installing dependencies on our workstations. This is a common practice in the industry, for many reasonable reasons (I wrote my university dissertation on supply chain attacks!). However, this can make it difficult to use some tools, such as NodeJS which ponytail requires.

### 2. Less Opinionated

Ponytail (and really LLM skills in general) are just writeups of opinions. The reason why ponytail is so great is because it's opinions are agreed upon by many developers. However, every company, codebase etc has different opinions on how to do things. benjys-ponytail writes all of ponytails opinions as "reasonable defaults" that can be overridden by a projects/users own configurations (such as in a company codebases `CLAUDE.md`)

For instance (in [`plugin/skills/ponytail/SKILL.md`](plugin/skills/ponytail/SKILL.md)):

```diff
  You are a lazy senior developer. The best code is the code never written. ...

+ These are defaults. Where the project's own instructions (AGENTS.md, CLAUDE.md, CONTRIBUTING and the like) say otherwise, follow the project. The Never cut list still holds.
+
  Active for the whole session until the user says "stop ponytail" or "normal mode". ...
```

### 3. Much Leaner Codebase

For a plugin focused on keeping code lean, the ponytail repo is quite bloated, filled with unnecessary marketing and UI features. benjys-ponytail is a much leaner codebase, with only the core functionality of ponytail and no fluff. This makes it easier to understand and modify for your own needs.

What's left is only the skills for writing less code and the tools for checking code against them, plus a band to show and switch the level.

## Installation

All you need is Claude Code and bash (on Windows, Git Bash comes with git).

If you have the original ponytail installed, remove it first, since both use the same files to store the level:

```
/plugin uninstall ponytail@ponytail
```

Then inside Claude Code run:

```
/plugin marketplace add BenjyRead/benjys-ponytail
/plugin install benjys-ponytail@benjys-ponytail
```

Then restart Claude Code. You should see `● full` in the band above the prompt.

## Usage (Features)

Ponytail is on by default in every session at the `full` level. To switch levels:

| Command | What it does |
|---|---|
| `/ponytail lite` | Builds what you asked for, and names a smaller option in one line |
| `/ponytail full` | Writes the smallest complete change (the default) |
| `/ponytail ultra` | Also questions the request and pushes back before building |
| `/ponytail off` | Turns it off; you can also just say "stop ponytail" or "normal mode" |
| `/ponytail default <level>` | Sets the level new sessions start at |
| `/ponytail band` | Hides or shows the band |

You can also click the above-chat UI band to cycle through the levels.

There are also a few one-off skills:

- `/ponytail-review`: reviews a diff for bugs, security issues and bloat
- `/ponytail-audit`: the same, but for the whole repo
- `/ponytail-debt`: lists every `shortcut:` comment ponytail left behind
- `/ponytail-help`: a quick reference card

To turn ponytail off for a single project, add this to that project's `.claude/settings.json`:

```json
{ "env": { "PONYTAIL_DEFAULT_MODE": "off" } }
```

## How it works

Read [`plugin/skills/ponytail/SKILL.md`](plugin/skills/ponytail/SKILL.md), its a short read and thats literally the instructions I'm giving to the AI agent. Essentially its just a rigourous set of checks to encourage the LLM to write less code. These instructions are automatically propagated to every subagent aswell (`plugin/hooks/subagent.sh`, `ponytail-hooks.json`).

## FAQ

**Does it need a config file?**
No. An optional `~/.config/ponytail/default` file (one word, e.g. `lite`, or set it with `/ponytail default <level>`) or the `PONYTAIL_DEFAULT_MODE` env var can set the default level, but nothing is required.

**Why does it write `shortcut:` comments?**
They mark a deliberate shortcut and when to revisit it, and `/ponytail-debt` collects them into a ledger. Want another word, or none? Say so in your project's `CLAUDE.md` or `AGENTS.md`, then run `/ponytail-debt <your word>`.


