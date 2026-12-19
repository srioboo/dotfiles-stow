# shellcheck shell=bash
utils::is_mac()
{
	[[ "$(uname)" = "Darwin" ]]
}

