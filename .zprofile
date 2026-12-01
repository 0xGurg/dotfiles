# ============================================================================
# LOGIN SHELL STARTUP
# ============================================================================
# This file runs once per login shell (new terminal window/tab),
# NOT on every subshell or script invocation.

# System info display (only in interactive login shells)
if [[ -o interactive ]] && command -v fastfetch &> /dev/null; then
  fastfetch
fi

# Hyprland/aquamarine on Intel: avoid Y_TILED_CCS scanout modifier page-flip stalls
if [[ "$(uname -s)" == "Linux" ]]; then
  export AQ_NO_MODIFIERS=1
fi
