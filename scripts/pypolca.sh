#!/usr/bin/env bash
# Description: Final Illumina short-read polishing of Polypolish assembly using PyPolca (2 iterations).
# Usage: ./04_pypolca_polish.sh
# Inputs:
#   - polypolish_polished.fasta (from Polypolish step, renamed copy)
#   - reads_qc/illumina_1.fastq.gz, reads_qc/illumina_2.fastq.gz (symlink or absolute paths)
# Outputs:
#   - pypolca_1/pypolca_1.fasta (iteration 1)
#   - pypolca_final/pypolca_final.fasta (final polished assembly)
# Dependencies: bwa, samtools, pypolca, bash
# Note: Run in pypolca_env conda environment

set -euo pipefail

# Paths (adjust if needed; assumes running from ~/Documents/terminal/pypolca)
ASSEMBLY="polypolish_polished.fasta"
ILL_R1="../../reads_qc/illumina_1.fastq.gz"  # Relative from pypolca/
ILL_R2="../../reads_qc/illumina_2.fastq.gz"
THREADS=4  # Adjust based on your system

echo "[PyPolca] Checking input files..."
if [ ! -f "$ASSEMBLY" ]; then
  echo "Error: $ASSEMBLY not found. Copy/rename from polypolish/medaka_polypolish.fasta first."
  exit 1
fi
ls -lh "$ASSEMBLY" "$ILL_R1" "$ILL_R2"

echo "[PyPolca] Indexing assembly with BWA..."
bwa index "$ASSEMBLY"
ls -la "${ASSEMBLY%.fasta}.bwt"  # Confirm indexing

echo "[PyPolca] Aligning Illumina reads (primary alignments only)..."
time bwa mem -t "$THREADS" -T 50 "$ASSEMBLY" "$ILL_R1" "$ILL_R2" | \
  samtools sort -o pypolca.bam - && \
  samtools index pypolca.bam

echo "[PyPolca] Alignment stats:"
samtools flagstat pypolca.bam

echo "[PyPolca] Iteration 1..."
pypolca run -a "$ASSEMBLY" \
  -1 "$ILL_R1" \
  -2 "$ILL_R2" \
  -t "$THREADS" -o pypolca_1

echo "[PyPolca] Iteration 2 (final)..."
pypolca run -a pypolca_1/pypolca_1.fasta \
  -1 "$ILL_R1" \
  -2 "$ILL_R2" \
  -t "$THREADS" -o pypolca_final

echo "[PyPolca] Done. Final outputs:"
ls -la pypolca_1/*.fasta pypolca_final/*.fasta
echo "COMPLETE PIPELINE: Autocycler → Medaka → Polypolish → PyPolca"

echo "[PyPolca] Clean up intermediates? (Comment out if needed)"
# rm pypolca.bam pypolca.bam.bai ${ASSEMBLY%.fasta}.*  # BWA indices

