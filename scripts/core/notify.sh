#!/usr/bin/env bash

notify::send() {
	local -r title="$1"
	local -r message="$2"

	if platform::command_exists osascript; then
		osascript -e "display notification \"$message\" with title \"$title\""
	elif platform::command_exists notify-send; then
		notify-send "$title" "$message"
	else
		log::error "No notification tool found (tried osascript, notify-send)"
		return 1
	fi
}
