OUT=/run/hitl/flash-lock/r2.out; : > "$OUT"
for k in 1 2 3 4 5 6; do
  echo "== frame snapshot $k @0x200013a4 ==" >> "$OUT"
  timeout 10 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read8 0x200013a4 200' -c 'exit' >> "$OUT" 2>&1
  sleep 1
done
echo DONE >> "$OUT"
