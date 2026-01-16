#!/usr/bin/env bash
# Description: Polish the Medaka assembly with Illumina short reads using Polypolish.
# Usage: ./03_polypolish.sh
# Inputs:
#   - medaka_polished/consensus.fasta (from Medaka step)
#   - reads_qc/illumina_1.fastq.gz, reads_qc/illumina_2.fastq.gz
# Outputs:
#   - medaka_polypolish.fasta
# Dependencies: bwa, polypolish, bash

set -euo pipefail

# Paths (adjust if your directory structure differs)
MEDAKA_FA="medaka_polished/consensus.fasta"
ILL_R1="../reads_qc/illumina_1.fastq.gz"
ILL_R2="../reads_qc/illumina_2.fastq.gz"
THREADS=4  # Adjust based on your system

echo "[Polypolish] Checking input files..."
if [ ! -f "$MEDAKA_FA" ]; then
  echo "Error: $MEDAKA_FA not found. Run Medaka polishing first."
  exit 1
fi
ls -lh "$MEDAKA_FA" "$ILL_R1" "$ILL_R2"

echo "[Polypolish] Aligning R1 with BWA-MEM (all alignments)..."
bwa mem -t "$THREADS" -a "$MEDAKA_FA" "$ILL_R1" > alignments_1.sam

echo "[Polypolish] Aligning R2 with BWA-MEM (all alignments)..."
bwa mem -t "$THREADS" -a "$MEDAKA_FA" "$ILL_R2" > alignments_2.sam

echo "[Polypolish] Filtering alignments..."
polypolish filter \
  --in1 alignments_1.sam \
  --in2 alignments_2.sam \
  --out1 filtered_1.sam \
  --out2 filtered_2.sam

echo "[Polypolish] Running polishing..."
polypolish polish "$MEDAKA_FA" \
  filtered_1.sam filtered_2.sam > medaka_polypolish.fasta

echo "[Polypolish] Done. Comparing sizes:"
ls -lh "$MEDAKA_FA" medaka_polypolish.fasta

echo "[Polypolish] Clean up intermediate files? (Comment out if needed)"
# rm alignments_*.sam filtered_*.sam

