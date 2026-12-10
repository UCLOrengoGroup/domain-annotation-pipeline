process run_ted_chainsaw {
    label 'sge_dynamic'
    container "ghcr.io/uclorengogroup/domain-annotation-pipeline-ted-tools:${params.container_tag_name}"

    input:
    tuple(val(chunk_id), path(filtered_id_file), path(pdb_zip), val(max_residues))

    output:
    tuple val(chunk_id), path('output/chopping_chainsaw_sorted.txt'), emit: chainsaw
    tuple val(chunk_id), path('output/chopping_chainsaw.log'), emit: chainsaw_log

    script:
    if (params.ted_chainsaw_batch && task.cpus < 2) {
        error 'Chainsaw batching requires at least 2 CPUs for run_ted_chainsaw (set process.withName:run_ted_chainsaw.cpus).'
    }
    def useWorkers = params.ted_chainsaw_batch || (params.ted_parallel_workers && task.cpus > 1)
    def workerArgs = useWorkers ? "-w ${task.cpus}" : ''
    def batchArg = params.ted_chainsaw_batch ? '-b' : ''
    def threads = useWorkers ? 1 : task.cpus

    """
    # Use one math-library thread per process when running a worker pool.
    export OMP_NUM_THREADS=${threads}
    export MKL_NUM_THREADS=${threads}
    export OPENBLAS_NUM_THREADS=${threads}

    #-- Extract from zip into filtered_pdbs (batches of 200 to improve efficiency) --
    mkdir -p filtered_pdbs
    awk 'NF {print \$0 ".pdb"}' ${filtered_id_file} > pdb_list.txt
    xargs -a pdb_list.txt -n 200 unzip -q ${pdb_zip} -d filtered_pdbs

    # ---------- Set up segmentation environment ----------
    ${params.run_segmentation_script_setup}
    mkdir -p output

    # ---------- Chainsaw (independent of Merizo/UniDoc) ----------
    bash scripts/segment.sh -i ./filtered_pdbs -m chainsaw -o ./output ${batchArg} ${workerArgs} \\
        > output/chopping_chainsaw.log 2>&1
    if test ! -s output/chopping_chainsaw.txt; then
        echo "Chainsaw segmentation failed. Check log at output/chopping_chainsaw.log"
        exit 1
    fi

    sort output/chopping_chainsaw.txt > output/chopping_chainsaw_sorted.txt

    # ---------- Clean up filtered set ----------
    rm -rf filtered_pdbs
    """

    stub:
    """
    echo "Stub process for run_ted_chainsaw"
    mkdir -p output

    cp "${workflow.projectDir}/../assets/stub_run/chopping_chainsaw_sorted.txt" output/
    touch output/chopping_chainsaw.log

    # Expand template so every synthetic ID in filtered_id_file gets the row
    # of its base/template ID, with column 1 replaced by the synthetic ID.
    awk -F '\\t' '
        BEGIN { OFS = FS }
        NR == FNR { template[\$1] = \$0; next }
        {
            synthetic_id = \$1
            base_id = synthetic_id
            sub(/-[0-9]+\$/, "", base_id)
            row = template[base_id]
            if (row == "") {
                print "ERROR: missing template row for " base_id > "/dev/stderr"
                exit 1
            }
            sub(/^[^\\t]+/, synthetic_id, row)
            print row
        }
    ' "output/chopping_chainsaw_sorted.txt" "${filtered_id_file}" > "output/chopping_chainsaw_sorted.txt.tmp"
    mv "output/chopping_chainsaw_sorted.txt.tmp" "output/chopping_chainsaw_sorted.txt"
    """
}
