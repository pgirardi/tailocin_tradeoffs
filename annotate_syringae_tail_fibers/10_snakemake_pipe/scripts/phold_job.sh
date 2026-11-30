#!/usr/bin/env bash
#SBATCH -J phold
#SBATCH -o logs/phold.%x.%j.out
#SBATCH -e logs/phold.%x.%j.err
#SBATCH -p mpag-np
#SBATCH -A mpag-np
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=04:00:00

# Usage:
#   sbatch scripts/phold_job.sh <GBK> <OUT_ROOT>
# Examples:
#   sbatch scripts/phold_job.sh results/pharokka/X/pharokka/X.gbk results/phold

set -euo pipefail

GBK="${1:?GBK path required}"
OUT_ROOT="${2:?Phold out root required}"

# ---- EDIT THESE ONCE ----
CONDA_BASE="/uufs/chpc.utah.edu/sys/installdir/r8/snakemake/7.32.4/miniforge"
# Option A: activate by env NAME (simplest)
PHOLD_ENV=""
# Option B: activate by env PREFIX (full path)
PHOLD_ENV_PREFIX="/uufs/chpc.utah.edu/common/home/karasov-group1/lab_members/pgirardi/env"
# -------------------------

THREADS="${SLURM_CPUS_PER_TASK:-1}"
mkdir -p logs

if [[ ! -s "$GBK" ]]; then
  echo "[phold] ERROR: missing or empty GBK: $GBK" >&2
  exit 1
fi

SAMPLE="$(basename "${GBK%.*}")"
OUTDIR="${OUT_ROOT}/${SAMPLE}/phold"
DONE="${OUT_ROOT}/${SAMPLE}/phold.done"
mkdir -p "$OUTDIR" "$(dirname "$DONE")"

# already done?
if [[ -s "$DONE" ]]; then
  echo "[phold] Already finished for $SAMPLE — skipping." >&2
  exit 0
fi

# --- activate conda env correctly ---
# Load conda functions
source "${CONDA_BASE}/etc/profile.d/conda.sh"

# Prefer name if provided; otherwise use prefix with 'conda activate "<prefix>"'
if [[ -n "${PHOLD_ENV}" ]]; then
  conda activate "${PHOLD_ENV}"
elif [[ -n "${PHOLD_ENV_PREFIX}" ]]; then
  conda activate "${PHOLD_ENV_PREFIX}"
else
  echo "[phold] ERROR: set PHOLD_ENV or PHOLD_ENV_PREFIX." >&2
  exit 2
fi

# Make sure env bin takes precedence and phold is available
export PATH="$CONDA_PREFIX/bin:$PATH"; hash -r
echo "[phold] Using CONDA_PREFIX=$CONDA_PREFIX" >&2
which phold || { echo "[phold] ERROR: 'phold' not found in env." >&2; exit 3; }

# --- run ---
phold run -i "$GBK" -o "$OUTDIR" -t "$THREADS" --cpu -f

date > "$DONE"
echo "[phold] Done: $DONE"