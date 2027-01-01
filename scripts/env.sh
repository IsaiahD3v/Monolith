# Source this for the Blood and Swift tools in the cloud session where Monolith was started.
# On a Mac, install Blood from https://blood-lang.org and Swift with Xcode instead.
_T=/tmp/claude-0/s/990537267602/scratchpad
if [ -d "$_T/blood/toolchain/bin" ]; then export PATH="$_T/blood/toolchain/bin:$PATH"; export BLOOD_TOOLCHAIN=local; fi
if [ -d "$_T/swift/usr/bin" ]; then export PATH="$PATH:$_T/swift/usr/bin"; fi
unset _T
