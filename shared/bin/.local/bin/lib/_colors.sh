#!/usr/bin/env bash
# colors:: - Library for terminal colors and pretty printing
# Use: source lib/_colors.sh
#      colors::init
#      echo -e "${COLORS_RED}Error message${COLORS_NC}"

# ============================================================================
# Color Code Variables
# ============================================================================

# Text modifiers
COLORS_NC=""              # No color (reset)
COLORS_BOLD=""            # Bold text
COLORS_REVERSE=""         # Reverse video
COLORS_UNDERLINE=""       # Underlined text

# Foreground colors
COLORS_RED=""
COLORS_RED_BRIGHT=""
COLORS_GREEN=""
COLORS_ORANGE=""
COLORS_NAVY=""
COLORS_BLUE=""
COLORS_BLUE_BRIGHT=""
COLORS_AQUA=""
COLORS_MAGENTA=""
COLORS_GRAY=""
COLORS_WHITE=""

# Background colors
COLORS_BG_RED=""
COLORS_BG_GREEN=""
COLORS_BG_ORANGE=""
COLORS_BG_NAVY=""
COLORS_BG_BLUE=""
COLORS_BG_AQUA=""
COLORS_BG_MAGENTA=""
COLORS_BG_GRAY=""
COLORS_BG_WHITE=""

# Combined modifiers
COLORS_BOLD_RED=""
COLORS_BOLD_GREEN=""
COLORS_BOLD_ORANGE=""
COLORS_BOLD_MAGENTA=""

# Message type colors
COLORS_WARNING=""         # PREFIX: WARNING:
COLORS_OK=""              # PREFIX: OK:
COLORS_ERROR=""           # PREFIX: ERROR:
COLORS_NOTE=""            # PREFIX: NOTE:

# ============================================================================
# Private Function: Initialize colors based on terminal capability
# ============================================================================

colors::_init_tput() {
	if tput setaf 1 &>/dev/null; then
		# Use tput for better compatibility
		COLORS_NC=$(tput sgr0)
		COLORS_BOLD=$(tput bold)
		COLORS_REVERSE=$(tput smso)
		COLORS_UNDERLINE=$(tput smul)

		COLORS_RED=$(tput setaf 9)
		COLORS_RED_BRIGHT=$(tput setaf 1)
		COLORS_GREEN=$(tput setaf 10)
		COLORS_ORANGE=$(tput setaf 11)
		COLORS_NAVY=$(tput setaf 4)
		COLORS_BLUE=$(tput setaf 12)
		COLORS_BLUE_BRIGHT=$(tput setaf 12)
		COLORS_AQUA=$(tput setaf 14)
		COLORS_MAGENTA=$(tput setaf 13)
		COLORS_GRAY=$(tput setaf 8)
		COLORS_WHITE=$(tput setaf 15)

		COLORS_BG_RED=$(tput setab 9)
		COLORS_BG_GREEN=$(tput setab 10)
		COLORS_BG_ORANGE=$(tput setab 11)
		COLORS_BG_NAVY=$(tput setab 4)
		COLORS_BG_BLUE=$(tput setab 12)
		COLORS_BG_AQUA=$(tput setab 14)
		COLORS_BG_MAGENTA=$(tput setab 13)
		COLORS_BG_GRAY=$(tput setab 8)
		COLORS_BG_WHITE=$(tput setab 15)
	fi
}

colors::_init_ansi() {
	# Fallback to ANSI escape codes
	COLORS_NC='\033[m'
	COLORS_BOLD='\033[0;1m'
	COLORS_REVERSE='\033[0;7m'
	COLORS_UNDERLINE='\033[0;4m'

	COLORS_RED='\033[1;31m'
	COLORS_RED_BRIGHT='\033[1;31m'
	COLORS_GREEN='\033[1;32m'
	COLORS_ORANGE='\033[1;33m'
	COLORS_NAVY='\033[0;34m'
	COLORS_BLUE='\033[1;34m'
	COLORS_BLUE_BRIGHT='\033[1;34m'
	COLORS_AQUA='\033[1;36m'
	COLORS_MAGENTA='\033[1;35m'
	COLORS_GRAY='\033[1;30m'
	COLORS_WHITE='\033[1;37m'

	COLORS_BG_RED='\033[1;41m'
	COLORS_BG_GREEN='\033[1;42m'
	COLORS_BG_ORANGE='\033[1;43m'
	COLORS_BG_NAVY='\033[0;44m'
	COLORS_BG_BLUE='\033[1;44m'
	COLORS_BG_AQUA='\033[1;46m'
	COLORS_BG_MAGENTA='\033[1;45m'
	COLORS_BG_GRAY='\033[1;40m'
	COLORS_BG_WHITE='\033[1;47m'
}

# ============================================================================
# Public Functions
# ============================================================================

# Initialize colors for the terminal
colors::init() {
	colors::_init_tput
	colors::_init_ansi

	# Setup message prefixes
	COLORS_WARNING="${COLORS_BOLD}${COLORS_ORANGE}WARNING:${COLORS_NC}"
	COLORS_OK="${COLORS_GREEN}✓ OK:${COLORS_NC}"
	COLORS_ERROR="${COLORS_BOLD}${COLORS_RED}✗ ERROR:${COLORS_NC}"
	COLORS_NOTE="${COLORS_BOLD}${COLORS_BLUE}ℹ NOTE:${COLORS_NC}"
}

# Print available colors for demonstration
colors::print_all() {
	local x=1
	while [ $x -le 255 ]; do
		local color="$(tput bold; tput setaf "$x")"
		echo "${color}tput setaf $x${COLORS_NC}"
		((x++))
	done
}

# Print color palette
colors::print_palette() {
	echo -en "\n\n${COLORS_NC}"
	echo -e "${COLORS_BOLD}BOLD${COLORS_NC} ${COLORS_REVERSE}REVERSE${COLORS_NC} ${COLORS_UNDERLINE}UNDERLINE${COLORS_NC}"
	echo -e "${COLORS_RED}RED${COLORS_NC} ${COLORS_BG_RED}RED_BG${COLORS_NC}"
	echo -e "${COLORS_GREEN}GREEN${COLORS_NC} ${COLORS_BG_GREEN}GREEN_BG${COLORS_NC}"
	echo -e "${COLORS_ORANGE}ORANGE${COLORS_NC} ${COLORS_BG_ORANGE}ORANGE_BG${COLORS_NC}"
	echo -e "${COLORS_NAVY}NAVY${COLORS_NC} ${COLORS_BLUE}BLUE${COLORS_NC} ${COLORS_AQUA}AQUA${COLORS_NC}"
	echo -e "${COLORS_BG_NAVY}NAVY_BG${COLORS_NC} ${COLORS_BG_BLUE}BLUE_BG${COLORS_NC} ${COLORS_BG_AQUA}AQUA_BG${COLORS_NC}"
	echo -e "${COLORS_MAGENTA}MAGENTA${COLORS_NC} ${COLORS_BG_MAGENTA}MAGENTA_BG${COLORS_NC}"
	echo -e "${COLORS_GRAY}GRAY${COLORS_NC} ${COLORS_WHITE}WHITE${COLORS_NC} ${COLORS_BG_GRAY}GRAY_BG${COLORS_NC} ${COLORS_BG_WHITE}WHITE_BG${COLORS_NC}\n"
}

# Auto-initialize on source (backward compatibility)
colors::init
