# Contributing

**Contributor:** ai-engineering-lab

When committing to this GitHub repository, use **ai-engineering-lab** as the commit author (contributor).

## Git configuration for this repo

Set the author for commits in this repository:

```bash
# From the project root
git config user.name "ai-engineering-lab"
git config user.email "ai-engineering-lab@users.noreply.github.com"
```

Or use your team’s preferred email for ai-engineering-lab if different.

To set globally (all repos on this machine):

```bash
git config --global user.name "ai-engineering-lab"
git config --global user.email "ai-engineering-lab@users.noreply.github.com"
```

## Verify

After committing:

```bash
git log -1 --format="%an <%ae>"
```

This should show **ai-engineering-lab** as the author.
