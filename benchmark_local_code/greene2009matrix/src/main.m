function [final_labels] = main(clusterings, M, k_target)
% clusterings: n x M base clustering matrix (each column is a base partition)
% M: ensemble size
% k_target: target number of clusters

    [n, ~] = size(clusterings);
    
    % --- 1. Build intermediate cluster-instance matrix X ---
    % Each row of X is a base cluster and each column is an instance
    X_parts = cell(1, M);
    for i = 1:M
        % Convert partition labels into binary membership matrix
        unique_labels = unique(clusterings(:, i));
        num_clusters = length(unique_labels);
        Mi = zeros(n, num_clusters);
        for j = 1:num_clusters
            Mi(clusterings(:, i) == unique_labels(j), j) = 1;
        end
        X_parts{i} = Mi'; % Transpose before vertical stacking
    end
    X = cell2mat(X_parts'); % Dimensions: l x n

    % --- 2. Non-negative Matrix Factorization (NMF) ---
    % Factorize X via multiplicative update rules
    k_prime = k_target; 
    
    % NNDSVD initialization
    [W0, H0] = nndsvd_init(X, k_prime); 
    
    % Iterative multiplicative updates
    max_iter = 500;
    tol = 1e-6;
    P = W0;
    H = H0;
    
    for iter = 1:max_iter
        % Update H
        H = H .* ((P' * X) ./ (max(P' * P * H, 1e-9)));
        % Update P
        P = P .* ((X * H') ./ (max(P * H * H', 1e-9)));
        
        % Check convergence using Frobenius norm
        if iter > 1 && norm(X - P*H, 'fro') < tol
            break;
        end
    end

    % --- 3. Assign final cluster labels ---
    % Assign each instance to the component with maximum weight in H
    [~, final_labels] = max(H, [], 1);
    final_labels = final_labels';
end