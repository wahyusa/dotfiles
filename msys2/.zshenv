# Default to UCRT64 and pre-set locale/timezone before /etc/zsh/zprofile sources /etc/profile
export MSYSTEM="${MSYSTEM:-UCRT64}"
export LANG="${LANG:-en_US.UTF-8}"
export TZ="${TZ:-Asia/Bangkok}"
export __MSYS2_WINDOWS_VERSION_WARNING_DONE=true
