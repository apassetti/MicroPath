#!/bin/bash

# This script interrogates Entrez data and downloads SRA files from NCBI using the SRA Toolkit.

esearch_term=PRJNA293986

mkdir -p "$HOME/MicroPath/Data"
mkdir -p "$HOME/MicroPath/Data/fastq_files"

Data_dir="$HOME/MicroPath/Data"
if false; then
# Queue Entrez database
echo "Searching for SRA runs matching the term: $esearch_term"
esearch -db sra -query "$esearch_term" | efetch -format runinfo > "${esearch_term}_runinfo.csv"

# Download first 5 SRA files using the SRA Toolkit, filter only for Illumina runs, and extract the Run IDs from the runinfo CSV file.
echo "Downloading SRA files for Illumina runs..."
for rows in ${esearch_term}_runinfo.csv; do
    grep "ILLUMINA" "$rows" | head -n 5 | cut -d ',' -f 1 | while read run_id; do
        echo "Downloading SRA file for Run ID: $run_id"
        prefetch "$run_id"
        echo "Converting SRA file to FASTQ format for Run ID: $run_id"
        fasterq-dump --split-files "$run_id" -O "$Data_dir/fastq_files"
    done
done
fi
# gzip the fastq files
echo "Compressing FASTQ files..."
pigz "$Data_dir/fastq_files/"*.fastq

# Clean up temporary files
echo "Cleaning up temporary files..."
rm -rf "$HOME/sratools/sra/"*