# Opal additions for interactive bash (sourced from /etc/bash.bashrc).

# Coding agents in the current folder (snapshotted, so `opal-agent undo` can revert a session).
alias a='opal-agent'              # your default agent (opal-agent default NAME)
alias c='opal-agent claude'
alias cx='opal-agent codex'
alias gem='opal-agent gemini'
alias oc='opal-agent opencode'
alias ask='opal-ask'              # ask "how do I undo a git rebase"

# Per-project tool versions (.tool-versions, mise.toml) switch as you cd.
if command -v mise >/dev/null 2>&1; then eval "$(mise activate bash)"; fi
