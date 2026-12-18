function [final_labels] = main(clusterings, M, k)
    % clusterings: N x M base clustering label matrix
    % M: number of base clusterings
    % k: target number of clusters
    
    [N, ~] = size(clusterings);
    
    % --- Stage 1: Construct global cluster indices and incidence matrix ---
    % bcs: N x M matrix of global cluster IDs (1 to nCls)
    % baseClsSegs: nCls x N sparse cluster-sample incidence matrix
    [bcs, baseClsSegs] = getAllSegs(clusterings);
    nCls = size(baseClsSegs, 1); 

    % --- Stage 2: Build nCls x nCls cluster similarity matrix W ---
    % Compute pairwise cluster similarity from base cluster co-occurrence
    W = compute_similarity_strict(baseClsSegs);

    % --- Stage 3: Partition base clusters via normalized spectral clustering (NSC) ---
    % cluster_partition: length-nCls vector with labels in 1..k
    cluster_partition = nsc_strict(W, k);

    % --- Stage 4: Reliability weighting and consensus voting ---
    % Compute sample-clustering reliability matrix lambda(i, h)
    lambda = compute_lambda_strict(baseClsSegs, bcs);

    % Aggregate consensus votes across reliable base clusterings
    final_labels = zeros(N, 1);
    for i = 1:N
        votes = zeros(k, 1);
        for h = 1:M
            if lambda(i, h) == 1
                g_idx = bcs(i, h); % Global cluster index for sample i in clustering h
                global_label = cluster_partition(g_idx); % Mapped consensus cluster label
                votes(global_label) = votes(global_label) + 1;
            end
        end
        [~, final_labels(i)] = max(votes);
    end
end