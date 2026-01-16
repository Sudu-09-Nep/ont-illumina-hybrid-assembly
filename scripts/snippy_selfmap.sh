#!/usr/bin/env bash
# Description: Run Snippy self-mapping of Illumina reads against the final pypolca-corrected assembly.
# Usage: ./03_snippy_selfmap.sh
# Inputs:
#   - pypolca/pypolca_1/pypolca_corrected.fasta
#   - reads_qc/illumina_1.fastq.gz
#   - reads_qc/illumina_2.fastq.gz
# Outputs:
#   - snippy/results/ (VCF, BAM, consensus, reports)
# Dependencies: snippy, bwa, samtools, bash

set -euo pipefail

REF=pypolca/pypolca_1/pypolca_corrected.fasta
R1=reads_qc/illumina_1.fastq.gz
R2=reads_qc/illumina_2.fastq.gz
OUT=snippy/results

echo "[Snippy] Checking input files..."
ls -lh "$REF" "$R1" "$R2"

mkdir -p "$OUT"

echo "[Snippy] Running snippy..."
snippy \
  --ref "$REF" \
  --R1 "$R1" \
  --R2 "$R2" \
  --cpus 4 \
  --outdir "$OUT"

echo "[Snippy] Done. Results in $OUT"

