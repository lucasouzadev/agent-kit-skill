# Agent Kit (skill)

Agent Kit is a way of working for AI coding agents, packed into one skill. Once it loads, Claude keeps one goal per session, shows a short plan and waits for your yes before editing, reports every check as PASS, FAIL, BLOCKED or NOT RUN, and follows a flow for each kind of work: idea, document, project, build, fixes, tests, review, performance, security, interface, back-end, audit, device runs, study and launch. After each change it ends with three lines on the cause, the choice it made and the idea worth learning.

## What it runs, stores and sends

This plugin holds one skill, written in Markdown, and nothing else. It has no hooks, no scripts, no MCP servers and no settings. It runs nothing by itself, stores nothing and sends nothing over the network. It never writes its own files into your repository. When it asks Claude to run a command, such as the project's tests, Claude asks you first as usual.

## Full version

The full version adds hooks and scripts that enforce the same track: session context, early compaction, a guard before risky commands, and CI watched in the background. It is installed from the GitHub repository; see its README.

## License

MIT
