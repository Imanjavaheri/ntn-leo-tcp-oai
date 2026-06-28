# Results

This directory contains iperf3 receiver logs from all experiments.

## File Naming Convention

```
iperf_receiver_{cc}_{experiment}_{value}_{rep}.log
```

- `cc`: congestion control algorithm (`bbr`, `cubic`, `reno`)
- `experiment`: `treord`, `treassembly2`, `discard`
- `value`: timer value in ms (or `default`)
- `rep`: repetition number (no suffix = r1, `_1` = r2, `_2` = r3)

## Examples

```
iperf_receiver_bbr_treord_0.log       # t-Reordering=0ms, BBR, rep 1
iperf_receiver_bbr_treord_0_1.log     # t-Reordering=0ms, BBR, rep 2
iperf_receiver_bbr_treord_0_2.log     # t-Reordering=0ms, BBR, rep 3
iperf_receiver_bbr_treassembly2_35.log   # t-Reassembly=35ms, BBR, rep 1
iperf_receiver_bbr_discard_300.log    # discardTimer=300ms, BBR, rep 1
```

## Experiments

| Experiment | Configurations | Reps | PRB | CC |
|---|---|---|---|---|
| CC comparison | bbr, cubic, reno | 1 | 106 + 160 | - |
| t-Reordering | 0, 40, 120, default | 3 | 160 | BBR |
| t-Reassembly (wide) | 0, 35, 80, 200 | 3 | 160 | BBR |
| t-Reassembly (fine) | 5, 15, 25, 35, 45 | 3 | 160 | BBR |
| discardTimer | inf, 100, 300, 750, 1500 | 3 | 160 | BBR |
