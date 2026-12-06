#!/usr/bin/env bash

clipboard::copy() {
	if platform::command_exists pbcopy; then
		pbcopy
	elif platform::command_exists wl-copy; then
		wl-copy
	elif platform::command_exists xclip; then
		xclip -selection clipboard
	elif platform::command_exists xsel; then
		xsel --clipboard --input
	else
		log::error "No clipboard tool found (tried pbcopy, wl-copy, xclip, xsel)"
		return 1
	fi
}
