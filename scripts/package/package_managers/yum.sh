# shellcheck shell=bash
yum::install() {
	yes | sudo yum install "$@"
}
