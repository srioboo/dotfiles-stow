#!/usr/bin/env bash

if ! ${DOT_MAIN_SOURCED:-false}; then
		for file in $DOTFILES/scripts/core/{documentation,git,log,platform,output,clipboard,notify,script,table}.sh; do
			source "$file"
		done
		unset file

	readonly DOT_MAIN_SOURCED=true
fi
