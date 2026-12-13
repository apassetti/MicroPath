#!/bin/bash

set -euo pipefail

# This is the taxonomic classification step of the pipeline.
# It uses Kraken2 to classify the unmapped reads obtained from the preprocessing step.
# Then it uses Krona to visualize the taxonomic classification results.

Data_dir="$HOME/MicroPath/Data"
unmapped_reads_dir="$Data_dir/unmapped_reads"
kraken2_results_dir="$Data_dir/kraken2_results"
kraken2_reports_dir="$Data_dir/Reports/kraken2_reports"
kraken2_db_dir="$HOME/Reference/Kraken2"
if false; then
mkdir -p "$Data_dir/kraken2_results"
mkdir -p "$Data_dir/Reports/kraken2_reports"

# Classify the unmapped reads with Kraken2
echo "Classifying the unmapped reads with Kraken2..."
kraken2 \
    --db "$kraken2_db_dir" \
    --threads 8 \
    --report "$kraken2_reports_dir/kraken2_report.txt" \
    --output "$kraken2_results_dir/kraken2_output.txt" \
    "$unmapped_reads_dir"/*.fastq.gz

fi
# Generate a Krona plot from the Kraken2 report
echo "Generating a Krona plot from the Kraken2 report..."
ktImportTaxonomy \
    -t 5 \
    -s 4 \
    "$kraken2_reports_dir/kraken2_report.txt" \
    -o "$kraken2_reports_dir/krona_plot.html"