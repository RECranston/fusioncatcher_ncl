#!/bin/bash -l
set -euo pipefail

module load apptainer/1.4.1

# scratch folder in the current directory for cache and build files
mkdir -p "$PWD/apptainer_scratch"
export APPTAINER_CACHEDIR="$PWD/apptainer_scratch"
export APPTAINER_TMPDIR="$PWD/apptainer_scratch"

# Fixed to FusionCatcher 1.33 to match the human_v102 database
TAG="1.33--hdfd78af_6"
echo "Using tag: $TAG"

apptainer pull --force fusioncatcher.sif "docker://quay.io/biocontainers/fusioncatcher:$TAG"
apptainer exec fusioncatcher.sif fusioncatcher --version

echo "Done. You can now remove $PWD/apptainer_scratch"
