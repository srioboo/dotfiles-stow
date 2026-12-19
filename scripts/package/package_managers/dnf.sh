# shellcheck shell=bash
dnf::install() {
	sudo dnf -y install "$@"
}
