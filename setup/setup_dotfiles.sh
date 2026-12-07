#!/usr/bin/env bash

# Function to setup my personal dotfiles repo
setup_dotfiles() {
  # install.sh lives inside the repo, so the checkout it runs from is the one to
  # update (DOTFILES_DIR, see helpers.sh); no second copy is cloned.
  if [ ! -d "$DOTFILES_DIR/.git" ] && [ ! -f "$DOTFILES_DIR/.git" ]
  then
    echo "${COLOR_GREEN}-- Cloning dotfiles repo...${COLOR_RESET}"
    git clone git@github.com:wchavarria03/dotfiles.git "$DOTFILES_DIR"
  else
    echo "${COLOR_GREEN}- Updating dotfiles repo...${COLOR_RESET}"
    # Fast-forward only: never merges or rewrites a checkout with local work.
    git -C "$DOTFILES_DIR" pull --ff-only || echo "-- Could not fast-forward $DOTFILES_DIR (local branch or changes); leaving it as is."
  fi
}

setup_dotfiles_clean_up() {
  echo "${COLOR_GREEN}Setup dotfiles clean up - coming feature...${COLOR_RESET}"
}
