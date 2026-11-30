#!/usr/bin/env bash
#SBATCH -J pharokka
#SBATCH -o logs/pharokka.%x.%j.out
#SBATCH -e logs/pharokka.%x.%j.err
#SBATCH -p mpag-np
#SBATCH -A mpag-np
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=12:00:00

# Usage (standalone or from Snakemake):
#   sbatch scripts/pharokka_job.sh <FASTA> <OUT_ROOT> [SAMPLE]
#
# Examples:
#   sbatch scripts/pharokka_job.sh intermediate/trp_islands_clean/X_trpE_trpG.trp_island.clean.fna results/pharokka
#   sbatch scripts/pharokka_job.sh intermediate/trp_islands_clean/X_trpE_trpG.trp_island.clean.fna results/pharokka X

set -euo pipefail

FA="${1:?FASTA path required}"
OUT_ROOT="${2:?Output root required}"
SAMPLE_OVERRIDE="${3:-}"

# ---- EDIT THESE ONCE ----
CONDA_BASE="/uufs/chpc.utah.edu/sys/installdir/r8/snakemake/7.32.4/miniforge"
PHAROKKA_ENV="pharokka13"  # must include mmseqs2==13.45111
PHAROKKA_DB="/uufs/chpc.utah.edu/common/home/u0894934/.conda/envs/pharokka13/databases"  # "" to use default
# -------------------------

THREADS="${SLURM_CPUS_PER_TASK:-1}"
mkdir -p logs

if [[ ! -s "$FA" ]]; then
  echo "[pharokka] Skip empty or missing FASTA: $FA" >&2
  exit 0
fi

# ------------------------------------------------------------------
# Sample naming
# ------------------------------------------------------------------
BN="$(basename "$FA")"
DEFAULT_SAMPLE="${BN%%.trp_island.clean.fna}"

# Allow Snakemake (or caller) to override sample name explicitly
if [[ -n "$SAMPLE_OVERRIDE" ]]; then
  SAMPLE="$SAMPLE_OVERRIDE"
else
  SAMPLE="$DEFAULT_SAMPLE"
fi

OUTDIR="${OUT_ROOT}/${SAMPLE}/pharokka"
mkdir -p "$OUTDIR"

GBK="${OUTDIR}/${SAMPLE}.gbk"

# ------------------------------------------------------------------
# Activate conda environment
# ------------------------------------------------------------------
source "${CONDA_BASE}/etc/profile.d/conda.sh"
conda activate "${PHAROKKA_ENV}"
export PATH="$CONDA_PREFIX/bin:$PATH"
hash -r

echo "[pharokka] env=${PHAROKKA_ENV}" >&2
echo "[pharokka] SAMPLE=${SAMPLE}" >&2
echo "[pharokka] FASTA=${FA}" >&2
echo "[pharokka] OUTDIR=${OUTDIR}" >&2

# ------------------------------------------------------------------
# Idempotency check
# ------------------------------------------------------------------
if [[ -s "$GBK" ]]; then
  echo "[pharokka] Already present: $GBK — skipping." >&2
  exit 0
fi

# ------------------------------------------------------------------
# Run Pharokka
# ------------------------------------------------------------------
if [[ -n "$PHAROKKA_DB" ]]; then
  pharokka.py \
    -i "$FA" \
    -o "$OUTDIR" \
    -t "$THREADS" \
    -p "$SAMPLE" \
    -d "$PHAROKKA_DB" \
    -f
else
  pharokka.py \
    -i "$FA" \
    -o "$OUTDIR" \
    -t "$THREADS" \
    -p "$SAMPLE" \
    -f
fi

# ------------------------------------------------------------------
# Verify output
# ------------------------------------------------------------------
if [[ ! -s "$GBK" ]]; then
  echo "[pharokka] ERROR: expected GBK not found: $GBK" >&2
  exit 2
fi

echo "[pharokka] Done: $GBK"