#!/bin/bash
# run_experiment.sh
# Launch gNB, UE, and iperf3 for NTN timer experiments
#
# Usage:
#   ./run_experiment.sh [OPTIONS]
#
# Options:
#   --prb       106 or 160 (default: 160)
#   --cc        bbr, cubic, or reno (default: bbr)
#   --treord    t-Reordering value in ms, or -1 for default (default: -1)
#   --treassm   t-Reassembly value in ms (default: 35)
#   --discard   discardTimer value in ms, or -1 for infinity (default: -1)
#   --duration  iperf3 duration in seconds (default: 120)
#   --outdir    output directory for logs (default: ./logs)

set -euo pipefail

# Defaults
PRB=160
CC=bbr
T_REORDER=-1
T_REASSEMBLY=35
DISCARD=-1
DURATION=120
OUTDIR="./logs"

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --prb)      PRB="$2"; shift 2 ;;
    --cc)       CC="$2"; shift 2 ;;
    --treord)   T_REORDER="$2"; shift 2 ;;
    --treassm)  T_REASSEMBLY="$2"; shift 2 ;;
    --discard)  DISCARD="$2"; shift 2 ;;
    --duration) DURATION="$2"; shift 2 ;;
    --outdir)   OUTDIR="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Derived parameters
if [ "$PRB" = "160" ]; then
  CONF="gnb.sa.band254.u0.160prb.N300.ntn-leo.conf"
  DL_FREQ=2493260000
  CO=-866210000
else
  CONF="gnb.sa.band254.u0.106prb.N300.ntn-leo.conf"
  DL_FREQ=2488400000
  CO=-866210000
fi

LOGFILE="${OUTDIR}/iperf_receiver_${CC}_treord${T_REORDER}_treassm${T_REASSEMBLY}_discard${DISCARD}.log"
mkdir -p "$OUTDIR"

echo "=== NTN Experiment ==="
echo "PRB=$PRB, CC=$CC, t-Reorder=${T_REORDER}ms, t-Reassembly=${T_REASSEMBLY}ms, discardTimer=${DISCARD}ms"
echo "Duration=${DURATION}s, Log=${LOGFILE}"
echo ""

# Build env variable string
ENV_VARS=""
[ "$T_REORDER" != "-1" ]    && ENV_VARS="$ENV_VARS NTN_T_REORDER=$T_REORDER"
[ "$T_REASSEMBLY" != "35" ] && ENV_VARS="$ENV_VARS NTN_T_REASSEMBLY=$T_REASSEMBLY"
[ "$DISCARD" != "-1" ]      && ENV_VARS="$ENV_VARS NTN_DISCARD_TIMER=$DISCARD"

echo "Starting gNB..."
echo "Run on gNB machine:"
echo "  sudo $ENV_VARS ./ran_build/build/nr-softmodem \\"
echo "    -O ../ci-scripts/conf_files/$CONF \\"
echo "    --usrp-tx-thread-config 1"
echo ""

echo "Starting UE..."
echo "Run on UE machine:"
echo "  sudo ./ran_build/build/nr-uesoftmodem \\"
echo "    --band 254 -C $DL_FREQ --CO $CO \\"
echo "    -r $PRB --numerology 0 --ssb 546 \\"
echo "    --usrp-tx-thread-config 1 --ue-fo-compensation 1 \\"
echo "    --ue-rxgain 70 --ue-txgain 0 \\"
echo "    --usrp-args \"addr=192.168.60.2,mgmt_addr=192.168.50.2\" \\"
echo "    -O ../targets/PROJECTS/GENERIC-NR-5GC/CONF/ue.conf -d"
echo ""

echo "Starting iperf3..."
echo "On UE (after IP assigned via 5GC):"
echo "  iperf3 -s -B <UE_TUN_IP> --one-off"
echo ""
echo "On gNB host (inside oai-ext-dn container):"
echo "  sudo docker exec -it oai-ext-dn \\"
echo "    iperf3 -c <UE_TUN_IP> -B 192.168.70.135 \\"
echo "    -t $DURATION -i 1 -C $CC | tee $LOGFILE"
