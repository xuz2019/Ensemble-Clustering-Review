function [ensemble_label] = main(clusterings, M, k)
    [n, ~] = size(clusterings);

    % --- Step 1: Finding Neighbors ---
    % Compute co-association frequency matrix S
    S = zeros(n, n);
    for q = 1:M
        % Pairwise equality comparison across base partition q
        S = S + double(bsxfun(@eq, clusterings(:,q), clusterings(:,q)'));
    end
    S = S / M; 

    % Determine neighborhood threshold via Otsu's method (fallback to mean)
    try
        t_star = graythresh(S); 
    catch
        t_star = mean(S(:));
    end
    S_prime = S >= t_star;

    % --- Step 2: Cluster Correspondence ---
    aligned_clusterings = clusterings;
    for q = 2:M
        aligned_clusterings(:, q) = align_process(aligned_clusterings(:, 1), clusterings(:, q), k);
    end

    % --- Step 3 & 4: Mass Functions & DS Combination ---
    % Accumulate in log space to avoid numerical underflow
    log_combined_mass = zeros(n, k); 
    eps_val = 1e-10; % Smoothing term to avoid log(0)

    for q = 1:M
        current_partition = aligned_clusterings(:, q);
        mq = zeros(n, k);
        for i = 1:n
            neighbors_idx = S_prime(i, :);
            neighbor_labels = current_partition(neighbors_idx);
            
            % Compute neighbor label distribution across clusters
            for c = 1:k
                % Mass function: m_q^i(C_c) = |N(x_i) \cap C_c^q| / |N(x_i)|
                mq(i, c) = sum(neighbor_labels == c) / length(neighbor_labels);
            end
        end
        
        % Accumulate smoothed log-mass (log-space form of Eq. 10)
        log_combined_mass = log_combined_mass + log(mq + eps_val);
    end

    % Select cluster maximizing the combined log-mass
    [~, ensemble_label] = max(log_combined_mass, [], 2);
end

% Align partition pi2 labels to reference partition pi1
function [new_pi2] = align_process(pi1, pi2, k)
    Overlap = zeros(k, k);
    for i = 1:k
        for j = 1:k
            Overlap(i, j) = sum((pi1 == i) & (pi2 == j));
        end
    end
    
    mapping = zeros(k, 1);
    temp_overlap = Overlap;
    for iter = 1:k
        [max_val, idx] = max(temp_overlap(:));
        [u, v] = ind2sub([k, k], idx);
        mapping(v) = u; 
        temp_overlap(u, :) = -1e-9; % Mark row/column as assigned
        temp_overlap(:, v) = -1e-9;
    end
    
    new_pi2 = zeros(size(pi2));
    for j = 1:k
        new_pi2(pi2 == j) = mapping(j);
    end
end