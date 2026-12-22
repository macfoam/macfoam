# Load OpenFOAM into the current bash or zsh session:  source env.sh
_macfoam=$(cd "$(dirname "${BASH_SOURCE:-$0}")" && pwd)
# Zoltan is not ported yet; ParaView is used as a separate app
source "$_macfoam/OpenFOAM-14/etc/bashrc" ZOLTAN_TYPE=none ParaView_TYPE=none
unset _macfoam
