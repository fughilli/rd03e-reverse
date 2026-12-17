OUT=/run/hitl/flash-lock/final.out; : > "$OUT"
echo "== flash committed stock firmware ==" >> "$OUT"
timeout 60 hitl-swd load -t gd32e230k8 /run/hitl/flash-lock/rd03e-fw.elf >> "$OUT" 2>&1; echo rc=$? >> "$OUT"
sleep 3
echo "== DBG_REPORT (verify distance) ==" >> "$OUT"
for k in 1 2 3 4 5; do
  timeout 8 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read16 0x200000c8 8' -c 'exit' >> "$OUT" 2>&1
  sleep 0.5
done
echo DONE >> "$OUT"
