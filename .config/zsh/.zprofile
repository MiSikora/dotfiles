#!/usr/bin/env zsh

# Dotfiles profile
unset DOTFILES_PROFILE HOMEBREW_DOTFILES_PROFILE

if [[ -r "$XDG_CONFIG_HOME/profile" ]]; then
  DOTFILES_PROFILE="$(<"$XDG_CONFIG_HOME/profile")"

  case "$DOTFILES_PROFILE" in
  home|work)
    export DOTFILES_PROFILE
    export HOMEBREW_DOTFILES_PROFILE="$DOTFILES_PROFILE"
    ;;
  *)
    print -u2 "Invalid DOTFILES_PROFILE=$DOTFILES_PROFILE. Expected 'home' or 'work'."
    unset DOTFILES_PROFILE
    ;;
  esac
fi

# Private environment
set -a
[[ -r "$XDG_CONFIG_HOME/secret/common.env" ]] && source "$XDG_CONFIG_HOME/secret/common.env"
[[ -n "$DOTFILES_PROFILE" && -r "$XDG_CONFIG_HOME/secret/$DOTFILES_PROFILE.env" ]] && source "$XDG_CONFIG_HOME/secret/$DOTFILES_PROFILE.env"
set +a

# Homebrew (Apple silicon prefix first, then Intel)
for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -x "$brew_bin" ]] && { evalcache "$brew_bin" shellenv; break }
done
unset brew_bin

# Homebrew config
export HOMEBREW_BUNDLE_FILE_GLOBAL="$XDG_CONFIG_HOME/homebrew/brewfile"

# Git config
export GIT_CONFIG_GLOBAL="$XDG_CONFIG_HOME/git/config"

# GnuPG config
export GNUPGHOME="$XDG_CONFIG_HOME/gnupg"

# Dotfiles git
export DOTFILES_GIT="$HOME/projects/dotfiles.git"

# Android SDK
[[ -d "$HOME/Library/Android/sdk" ]] && export ANDROID_HOME="$HOME/Library/Android/sdk"

# Preferred tools (user bin first: path_helper moved it to the end; mise runtimes beat Homebrew's)
typeset -U path PATH
path=(
  "$XDG_LOCAL_HOME/bin"
  "$XDG_DATA_HOME/mise/shims"
  "$HOMEBREW_PREFIX/opt/sqlite/bin"
  "$HOMEBREW_PREFIX/opt/curl/bin"
  "$HOMEBREW_PREFIX/opt/rustup/bin"
  $path
)
[[ "$DOTFILES_PROFILE" == work ]] && path=("$XDG_LOCAL_HOME/bin/work" $path)

# Java defaults (JDK bundle paths are predictable; `jdk` switches versions by hand)
if [[ -n "${DOTFILES_JAVA_VERSION:-}" ]]; then
  java_home="/Library/Java/JavaVirtualMachines/zulu-$DOTFILES_JAVA_VERSION.jdk/Contents/Home"
  graalvm_home="/Library/Java/JavaVirtualMachines/graalvm-jdk-$DOTFILES_JAVA_VERSION/Contents/Home"
  [[ -d "$java_home" ]] && export JAVA_HOME="$java_home"
  [[ -d "$graalvm_home" ]] && export GRAALVM_HOME="$graalvm_home"
  unset java_home graalvm_home
fi
