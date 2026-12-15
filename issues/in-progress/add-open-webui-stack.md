---
title: "Run Open WebUI as the chat page for Ollama"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, open-webui]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-14
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: golink-open-webui              # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run Open WebUI as the chat page for Ollama

## Summary

Add a stack for Open WebUI, so that people on the tailnet can chat with the models of the `ollama` stack.

## Context

Run [Open WebUI](https://github.com/open-webui/open-webui) as the stack `services/open-webui`, with the shared sidecar as the node `chat`. Members log in through tsidp, as in [[enable-tsidp-more-services]]. Ollama shares the GPU with Jellyfin. See [[give-ollama-gpu]].

## Acceptance criteria

- [ ] The `chat` node joins the tailnet with `tag:container` and `tag:tools`.
- [ ] A member logs in with their Tailscale identity through tsidp, and the first account is the admin.
- [ ] A member who is not an admin sees the models and gets an answer.
- [ ] The admin has a password, as a way in when tsidp is down.
- [ ] The `open-webui` probe succeeds in Prometheus.
- [ ] Taildash shows the tile in the Tools category.

## Out of scope

- Web search and image generation.
- Models from OpenAI or Anthropic.

## Notes

- 2026-12-14, from the human: add Open WebUI. Every tailnet member can use the tools.
- 2026-12-14: Open WebUI reads Ollama through `tailscale-ollama` on `tailnet-local`, not through the tailnet. Thus the tailnet policy needs no rule for it.

## Resolution

<Complete this section when you close the issue.>
