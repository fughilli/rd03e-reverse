OUT=/run/hitl/flash-lock/r4.out; : > "$OUT"
timeout 60 hitl-swd load -t gd32e230k8 /run/hitl/flash-lock/rd03e-fw.elf >> "$OUT" 2>&1; echo rc=$? >> "$OUT"
sleep 3
for k in $(seq 1 20); do
  timeout 8 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read16 0x200000c8 8' -c 'exit' >> "$OUT" 2>&1
  sleep 0.5
done
echo DONE >> "$OUT"
