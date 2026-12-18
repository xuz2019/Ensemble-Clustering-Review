function [consensus_partition, alpha_weights] = main(X, T, k, lambda, NB)
    % HSCE: Hybrid Sampling-Based Clustering Ensemble
    % Inputs:
    %   X      : Data feature matrix [N x D]
    %   T      : Ensemble size / number of iterations
    %   k      : Target number of clusters
    %   lambda : Regularization parameter (default 0.5)
    %   NB     : Number of nearest neighbors for local scaling (default 10)
    % Outputs:
    %   consensus_partition : Final consensus cluster labels [N x 1]
    %   alpha_weights       : Partition weights across rounds [1 x T]

    if nargin < 4, lambda = 0.5; end
    if nargin < 5, NB = 10; end

    [N, D] = size(X);
    
    % --- 1. Initialization ---
    W = ones(N, 1) / N;    % Uniform initial sample weights (Eq. 2)
    H_cell = cell(1, T);   % Membership matrices H^t per iteration
    alpha_weights = zeros(1, T);   % Partition weights alpha_t
    
    % Precompute local scaling factor sigma (distance to the NB-th nearest neighbor)
    [~, dists] = knnsearch(X, X, 'K', NB + 1);
    sigma = dists(:, NB + 1); % [N x 1]
    
    % --- 2. Iterative hybrid sampling and clustering (Algorithm 1) ---
    for t = 1:T
        % ==========================================
        % Step A: Two-stage hybrid sampling
        % ==========================================
        % Stage 1 (Bagging): uniform bootstrap sample of N candidate indices
        idx_candidate = randsample(N, N, true); 
        
        % Stage 2 (Boosting): weighted bootstrap resample from candidates using normalized weights W
        W_candidate = W(idx_candidate);
        W_candidate = W_candidate / sum(W_candidate);
        
        idx_secondary = randsample(N, N, true, W_candidate); 
        
        % Map sampled indices back to original dataset
        idx_final_sample = idx_candidate(idx_secondary);
        X_sub = X(idx_final_sample, :);
        
        % ==========================================
        % Step B: Base clustering on sampled subset
        % ==========================================
        [sub_labels, centers] = kmeans(X_sub, k, 'EmptyAction', 'singleton');
        
        % ==========================================
        % Step C: Compute membership matrix H^t (Eq. 8)
        % ==========================================
        dist_mat = pdist2(X, centers); % Distances from all samples to cluster centers [N x k]
        Ht = zeros(N, k);
        
        for j = 1:k
            in_cluster_idx = (sub_labels == j);
            
            % Mean local scale sigma_j_avg of cluster j
            if sum(in_cluster_idx) > 0
                sigma_j_avg = mean(sigma(idx_final_sample(in_cluster_idx)));
            else
                sigma_j_avg = mean(sigma); % Fallback for empty cluster
            end
            
            % Gaussian affinity membership
            Ht(:, j) = exp(-(dist_mat(:, j).^2) ./ (2 * sigma .* sigma_j_avg + eps));
        end
        
        % Row-normalize Ht to sum to 1
        Ht = Ht ./ (sum(Ht, 2) + eps);
        H_cell{t} = Ht;
        
        % ==========================================
        % Step D: Compute sample loss and update weights
        % ==========================================
        % 1. Per-sample loss (Eq. 10): l_t(x_n) = 1 - max(H_t(n,:)) + min(H_t(n,:))
        lt = 1 - max(Ht, [], 2) + min(Ht, [], 2);
        
        % 2. Partition weight alpha_t = exp(-sum(lt) / (lambda * N))
        alpha_weights(t) = exp(-sum(lt) / (lambda * N));
        
        % 3. Update and normalize sample weights W (Eq. 13)
        W = W .* exp(alpha_weights(t) * lt);
        W = W / sum(W);
    end
    
    % --- 3. Consensus function ---
    % Construct weighted representation H_tilde = [sqrt(alpha_1)H^1, ..., sqrt(alpha_T)H^T] (Section III-B)
    H_final = zeros(N, T * k);
    for t = 1:T
        start_col = (t - 1) * k + 1;
        end_col = t * k;
        H_final(:, start_col:end_col) = sqrt(alpha_weights(t)) * H_cell{t};
    end
    
    % Final k-means clustering on weighted membership representation H_final
    consensus_partition = kmeans(H_final, k, 'MaxIter', 500, 'Replicates', 10);
end