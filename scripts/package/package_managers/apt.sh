# shellcheck shell=bash
apt::install() {
	sudo apt-get -y install "$@"
}
