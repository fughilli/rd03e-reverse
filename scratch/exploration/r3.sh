OUT=/run/hitl/flash-lock/r3.out; : > "$OUT"
echo "== flash ours ==" >> "$OUT"
timeout 60 hitl-swd load -t gd32e230k8 /run/hitl/flash-lock/rd03e-fw.elf >> "$OUT" 2>&1; echo rc=$? >> "$OUT"
sleep 3
for k in $(seq 1 12); do
  echo "== DBG_REPORT [type val bin tick] @0x200000c8 ==" >> "$OUT"
  timeout 8 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read16 0x200000c8 8' -c 'exit' >> "$OUT" 2>&1
  sleep 1
done
echo DONE >> "$OUT"
