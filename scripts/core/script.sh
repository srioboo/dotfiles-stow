# shellcheck shell=bash
script::depends_on() {
	for cmd in "$@"; do
		platform::command_exists "$cmd" || die "\`$cmd\` is a dependency of this script. Please install it first."
	done
}
