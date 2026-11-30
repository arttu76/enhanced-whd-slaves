# Read by ../tools/build. The slave includes data of the DOS version of the game.
# Stop with a clear message when it is missing.
game_check() {
  local f
  for f in earth.bin ksc.bin vand.bin pc.i; do
    [ -f "pc/$f" ] || die "no shuttle/pc/$f. Run shuttle/tools/pcdata.py first (shuttle/README.md, \"What the builder must supply\")."
  done
}
