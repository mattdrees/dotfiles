# These are functions sourced into my .zshrc and so are globally available as convenience tools

# Worktree navigation functions
# Jump to the equivalent location in the second worktree
function second() {
  local current_dir="${PWD}"

  # Check if we're not already in a worktree
  if [[ "$current_dir" == */Projects/worktrees/* ]]; then
    echo "Already in a worktree"
    return 1
  fi

  # Extract project and relative path
  if [[ "$current_dir" == */Projects/* ]]; then
    # Remove everything up to and including /Projects/
    local after_projects="${current_dir#*/Projects/}"
    # Extract project name (first directory component)
    local project="${after_projects%%/*}"
    # Extract relative path (everything after project name)
    local relative_path="${after_projects#${project}}"

    cd ~/Projects/worktrees/"${project}"/second"${relative_path}"
  else
    echo "Not in a Projects directory"
    return 1
  fi
}

# Jump back to the equivalent location in the main worktree
function first() {
  local current_dir="${PWD}"

  # Check if we're in a second worktree
  if [[ "$current_dir" != */Projects/worktrees/*/second* ]]; then
    echo "Not in a second worktree"
    return 1
  fi

  # Extract project and relative path
  # Remove everything up to /worktrees/
  local after_worktrees="${current_dir#*/Projects/worktrees/}"
  # Extract project name
  local project="${after_worktrees%%/*}"
  # Remove project and /second
  local after_project="${after_worktrees#${project}/second}"

  cd ~/Projects/"${project}""${after_project}"
}

# Switch to claude user while preserving current directory
function sclaude() {
  # Capture current directory and translate path
  local current_dir="$PWD"
  local claude_dir="${current_dir/#\/Users\/matt.drees//Users/claude}"

  # Write translated path to file in claude's home (create as claude user to avoid ownership/xattr issues)
  sudo -u claude sh -c "echo '$claude_dir' > /Users/claude/.sclaude-cwd"

  # Switch to claude user
  sudo -u claude -i
}

[[ ! -f ~/Projects/claude-boundary/fixperms.zsh ]] || source ~/Projects/claude-boundary/fixperms.zsh
