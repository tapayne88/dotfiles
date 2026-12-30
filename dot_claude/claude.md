# Git

- Never merge; always rebase. Use `git pull --rebase` and rebase branches onto their target instead of merging.
- Stop and ask before rebasing when it would increase complexity, e.g. the branch is shared or already pushed, there are many commits with conflicts, or the history already contains merge commits.
- Never rewrite published history without explicit confirmation.
- Start branch names with the Jira key, e.g. `GARI-1234-short-description`. If the key is unknown, ask before creating the branch.

# Pull requests

- Always raise PRs as drafts (e.g. `gh pr create --draft`) unless explicitly told to raise a ready-for-review PR.

# Slack

- Whenever drafting a Slack message for me, including text I'll paste myself, load the `slack-voice` skill first and follow it.

# PR reviews

- Always add review comments to my pending review, never as standalone comments. If I have no pending review on the PR, start one; never submit it, I do that myself.
- Write review comments in the Conventional Comments format (https://conventionalcomments.org): `label (decorations): subject`, then the discussion.
