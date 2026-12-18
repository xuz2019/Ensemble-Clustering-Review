function [final_labels] = main(clusterings, M, K)
    % clusterings: Base partition matrix [n x M]
    % M: Number of base partitions
    % K: Target number of clusters
    
    [n, ~] = size(clusterings);
    
    % 1. Construct binary dataset by concatenating one-hot encodings of base partitions
    bin_dataset = [];
    clusters_per_partition = zeros(1, M);
    for i = 1:M
        labels = clusterings(:, i);
        unique_l = unique(labels);
        num_c = length(unique_l);
        clusters_per_partition(i) = num_c;
        
        % One-hot encode partition i (n x num_c)
        binary_part = dummyvar(categorical(labels));
        bin_dataset = [bin_dataset, binary_part];
    end
    
    % 2. Uniform partition weights (1/M)
    w = ones(1, M) / M;
    
    % 3. Run weighted k-means (KCC core)
    best_obj = inf;
    final_labels = [];
    
    trials = 5; % Number of trials
    for t = 1:trials
        labels = myKCC_Core(bin_dataset, K, w, clusters_per_partition);
        
        % Record labels from the current trial
        final_labels = labels; 
    end
end