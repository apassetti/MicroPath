#!/bin/bash
set -euo pipefail

# This is the preprocessing step of the pipeline.
# First it gets statistics from the fastq files with SeqKit
# Then it gets the quality report with FastQC, trim the reads with fastp and finally 
# it gets the quality report of the trimmed reads with FastQC.
# Then, it removes the host reads with Bowtie2, keeping the unmapped reads to further taxonomic classification.

# ------------------------------------------- #

Data_dir="/Users/andreapassetti/MicroPath/Data"
fastq_dir="$Data_dir/fastq_files"
QC_dir="$Data_dir/Reports"
Ref_dir="/Users/andreapassetti/Reference"
Human_Reference="$Ref_dir/T2T_CHM13/ncbi_dataset/data/GCF_009914755.1/GCF_009914755.1_T2T-CHM13v2.0_genomic.fna"
unmapped_reads_dir="$Data_dir/unmapped_reads"
mapped_reads_dir="$Data_dir/mapped_reads"
stamtools_stats_dir="$QC_dir/samtools_stats"

threads=8

mkdir -p "$QC_dir/qc_reports"
mkdir -p "$QC_dir/multiqc_reports"
mkdir -p "$unmapped_reads_dir"
mkdir -p "$mapped_reads_dir"
mkdir -p "$Ref_dir/T2T_CHM13_index"
mkdir -p "$stamtools_stats_dir"

if false; then
# Get statistics from the fastq files with SeqKit
echo "Getting statistics from the fastq files with SeqKit..."
seqkit stats "$fastq_dir"/*.fastq.gz > "$QC_dir/qc_reports/seqkit_stats.txt"

# Get quality report with FastQC
echo "Getting quality report with FastQC..."
fastqc -t $threads --outdir "$QC_dir/qc_reports" "$fastq_dir"/*.fastq.gz

# Trim the reads with fastp
echo "Trimming the reads with fastp..."
for fastq_file in "$fastq_dir"/*.fastq.gz; do
    base_name=$(basename "$fastq_file" .fastq.gz)
    fastp \
        -w $threads \
        -i "$fastq_file" \
        -o "$fastq_dir/${base_name}_trimmed.fastq.gz" \
        -h "$QC_dir/qc_reports/${base_name}_fastp.html" \
        -j "$QC_dir/qc_reports/${base_name}_fastp.json"
done

# Get quality report of the trimmed reads with FastQC
echo "Getting quality report of the trimmed reads with FastQC..."
fastqc -t $threads --outdir "$QC_dir/qc_reports" "$fastq_dir"/*_trimmed.fastq.gz

# Generate a multiqc report
echo "Generating a multiqc report..."
multiqc "$QC_dir/qc_reports" -o "$QC_dir/multiqc_reports"

# Remove host reads with Bowtie2
echo "Removing host reads with Bowtie2..."
# Build Bowtie2 index for the human reference genome
bowtie2-build "$Human_Reference" "$Ref_dir/T2T_CHM13_index"
# Align the trimmed reads to the human reference genome and keep only the unmapped reads
for fastq in "$fastq_dir"/*_trimmed.fastq.gz; do
    sample=$(basename "$fastq" _trimmed.fastq.gz)
    bowtie2 -p "$threads" \
        -x "$Ref_dir/T2T_CHM13_index" \
        -U "$fastq" \
        --un "$unmapped_reads_dir/${sample}_unmapped_reads.fastq.gz" \
        -S "$mapped_reads_dir/${sample}_mapped_reads.sam"
done
fi
# Gather stats of SAM files
echo "Gathering stats of SAM files..."
for sam_file in "$mapped_reads_dir"/*.sam; do
    sample=$(basename "$sam_file" _mapped_reads.sam)
    samtools flagstat "$sam_file" > "$stamtools_stats_dir/${sample}_samtools_stats.txt"
done

# Remove mapped human reads
rm -rf "$mapped_reads_dir"

