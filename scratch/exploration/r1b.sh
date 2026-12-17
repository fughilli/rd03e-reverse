OUT=/run/hitl/flash-lock/r1b.out; : > "$OUT"
echo "== filter coeffs @0x200012d4 (DAT_08002078) ==" >> "$OUT"
timeout 10 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read32 0x200012d4 80' -c 'exit' >> "$OUT" 2>&1
echo "== mode+fields @0x20001070 ==" >> "$OUT"
timeout 10 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read8 0x20001070 16' -c 'exit' >> "$OUT" 2>&1
for k in 1 2 3 4 5 6 7 8; do
  echo "== struct +0x6a/+0x6c @0x20001068 sample $k ==" >> "$OUT"
  timeout 8 hitl-swd commander -u ECD6FE919F95A523 -O connect_mode=attach -c 'read8 0x20001068 10' -c 'exit' >> "$OUT" 2>&1
done
echo DONE >> "$OUT"
