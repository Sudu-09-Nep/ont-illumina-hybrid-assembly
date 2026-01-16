# Workflow overview (MT1881 practice project)

The strategy follows a **long-read–first** hybrid approach inspired by Ryan Wick’s Perfect-bacterial-genome tutorial: ONT for assembly, then Medaka → Polypolish → PyPolCA for polishing, with QUAST and Snippy for evaluation. [web:73][web:74]

> Project root: `Genome-assembly-practice/`  
> All heavy lifting is done via scripts in the `scripts/` directory; this overview explains what each stage does and which script to run.

---

## 1. Input data and QC

**Inputs**

- ONT long reads: `data/raw/MT_1881.fastq.gz`  
- Illumina paired reads:  
  - `data/raw/MT_2025_01881_S75_L001_R1_001.fastq.gz`  
  - `data/raw/MT_2025_01881_S75_L001_R2_001.fastq.gz`  

**Scripts**

- `scripts/workflow.sh` (wrapper that calls QC and other steps)

From the project root:

```bash
bash scripts/workflow.sh

The scrips:

- Run **fastp** on raw Illumina reads and write cleaned reads to:  
  - `reads_qc/illumina_1.fastq.gz`  
  - `reads_qc/illumina_2.fastq.gz`  
- Run **Filtlong** on the raw ONT reads and write filtered reads to:  
  - `reads_qc/ont.fastq`  

These three cleaned files are the inputs to the assembly and polishing pipeline.
---

## 2. Long-read assembly (Autocycler and assemblers)

Long-read assemblies are generated with multiple assemblers (e.g. Raven, Flye etc.) and combined with **Autocycler** to obtain a consensus long-read assembly.

**Scripts**

- `scripts/autocycler_full.sh`  
- `scripts/autocycler_resume.sh`

Typical usage:

- Assemblies from individual long‑read assemblers are stored in `assemblies/`.  
- `autocycler_full.sh` provides a full wrapper (kept for reference; it did not complete successfully on this dataset).  
- `autocycler_resume.sh` resumes from the existing `assemblies/` directory to produce the consensus:  

```text
autocycler_out/consensus_assembly.fasta
```

This consensus assembly is the starting point for Medaka polishing.
---

## 3. Medaka polishing (ONT-based)

Medaka uses ONT reads mapped to the Autocycler consensus to perform long‑read–based polishing.

**Script**

- `scripts/Medaka_polish.sh`

Running:

```bash
bash scripts/Medaka_polish.sh
```

This script:

- Maps ONT reads to `autocycler_out/consensus_assembly.fasta` with **minimap2** and processes the alignments with **samtools**.  
- Runs **Medaka** (R10.4.1 sup model) to generate an ONT‑polished assembly in:

```text
medaka_run1/medaka_polished/consensus.fasta
```

Expected outputs:

- `ont_aligned.bam`, `ont_aligned.bam.bai`.  
- `medaka_polished/consensus.fasta` (used later as `polypolish/medaka_polished.fasta`)

This file is later used as the input for Illumina-based polishing (Polypolish).

---

## 4. Polypolish (Illumina short-read polishing)

Polypolish uses high‑quality Illumina reads to correct residual errors in the Medaka‑polished assembly.

**How it fits**

- Input assembly: `medaka_run1/medaka_polished/consensus.fasta`  
- Input reads: `reads_qc/illumina_1.fastq.gz`, `reads_qc/illumina_2.fastq.gz`  

Implementation in this project:

- BWA‑MEM is used to map the Illumina reads to the Medaka‑polished assembly.  
- **Polypolish** filters and applies corrections, producing:

**Script**

- `scripts/polypolish.sh'

This script:
- Automates the polypolish short read polishing with medaka_polished/consensus.fasta as input and cleaned illumina reads produces after qc using fastq

```text
polypolish/medaka_polypolish.fasta
```

This file (~5.2 Mb) is the Illumina‑polished assembly and the input for PyPolca.

> Note: The exact commands used for mapping and Polypolish are encoded in the project’s scripts as polypolish.sh .

---

## 5. PyPolCA (final short-read polishing)

PyPolCA performs an additional, short‑read–based polishing step starting from the Polypolish‑corrected assembly. [web:101]

**Inputs**

- Assembly: `polypolish/medaka_polypolish.fasta`  
- Reads: `reads_qc/illumina_1.fastq.gz`, `reads_qc/illumina_2.fastq.gz`  

Workflow:

- The Polypolish output is renamed and used as the PyPolca input:

```text
pypolca/polypolish_polished.fasta
```

- BWA‑MEM and samtools are used to map and process Illumina reads.  
- **PyPolCA** is run in two iterations, with the second using the first iteration’s output as input. [web:101]

**Script**

- `scripts/pypolca.sh'

This script:
- Automates the full Pypolca including BWA indexing, primary-only alignment and two polishing iterations.

Final output:

```text
pypolca/pypolca_final/pypolca_final.fasta
```

This is the final polished assembly used for downstream quality assessment, variant calling, and annotation.
---

## 6. Assembly quality assessment (QUAST)

QUAST is used to assess the final assembly using standard metrics such as contig count, N50, GC content, and presence of Ns. [web:74]

**Input**

- `pypolca/pypolca_final/pypolca_final.fasta`

Typical command (run manually from the project root):

```bash
mkdir -p quast
cd quast

quast.py \
  ../pypolca/pypolca_final/pypolca_final.fasta \
  -o quast_results \
  --threads 4
```

Key metrics observed for this project:

- Contigs ≥ 500 bp: 2  
- Total length: 5,409,086 bp  
- Largest contig: 5,291,975 bp  
- N50 / N90: 5,291,975 bp  
- GC content: 50.36%  
- L50 / L90: 1  
- N’s per 100 kbp: 0  

Interactive HTML reports (including Icarus) are in `quast/quast_results/`.
---

## 7. Final error check with Snippy (self-mapping)

Snippy self‑mapping checks for remaining small errors by mapping the same Illumina reads back to the final assembly and calling variants.

**Script**

- `scripts/snippy_selfmap.sh`

Running:

```bash
bash scripts/snippy_selfmap.sh
```

This script:

- Creates a `snippy_selfmap/` directory.  
- Symlinks the cleaned Illumina reads (`reads_qc/illumina_1.fastq.gz`, `reads_qc/illumina_2.fastq.gz`) and the final assembly (`pypolca/pypolca_final/pypolca_final.fasta`).  
- Runs **Snippy** with appropriate quality and mapping thresholds.

Summary from `snippy_selfmap/results/snps.txt` for this run:

- Software: Snippy 4.6.0  
- Reference size: 5,409,086 bp  
- Total variants: 0  

This indicates that the Medaka → Polypolish → PyPolCA pipeline produced a near–error‑free assembly by Illumina self‑mapping criteria, consistent with recommended ONT+Illumina polishing practice.

---

```


