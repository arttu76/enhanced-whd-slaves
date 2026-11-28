# Read by ../tools/build. The slave includes the converted PC pictures.
# Stop with a clear message when they are missing.
game_check() {
  local f
  for f in Title LosAngeles Alfa; do
    [ -f "art/$f.p32" ] || die "no 688/art/$f.p32. Convert the PC pictures first (688/README.md, \"Convert the PC pictures\")."
  done
}
