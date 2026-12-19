#!/usr/bin/env bash

if ! ${DOT_MAIN_SOURCED:-false}; then
		for file in $DOTFILES/scripts/core/{documentation,git,log,platform,output,clipboard,notify,script,table}.sh; do
			# shellcheck source=/dev/null # path built from a brace list; each lib is checked on its own
			source "$file"
		done
		unset file

	readonly DOT_MAIN_SOURCED=true
fi
