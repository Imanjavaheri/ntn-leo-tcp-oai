# Empirical Evaluation of TCP Congestion Control over 5G NTN LEO

**MSc Thesis — Politecnico di Milano, 2025–26**  
**Author**: Iman Javaheri Neyestanak  
**Advisor**: Prof. Marco Mezzavilla  

---

## Overview

This repository contains the OAI source patches, gNB/UE configuration files, experiment scripts, and analysis tools used in the thesis:

> *"Empirical Evaluation of TCP Congestion Control over 5G NTN LEO: Impact of Protocol Layer Timing Parameters"*

The work investigates TCP BBR, Cubic, and Reno performance over a real 5G NTN LEO testbed built with OpenAirInterface5G (OAI) and USRP N300 SDRs, connected through a Keysight PropSim F64 channel emulator.

---

## Testbed

| Component | Details |
|---|---|
| gNB | USRP N300 (addr=192.168.10.2), OAI `develop` branch |
| UE | USRP N300 (addr=192.168.60.2) |
| Channel emulator | Keysight PropSim F64, Aerospace static channel, path loss 47 dB |
| Core network | OAI CN5G (Docker), subnet 192.168.70.0/26 |
| Band | 254, FDD, numerology 0 (15 kHz SCS) |
| k_offset | 8 ms |
| ta-Common | 982318 |
| HARQ | Disabled (`disable_harq=1`) |
| RLC mode | UM (`um_on_default_drb=1`) |

---

## Repository Structure

```
ntn-leo-tcp-oai/
├── README.md
├── config/
│   ├── gnb.sa.band254.u0.160prb.N300.ntn-leo.conf   # gNB config, 160 PRB (30 MHz)
│   ├── gnb.sa.band254.u0.106prb.N300.ntn-leo.conf   # gNB config, 106 PRB (20 MHz)
│   └── ue.conf                                        # UE configuration
├── patches/
│   ├── 0001-pdcp-t-reordering-env-override.patch     # NTN_T_REORDER env variable
│   ├── 0002-rlc-t-reassembly-env-override.patch      # NTN_T_REASSEMBLY env variable
│   └── 0003-pdcp-discard-timer-implementation.patch  # Full discardTimer implementation
├── scripts/
│   ├── run_experiment.sh                              # Launch gNB + UE + iperf3
│   └── plot_results.py                               # Generate thesis figures
└── results/
    └── README.md                                      # Description of result files
```

---

## OAI Modifications

Three protocol-layer timer overrides were implemented:

### 1. PDCP t-Reordering (`NTN_T_REORDER`)
File: `openair2/LAYER2/nr_pdcp/nr_pdcp_oai_api.c`

```bash
sudo NTN_T_REORDER=0 ./ran_build/build/nr-softmodem ...
```

Valid values (3GPP TS 38.323): 0, 1, 2, 4, 5, 8, 10, 15, 20, 30, 40, 50, 60, 80, 100, 120, 140, 160, 180, 200, 220, 240, 260, 280, 300, 500, 750, 1000, 1500, 2000, 2500 ms. Use `-1` for RRC default.

### 2. RLC t-Reassembly (`NTN_T_REASSEMBLY`)
File: `openair2/LAYER2/nr_rlc/nr_rlc_oai_api.c`

```bash
sudo NTN_T_REASSEMBLY=35 ./ran_build/build/nr-softmodem ...
```

Valid values (3GPP TS 38.322): 0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 110, 120, 130, 140, 150, 160, 170, 180, 190, 200 ms.

### 3. PDCP discardTimer (`NTN_DISCARD_TIMER`)
Files: `nr_pdcp_sdu.h`, `nr_pdcp_entity.h`, `nr_pdcp_entity.c`, `nr_pdcp_oai_api.c`

Full deferred-TX queue implementation. Previously a ghost feature in OAI (parsed but never executed).

```bash
sudo NTN_DISCARD_TIMER=300 ./ran_build/build/nr-softmodem ...
```

Valid values (3GPP TS 38.323): 10, 20, 30, 40, 50, 60, 75, 100, 150, 200, 250, 300, 500, 750, 1500 ms. Use `-1` for infinity (no discard).

---

## Applying Patches

```bash
cd openairinterface5g
git checkout develop
git apply ../ntn-leo-tcp-oai/patches/0001-pdcp-t-reordering-env-override.patch
git apply ../ntn-leo-tcp-oai/patches/0002-rlc-t-reassembly-env-override.patch
git apply ../ntn-leo-tcp-oai/patches/0003-pdcp-discard-timer-implementation.patch
```

Then rebuild:
```bash
cd cmake_targets
./build_oai -I
./build_oai --gNB --nrUE -w USRP
```

---

## Running Experiments

### gNB (160 PRB, t-Reordering = 0 ms)
```bash
sudo NTN_T_REORDER=0 \
  ./ran_build/build/nr-softmodem \
  -O ../ci-scripts/conf_files/gnb.sa.band254.u0.160prb.N300.ntn-leo.conf \
  --usrp-tx-thread-config 1
```

### UE (160 PRB)
```bash
sudo ./ran_build/build/nr-uesoftmodem \
  --band 254 -C 2493260000 --CO -866210000 \
  -r 160 --numerology 0 --ssb 546 \
  --usrp-tx-thread-config 1 --ue-fo-compensation 1 \
  --ue-rxgain 70 --ue-txgain 0 \
  --usrp-args "addr=192.168.60.2,mgmt_addr=192.168.50.2" \
  -O ../targets/PROJECTS/GENERIC-NR-5GC/CONF/ue.conf -d
```

### iperf3 (downlink, TCP BBR, 120 s)
```bash
# On UE:
iperf3 -s -B 10.0.0.X --one-off

# On gNB host (inside oai-ext-dn container):
sudo docker exec -it oai-ext-dn \
  iperf3 -c 10.0.0.X -B 192.168.70.135 -t 120 -i 1 -C bbr
```

---

## Key Results

| Algorithm | 106 PRB | 160 PRB |
|---|---|---|
| BBR | 37.2 Mbps | 55.9 Mbps |
| Cubic | 25.2 Mbps | 19.2 Mbps |
| Reno | 13.4 Mbps | 15.0 Mbps |

| PDCP t-Reordering | Mean (Mbps) | Std | 95% CI |
|---|---|---|---|
| 0 ms | 103.3 | 1.47 | 1.66 |
| 40 ms | 86.7 | 3.20 | 3.62 |
| Default (−1, ∞) | 59.8 | 2.24 | 2.53 |
| 120 ms | 39.4 | 2.14 | 2.42 |

---

## Citation

If you use this work, please cite:

```
@mastersthesis{javaheri2026ntn,
  author  = {Iman Javaheri Neyestanak},
  title   = {Empirical Evaluation of TCP Congestion Control over 5G NTN LEO:
             Impact of Protocol Layer Timing Parameters},
  school  = {Politecnico di Milano},
  year    = {2026},
  advisor = {Prof. Marco Mezzavilla}
}
```

---

## License

OAI source modifications are subject to the [OAI Public License v1.1](https://openairinterface.org/legal/oai-public-license/).
