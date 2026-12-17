OUT=/run/hitl/flash-lock/r1.out; : > "$OUT"
echo "== flash vendor ==" >> "$OUT"
timeout 60 hitl-swd load -t gd32e230k8 --format bin --base-address 0x08000000 /run/hitl/flash-lock/vendor.bin >> "$OUT" 2>&1; echo rc=$? >> "$OUT"
sleep 3
echo "== literal pool (pointers) ==" >> "$OUT"
for a in 0x08002070 0x08002440 0x080025d0 0x080027f0 0x08002860 0x080028e0 0x08002940; do
  timeout 10 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c "read32 $a 16" -c 'exit' >> "$OUT" 2>&1
done
echo DONE >> "$OUT"
