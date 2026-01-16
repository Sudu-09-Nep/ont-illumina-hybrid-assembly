#!/usr/bin/env bash
# Description: Polish the Autocycler consensus assembly with ONT reads using Medaka.
# Usage: ./02_medaka_polish.sh
# Inputs:
#   - autocycler_out/consensus_assembly.fasta
#   - reads_qc/ont.fastq
# Outputs:
#   - medaka_run1/medaka_polished/consensus.fasta
# Dependencies: medaka, minimap2, samtools, bash

set -euo pipefail

REF=autocycler_out/consensus_assembly.fasta
ONT=reads_qc/ont.fastq
OUTDIR=medaka_run1

MODEL=r1041_e82_400bps_sup_v4.2.0   # adjust if you used another model

echo "[Medaka] Checking input files..."
ls -lh "$REF" "$ONT"

echo "[Medaka] Running medaka_consensus..."
medaka_consensus \
  -i "$ONT" \
  -d "$REF" \
  -o "$OUTDIR" \
  -m "$MODEL"

echo "[Medaka] Done. Polished consensus: ${OUTDIR}/medaka_polished/consensus.fasta"

