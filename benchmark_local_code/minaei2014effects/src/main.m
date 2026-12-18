function [final_labels] = main(data, M, k)
    % Inputs:
    %   data - Feature matrix (N x d)
    %   M    - Ensemble size (B)
    %   k    - Number of clusters
    
    [N, ~] = size(data);
    alpha = 0.3; % Decay coefficient (Section 4.3)
    
    % 1. Initialize uniform sampling probabilities P
    p = ones(N, 1) / N;
    
    % 2. Build reference partition on full data (Algorithm 5)
    ref_partition = kmeans(data, k, 'MaxIter', 500, 'Replicates', 5);
    
    % Store base clustering results (N x M); unsampled points are marked 0
    ensemble_labels = zeros(N, M);
    % Co-association matrix
    co_matrix = zeros(N, N);
    
    for b = 1:M
        % (a) Weighted bootstrap sampling of N points according to p
        idx = randsample(N, N, true, p);
        Xi = data(idx, :);
        
        % (b) Cluster the sampled subset
        sub_labels = kmeans(Xi, k, 'MaxIter', 200);
        
        % (c) Map subset labels back to the full N-length vector
        pi_b = zeros(N, 1);
        for j = 1:N
            % Repeatedly sampled points retain their last assigned label
            pi_b(idx(j)) = sub_labels(j);
        end
        
        % (d) Align labels to reference partition via Hungarian algorithm (Section 4.2)
        pi_b_aligned = hungarian_relabel(pi_b, ref_partition, k);
        ensemble_labels(:, b) = pi_b_aligned;
        
        % (e) Update co-association counts for co-sampled point pairs
        present_idx = unique(idx);
        for r = 1:length(present_idx)
            u = present_idx(r);
            for c = 1:length(present_idx)
                v = present_idx(c);
                if pi_b(u) == pi_b(v) && pi_b(u) > 0
                    co_matrix(u, v) = co_matrix(u, v) + 1;
                end
            end
        end
        
        % (f) Compute consistency index (CI) and update sampling weights p (Eqs. 4 & 5)
        CI = compute_CI(ensemble_labels(:, 1:b));
        
        % p_{t+1} = alpha * p_t + (1 - CI)
        p = alpha * p + (1 - CI);
        p = p / sum(p); % Normalize probability distribution
    end
    
    % 3. Consensus function via Average Linkage on the co-association matrix (Section 3.2.1)
    sim_matrix = co_matrix / M;
    dist_matrix = 1 - sim_matrix;
    dist_matrix = (dist_matrix + dist_matrix') / 2; % Symmetrize distance matrix
    dist_matrix(1:N+1:end) = 0; % Zero out diagonal
    
    Z = linkage(squareform(dist_matrix), 'average');
    final_labels = cluster(Z, 'maxclust', k);
end