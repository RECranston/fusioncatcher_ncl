#!/bin/bash -eu
#SBATCH --account=XXXXX
#SBATCH --partition=long_free
#SBATCH --mem=200G
#SBATCH --cpus-per-task=8
#SBATCH --time=5-00:00:00
#SBATCH --job-name=FusionCatcher
#SBATCH --output=logs/fusioncatcher_%A_%a.out
#SBATCH --array=1-10%10

# fusioncatcher_array.sh

# Runs FusionCatcher via apptainer (BioContainers image built from the bioconda package) as a
# SLURM array job - one sample per task - to detect fusion genes from paired-end RNA-seq FASTQs.
# The container image (fusioncatcher.sif) comes from script1_pull_fusioncatcher.sh and the human_v102
# database from script2_get_fusioncatcher_db.sh, both in working directory.
# FASTQs should be raw (untrimmed) - FusionCatcher does its own adapter/quality trimming.

# Ruth Cranston 2026

[ $# -ne 3 ] && { echo -en \
"\nRuth Cranston 2026\n\n
*** Runs FusionCatcher as an array job for a sample sheet of paired-end FASTQs.
Sample sheet (no header, tab delimited): SAMPLE_ID in column 1, FASTQ R1 in column 2, FASTQ R2 in column 3.
SAMPLE_ID is used to name the output folder: <final data location>/<SAMPLE_ID>/.
FASTQs are expected at <input fastq path>/<FASTQ R1> and <input fastq path>/<FASTQ R2>.
Paths given are relative to the current directory.

<tab delimited sample sheet> <input fastq path> <final data location>

example run: sbatch ./script3_run_fusioncatcher.sh sample_sheet.txt fastq/ fusioncatcher_results/ *** \n\n" ; exit 1; }

set -o pipefail

hostname
date

# Set variables

BASE_DIR="$PWD"

SAMPLE_SHEET=${BASE_DIR}/$1
FULL_FASTQ_PATH=${BASE_DIR}/${2%/}
FINAL_OUTPUT_DIR=${BASE_DIR}/${3%/}

# FusionCatcher container and database
FC=${BASE_DIR}
FC_SIF=${FC}/fusioncatcher.sif
FC_DB=${FC}/human_v102

mkdir -p logs
mkdir -p ${FINAL_OUTPUT_DIR}

# Get the correct row for this array task (tr strips Windows line endings)
LINE=$(sed -n "${SLURM_ARRAY_TASK_ID}p" ${SAMPLE_SHEET} | tr -d '\r')
if [[ -z "${LINE}" ]]; then
    echo "No line ${SLURM_ARRAY_TASK_ID} in ${SAMPLE_SHEET}; nothing to do."
    exit 0
fi

SAMPLE_ID=$(echo "$LINE" | awk '{print $1}')
FASTQ1=$(echo "$LINE" | awk '{print $2}')
FASTQ2=$(echo "$LINE" | awk '{print $3}')

echo "Processing sample: ${SAMPLE_ID}"
echo "Task ID: ${SLURM_ARRAY_TASK_ID}"
echo "R1: ${FULL_FASTQ_PATH}/${FASTQ1}"
echo "R2: ${FULL_FASTQ_PATH}/${FASTQ2}"

# Check the input files exist before starting
for f in ${FULL_FASTQ_PATH}/${FASTQ1} ${FULL_FASTQ_PATH}/${FASTQ2}; do
    if [[ ! -s "$f" ]]; then
        echo "ERROR: missing or empty input file: $f"
        exit 1
    fi
done

SAMPLE_OUT=${FINAL_OUTPUT_DIR}/${SAMPLE_ID}
POOLED_DIR=${FINAL_OUTPUT_DIR}/pooled_output
mkdir -p ${POOLED_DIR}

# Skip samples that have already finished (handy when resubmitting)
if [[ -s ${SAMPLE_OUT}/final-list_candidate-fusion-genes.txt ]]; then
    echo "Already done: ${SAMPLE_OUT}/final-list_candidate-fusion-genes.txt exists. Skipping."
    exit 0
fi

mkdir -p ${SAMPLE_OUT}

module load apptainer/1.4.1

apptainer exec \
    -B /nobackup,${FULL_FASTQ_PATH},${FINAL_OUTPUT_DIR} \
    ${FC_SIF} \
    fusioncatcher \
        -d ${FC_DB} \
        -i ${FULL_FASTQ_PATH}/${FASTQ1},${FULL_FASTQ_PATH}/${FASTQ2} \
        -o ${SAMPLE_OUT} \
        -p ${SLURM_CPUS_PER_TASK} \
        --skip-blat \
	--limitSjdbInsertNsj=2000000 \
	--limitOutSJcollapsed=2000000

# Copy the final fusion list into the pooled folder, prefixed with the sample name
cp ${SAMPLE_OUT}/final-list_candidate-fusion-genes.txt ${POOLED_DIR}/${SAMPLE_ID}_final-list_candidate-fusion-genes.txt

echo "Finished sample: ${SAMPLE_ID}"
echo "Results: ${SAMPLE_OUT}/final-list_candidate-fusion-genes.txt"
echo "Copied to: ${POOLED_DIR}/${SAMPLE_ID}_final-list_candidate-fusion-genes.txt"
date

