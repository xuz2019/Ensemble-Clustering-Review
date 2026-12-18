function [results] = main(clusterings, M, k)
    % clusterings: n x M matrix, each column is a base partition
    % M: ensemble size
    % k: target number of clusters
    
    [n, ~] = size(clusterings);

    % --- Stage 1: Cumulative Voting (cVote) ---
    % 1.1 Select reference partition with maximum Shannon entropy
    H = zeros(1, M);
    for i = 1:M
        H(i) = calculateEntropy(clusterings(:, i));
    end
    [~, o_idx] = max(H);
    U_ref = clusterings(:, o_idx);
    k_o = length(unique(U_ref));
    
    % 1.2 Compute n x k_o probabilistic mapping matrix U_hat
    U_hat = zeros(n, k_o);
    ref_labels = unique(U_ref);
    
    for i = 1:M
        U_i = clusterings(:, i);
        k_i = length(unique(U_i));
        % Compute conditional probability P(c_ref | c_i)
        P_mapping = computeProbMapping(U_i, U_ref, k_i, k_o);
        
        % Cumulative voting: map hard partition U_i to reference label probabilities
        U_mapped = zeros(n, k_o);
        labels_i = unique(U_i);
        for j = 1:n
            idx_in_i = find(labels_i == U_i(j));
            U_mapped(j, :) = P_mapping(idx_in_i, :);
        end
        U_hat = U_hat + U_mapped;
    end
    U_hat = U_hat / M; % Average to obtain empirical distribution

    % --- Stage 2: Information Bottleneck Extraction (IB) ---
    % Compress k_o components into k consensus clusters via Agglomerative IB (AIB),
    % iteratively merging the pair with minimum Jensen-Shannon divergence increase.
    results = agglomerativeIB(U_hat, k);
end

% Helper: compute Shannon entropy
function h = calculateEntropy(labels)
    n = length(labels);
    [~, ~, idx] = unique(labels);
    counts = accumarray(idx, 1);
    p = counts / n;
    h = -sum(p .* log2(p + eps));
end

% Helper: compute probability mapping matrix P(c_ref | c_i)
function P = computeProbMapping(U_i, U_ref, k_i, k_o)
    labels_i = unique(U_i);
    labels_ref = unique(U_ref);
    P = zeros(k_i, k_o);
    for a = 1:k_i
        mask_i = (U_i == labels_i(a));
        n_a = sum(mask_i);
        for b = 1:k_o
            n_ab = sum(mask_i & (U_ref == labels_ref(b)));
            P(a, b) = n_ab / n_a; % Probabilistic vote
        end
    end
end

% Helper: Agglomerative Information Bottleneck (AIB)
function final_labels = agglomerativeIB(U_hat, target_k)
    [n, k_curr] = size(U_hat);
    % Initialize each component as a singleton cluster; p(x|c) is each normalized column of U_hat
    p_c = sum(U_hat, 1) / n;
    p_x_given_c = bsxfun(@rdivide, U_hat, sum(U_hat, 1) + eps)'; 
    
    current_clusters = num2cell(1:k_curr);
    
    while length(current_clusters) > target_k
        min_loss = inf;
        merge_pair = [1, 2];
        
        % Find pair minimizing Jensen-Shannon divergence merger cost
        num_c = length(current_clusters);
        for i = 1:num_c
            for j = i+1:num_c
                % Compute mutual information loss via JS divergence
                pi1 = p_c(i) / (p_c(i) + p_c(j));
                pi2 = p_c(j) / (p_c(i) + p_c(j));
                js_div = (p_c(i) + p_c(j)) * JS_Divergence(p_x_given_c(i,:), p_x_given_c(j,:), pi1, pi2);
                
                if js_div < min_loss
                    min_loss = js_div;
                    merge_pair = [i, j];
                end
            end
        end
        
        % Merge selected pair
        i = merge_pair(1); j = merge_pair(2);
        new_p_c = p_c(i) + p_c(j);
        p_x_given_c(i, :) = (p_c(i)/new_p_c)*p_x_given_c(i, :) + (p_c(j)/new_p_c)*p_x_given_c(j, :);
        p_c(i) = new_p_c;
        
        p_x_given_c(j, :) = [];
        p_c(j) = [];
        current_clusters{i} = [current_clusters{i}, current_clusters{j}];
        current_clusters(j) = [];
    end
    
    % Assign final cluster labels
    final_labels = zeros(n, 1);
    [~, raw_labels] = max(U_hat, [], 2);
    for i = 1:length(current_clusters)
        for old_idx = current_clusters{i}
            final_labels(raw_labels == old_idx) = i;
        end
    end
end

function d = JS_Divergence(p1, p2, pi1, pi2)
    m = pi1*p1 + pi2*p2;
    d = pi1 * KL_Div(p1, m) + pi2 * KL_Div(p2, m);
end

function k = KL_Div(p, q)
    filter = (p > 0);
    k = sum(p(filter) .* log2(p(filter) ./ (q(filter) + eps)));
end