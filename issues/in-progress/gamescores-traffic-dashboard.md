---
title: "Show GameScores page views, requests and the crawler maze"
state: in-progress     # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small          # small | medium | large | x-large
tags: [bug, grafana, gamescores] # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-07
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: gamescores-traffic # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Show GameScores page views, requests and the crawler maze

## Summary

Fix the GameScores counter panels so that a restart does not make them 0, and show page views, total requests and the crawler maze.

## Context

The GameScores dashboard showed 0 page views, rooms created, joins and replays. Its counter panels subtracted the value at the start of the range, and a restart sets the counters to 0, so each deploy made the result negative and the panels clamped it to 0. GameScores already exports page views (`gamescores_page_game_views_total`, `gamescores_page_scorecard_views_total`), HTTP requests (`http_server_request_duration_seconds_count`) and the crawler maze under `/library` (`gamescores_crawler_maze_requests_total{result}`), but the dashboard did not show requests or the maze.

## Acceptance criteria

- [ ] Rooms created, joins, replays and page views show counts after a GameScores restart.
- [ ] A Traffic row shows page views, requests, the crawler maze (served and refused), rate-limited requests and the busiest routes.
- [ ] The human knows which crawlers reach the maze, or decides that counts are enough.

## Out of scope

- Changes to the GameScores application. They belong in the GameScores repo.

## Notes

- 2026-12-07, from the human: page views do not show on the dashboards. Track page views, total requests, and the crawlers that the crawler maze under `/library` traps.
- 2026-12-07: GameScores had started 5 hours before. The game page views counter was 126, down from 9384 a day earlier, so the old panels showed 0. `increase()` handles a reset; it misses only the first count of a series that first appears after a restart.
- 2026-12-07: In the last 24 hours: 116k requests without health checks and scrapes, 23k maze pages served, 56 refused with 429, and 251 page views. `/game/{id}/rules` had 89k requests, so most crawler traffic is outside the maze.
- 2026-12-07: Q1: which crawlers reach the maze? The metrics have only `result`, and the logs have no user agent. GameScores would have to log the user agent of maze requests, or count them with a label for a fixed list of crawler names. Not started.

## Resolution

<Complete this section when you close the issue.
- Completed: tell what was done. Link to the changelog version and the decision records, for example `[[0.0.5]]`.
- Abandoned: tell why the work stopped. Link to the issue or decision that replaces it, if one exists.>
