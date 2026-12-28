# benjys-ponytail

My take on the extremely popular [ponytail project](https://github.com/dietrichgebert/ponytail) thats been going around over the last few months.

> You know him. Long ponytail. Oval glasses. Has been at the company longer than the version control. You show him fifty lines; he looks at them, says nothing, and replaces them with one.

> Ponytail puts him inside your AI agent.

We've all seen it, a simple website with 50k lines of code because a product manager decided to buy a GPT Astra subscription. This is the central idea of ponytail, agents have the capacity to output a huge amount of code, and with that very commonly comes bloat.

I have been really enjoying using this project in my own development, however there were 3 things that I wanted to change about it since it didn't work as well as it could have out of the box for my particular workflow.

## 1. No Dependencies

Given you have git (and therefore bash) and claude code, benjys-ponytail has no dependencies.

I work at a cybersecurity company and we have a strict policy against installing dependencies on our workstations. This is a common practice in the industry, for many reasonable reasons (I wrote my university dissertation on supply chain attacks!). However, this can make it difficult to use some tools, such as NodeJS which ponytail requires.

## 2. Less Opinionated

Ponytail (and really LLM skills in general) are just writeups of opinions. The reason why ponytail is so great is because it's opinions are agreed upon by many developers. However, every company, codebase etc has different opinions on how to do things. benjys-ponytail writes all of ponytails opinions as "reasonable defaults" that can be overridden by a projects/users own configurations (such as in a company codebases `CLAUDE.md`)

For instance (in `skills/ponytail/SKILL.md`):

```diff
  You are a lazy senior developer. The best code is the code never written. ...

+ These are defaults. Where the project's own instructions (AGENTS.md, CLAUDE.md, CONTRIBUTING and the like) say otherwise, follow the project. The Never cut list still holds.
+
  Active for the whole session until the user says "stop ponytail" or "normal mode". ...
```

## 3. Much Leaner Codebase

For a plugin focused on keeping code lean, the ponytail repo is quite bloated, filled with unnecessary marketing and UI features. benjys-ponytail is a much leaner codebase, with only the core functionality of ponytail and no fluff. This makes it easier to understand and modify for your own needs.

What's left is only the skills for writing less code and the tools for checking code against them, plus a band to show and switch the level.
