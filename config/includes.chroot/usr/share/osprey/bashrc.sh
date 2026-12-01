# Osprey additions for interactive bash (sourced from /etc/bash.bashrc).

# Coding agents in the current folder (snapshotted, so `osprey-agent undo` can revert a session).
alias a='osprey-agent'              # your default agent (osprey-agent default NAME)
alias c='osprey-agent claude'
alias cx='osprey-agent codex'
alias gem='osprey-agent gemini'
alias oc='osprey-agent opencode'
alias ask='osprey-ask'              # ask "how do I undo a git rebase"

# Per-project tool versions (.tool-versions, mise.toml) switch as you cd.
if command -v mise >/dev/null 2>&1; then eval "$(mise activate bash)"; fi
