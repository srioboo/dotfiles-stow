# shellcheck shell=bash
source "$DOTFILES/scripts/core/platform.sh"

DUMPS_DIR="$DOTFILES/scripts/package/dumps"

if platform::is_macos; then
	HOMEBREW_DUMP_FILE_PATH="$DOTFILES/macos/homebrew/Brewfile"
elif platform::is_linux; then
	HOMEBREW_DUMP_FILE_PATH="$DUMPS_DIR/linux-Brewfile"
fi

APT_DUMP_FILE_PATH="$DUMPS_DIR/apt-packages.txt"
CODE_DUMP_FILE_PATH="$DUMPS_DIR/code-extensions.txt"
NPM_DUMP_FILE_PATH="$DUMPS_DIR/npm-global_modules.txt"
PACMAN_DUMP_FILE_PATH="$DUMPS_DIR/pacman-packages.txt"
PYTHON_DUMP_FILE_PATH="$DUMPS_DIR/python-requirements.txt"
SNAP_DUMP_FILE_PATH="$DUMPS_DIR/snap-packages.txt"
VOLTA_DUMP_FILE_PATH="$DUMPS_DIR/volta-dependencies.txt"
WINGET_DUMP_FILE_PATH="$DUMPS_DIR/winget.output"

package::brew_dump() {
	if platform::is_macos; then
		mkdir -p "$DOTFILES/macos/homebrew"
	else
		mkdir -p "$DUMPS_DIR"
	fi

	brew bundle dump --file="$HOMEBREW_DUMP_FILE_PATH" --force
	brew bundle --file="$HOMEBREW_DUMP_FILE_PATH" --force cleanup
}

package::brew_import() {
	if [ -f "$HOMEBREW_DUMP_FILE_PATH" ]; then
		brew bundle install --file="$HOMEBREW_DUMP_FILE_PATH"
	fi
}

package::apt_dump() {
	mkdir -p "$DUMPS_DIR"

	apt-mark showmanual >"$APT_DUMP_FILE_PATH"
}

package::apt_import() {
	if [ -f "$APT_DUMP_FILE_PATH" ]; then
		xargs sudo apt-get install -y <"$APT_DUMP_FILE_PATH"
	fi
}

package::code_dump() {
	mkdir -p "$DUMPS_DIR"

	code --list-extensions >"$CODE_DUMP_FILE_PATH"
}

package::code_import() {
	xargs -I_ code --install-extension _ --force <"$CODE_DUMP_FILE_PATH"
}

package::snap_dump() {
	mkdir -p "$DUMPS_DIR"

	snap list | tail -n +2 | awk '{ print $1 }' >"$SNAP_DUMP_FILE_PATH"
}

package::snap_import() {
	if [ -f "$SNAP_DUMP_FILE_PATH" ]; then
		xargs -I_ sudo snap install "_" <"$SNAP_DUMP_FILE_PATH"
	fi
}

package::python_dump() {
	mkdir -p "$DUMPS_DIR"

	pip3 freeze >"$PYTHON_DUMP_FILE_PATH"
}

package::python_import() {
	if [ -f "$PYTHON_DUMP_FILE_PATH" ]; then
		pip3 install -r "$PYTHON_DUMP_FILE_PATH"
	fi
}

package::npm_dump() {
	mkdir -p "$DUMPS_DIR"

	local module
	for module in "${HOMEBREW_PREFIX:-/usr/local}/lib/node_modules"/*; do
		[[ -e $module && $(basename "$module") != *npm* ]] && basename "$module"
	done >"$NPM_DUMP_FILE_PATH"
}

package::npm_import() {
	if [ -f "$NPM_DUMP_FILE_PATH" ]; then
		xargs -I_ npm install -g "_" <"$NPM_DUMP_FILE_PATH"
	fi
}

package::volta_dump() {
	mkdir -p "$DUMPS_DIR"

	volta list all --format plain | awk '{print $2}' >"$VOLTA_DUMP_FILE_PATH"
}

package::volta_import() {
	if [ -f "$VOLTA_DUMP_FILE_PATH" ]; then
		xargs -I_ volta install "_" <"$VOLTA_DUMP_FILE_PATH"
	fi
}

package::winget_dump() {
	mkdir -p "$DUMPS_DIR"

	winget.exe export -o "$WINGET_DUMP_FILE_PATH" >/dev/null 2>&1
}

package::winget_import() {
	winget.exe import -i "$WINGET_DUMP_FILE_PATH"
}
package::pacman_dump() {
	mkdir -p "$DUMPS_DIR"

	pacman -Qm | awk '{print $1}' >"$PACMAN_DUMP_FILE_PATH"
}

package::pacman_import() {
	if [ -f "$PACMAN_DUMP_FILE_PATH" ]; then
		yay -s "$(cat "$PACMAN_DUMP_FILE_PATH")"
	fi
}
