#!/bin/bash -l
set -euo pipefail

for part in aa ab ac ad; do
  wget -c "http://sourceforge.net/projects/fusioncatcher/files/data/human_v102.tar.gz.$part"
done

cat human_v102.tar.gz.* | tar xz
echo "Done. Database is in $PWD/human_v102"
