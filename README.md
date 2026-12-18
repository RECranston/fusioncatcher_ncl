# FusionCatcher_ncl

Here are three bash scripts and one R script which run an end-to-end analysis of RNA-sequencing fusion detection using [FusionCatcher](https://github.com/ndaniel/fusioncatcher) on the Newcastle University server (Comet) with slurm scheduler. FusionCatcher is run with [Apptainer](https://apptainer.org) using the [BioContainers](https://quay.io/repository/biocontainers/fusioncatcher) container image, so it does not need to be installed manually. For use with paired-end RNA-sequencing data.

The scripts include:  
* `script1_pull_fusioncatcher.sh`:
    * FusionCatcher (v1.33) container image is downloaded and saved as a local `.sif` file.
    * Run on the login node.
* `script2_get_fusioncatcher_db.sh`:
    * FusionCatcher human reference database (`human_v102`, Ensembl release 102, GRCh38) is downloaded from [SourceForge](https://sourceforge.net/projects/fusioncatcher/files/data/) and extracted.
    * Run on the login node.
* `script3_run_fusioncatcher.sh`:
    * FusionCatcher fusion analysis is performed on raw `.fastq.gz` files. Adapter and quality trimming is carried out by FusionCatcher, so no separate trimming step is required.
    * Final fusion calls for all samples are copied into a single directory for easy review.
    * `script3_run_fusioncatcher.sh` is run as a slurm job array for parallel processing of multiple samples.
* `fusion_catcher_conversion.R`:
    * Helper R script which will convert the final fusion calls into `.csv` files, which can be opened in Excel for easy manual review.

### Setup

* Create a new directory and move into it.
* Git clone this repository.
  ```
  git clone https://github.com/RECranston/FusionCatcher_ncl.git
  ```
* Change into the cloned directory `cd FusionCatcher_ncl`. Make the `.sh` scripts executable
  ```
  chmod +x *.sh
  ```
* Edit the script header of `script3_run_fusioncatcher.sh` to assign the correct account name to the sbatch run.
* Make a directory for the job logs:
  ```
  mkdir -p logs
  ```
* Scripts 1 and 2 are run directly on the login node from within the cloned directory, and are not submitted with `sbatch`.
* Download the container image:
  ```
  ./script1_pull_fusioncatcher.sh
  ```
* The container image is saved as `fusioncatcher.sif` and the FusionCatcher version is printed to confirm that it is working. The `apptainer_scratch/` directory can then be deleted.
* Download the reference database:
  ```
  ./script2_get_fusioncatcher_db.sh
  ```
* The database is downloaded in four parts and extracted to `human_v102/`. If the download is interrupted, run the script again and it will continue from where it stopped. Once extracted, the `human_v102.tar.gz.*` files can be deleted.
* `fusioncatcher.sif` and `human_v102/` should be kept in the cloned directory, as this is where `script3_run_fusioncatcher.sh` will look for them.
* Move all fastq.gz files for analysis (or symlink using `ln -s`) to a sub-directory within the current directory. The original location of any symlinked files should be within `/nobackup`, so that they can be found by the container.

### Run the pipeline
* Prepare the tab-separated sample sheet and save as a `.txt` file. There should be three columns - sample name, R1 file name and R2 file name. Do not include a header row.
  ```
  sample_name  sample1_R1.fastq.gz  sample1_R2.fastq.gz
  ```
* The `fastq.gz` files should be raw (untrimmed), as recommended by FusionCatcher.
* Each sample should have one R1 file and one R2 file, and each sample name should only be used once. Please note that FusionCatcher does not recommend combining multiple pairs of `fastq.gz` files using `cat`. See the [FusionCatcher manual](https://github.com/ndaniel/fusioncatcher/blob/master/doc/manual.md#61---input-data) for further details on input data.
* Parameters required for `script3_run_fusioncatcher.sh` can be checked by running `./script3_run_fusioncatcher.sh` in the terminal without any inputs:
  ```
  sbatch ./script3_run_fusioncatcher.sh [tab delimited sample sheet] [input fastq dir (relative)] [output dir (relative)]
  ```
* `[tab delimited sample sheet]` is the name of the sample sheet (`.txt` file) of fastq.gz file names and associated sample names.
* `[input fastq dir (relative)]` is the location of the directory containing the fastq.gz files relative to the current directory e.g. `fastq/`.
* Similarly `[output dir (relative)]` is the location of the directory where the output data is to be stored, relative to the current directory e.g. `fusioncatcher_results/`.
* Please edit the `--array` script header to assign the correct number of jobs in the array, and jobs to be simultaneously performed. This can usually be defined by the number of rows in the sample sheet e.g. `cat sample_sheet.txt | wc -l`.  
  E.g. this example runs samples 1-10 from the sample sheet, running two samples at a time.
  ```
  #SBATCH --array=1-10%2
  ```
* Run the script from within the cloned directory using your custom input e.g.:
  ```
  sbatch ./script3_run_fusioncatcher.sh sample_sheet.txt fastq/ fusioncatcher_results/
  ```

#### Run time and memory
* FusionCatcher can take a long time to run, so the script header requests 5 days and 200G of memory on the `long_free` partition.
* In extreme cases, the run time may need to be increased to 9-10 days (using the `long_free` partition) and the memory increased to 400G. This can be edited in the script header:
  ```
  #SBATCH --partition=long_free
  #SBATCH --mem=400G
  #SBATCH --time=10-00:00:00
  ```
* FusionCatcher also generates large temporary files while running. The FusionCatcher manual suggests allowing around 700 GB of disk space, so please consider this when choosing how many samples to run at once.
* If a job stops part way through, submit it again using the same inputs. FusionCatcher will try to restart from the step where it stopped, and samples which have already finished are skipped. To run a finished sample again from the beginning, delete its output directory first.

#### Settings
* FusionCatcher is run with the following settings, which can be edited within the script. Please see the [FusionCatcher manual](https://github.com/ndaniel/fusioncatcher/blob/master/doc/manual.md#8---command-line-options) for further details.
    * `--skip-blat` turns off the BLAT aligner. The other FusionCatcher aligners are still used.
    * `--limitSjdbInsertNsj` and `--limitOutSJcollapsed` are passed to the STAR aligner and set the maximum number of splice junctions. If a job fails with a STAR error naming one of these settings, increase the value and submit the job again.

#### Output
* Resulting data is saved to the defined output directory:
    * `pooled_output/[sample_name]_final-list_candidate-fusion-genes.txt` contains the final fusion calls for each sample. If no fusions are detected, this file will only contain a header row.
    * `[sample_name]/` contains the full FusionCatcher output and logs for each sample, including a short summary of the fusions detected (`summary_candidate_fusions.txt`).
* Please see the FusionCatcher manual for a [description of the output columns and fusion labels](https://github.com/ndaniel/fusioncatcher/blob/master/doc/manual.md#62---output-data-output-data). The labels in the `Fusion_description` column can help to identify likely false positives.

### Convert the output for manual review
* Helper `fusion_catcher_conversion.R` script can be used to convert the final fusion calls into `.csv` files, which can be opened in Excel for easy manual review. The columns are also reordered for readability. No additional R packages are required.
* `fusion_catcher_conversion.R` requires editing to include file input and output paths:
  ```
  read.dir <- "/path/to/input/"
  out.dir <- "/path/to/output/"
  ```
* `read.dir` is the location of the `pooled_output/` directory (note the trailing "/"). `out.dir` is the location where the `.csv` files are to be stored, and this directory needs to be created before running the script.
* The script uses 20 cores by default. Please edit `mc.cores` to match the number of cores available (this must be set to 1 on Windows).
* Resulting files are saved as `[sample_name]_fusion_catcher.csv`.
