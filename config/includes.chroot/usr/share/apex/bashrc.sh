# Apex additions for interactive bash (sourced from /etc/bash.bashrc).

# Coding agents in the current folder (snapshotted, so `apex-agent undo` can revert a session).
alias a='apex-agent'              # your default agent (apex-agent default NAME)
alias c='apex-agent claude'
alias cx='apex-agent codex'
alias gem='apex-agent gemini'
alias oc='apex-agent opencode'
alias ask='apex-ask'              # ask "how do I undo a git rebase"

# Per-project tool versions (.tool-versions, mise.toml) switch as you cd.
if command -v mise >/dev/null 2>&1; then eval "$(mise activate bash)"; fi
