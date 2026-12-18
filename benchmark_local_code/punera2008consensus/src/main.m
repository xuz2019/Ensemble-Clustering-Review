function [consensus_labels] = main(clusterings, M, k)
    % clusterings: n x M hard-label matrix or n x (M*k) soft-probability matrix
    % M: Number of base clusterings
    % k: Target number of clusters
    
    [n, cols] = size(clusterings);
    
    % Convert hard labels into concatenated binary indicator matrix
    if cols == M
        S_full = [];
        for i = 1:M
            S_i = dummyvar(clusterings(:,i)); % Binary indicator matrix for partition i
            if size(S_i, 2) < max(clusterings(:,i))
                 % Dimension guard for missing cluster columns
            end
            S_full = [S_full, S_i];
        end
    else
        S_full = clusterings;
    end

    % Row-normalize indicator matrix by ensemble size M (Section 4)
    S = S_full ./ M; 
    
    % Multi-start optimization to minimize KL-divergence objective
    best_obj = inf;
    best_labels = [];
    
    for r = 1:5  % Run 5 restarts and retain the lowest KL objective with k clusters
        [labels, obj] = ITK_algorithm_stable(S, k);
        if obj < best_obj && numel(unique(labels)) == k
            best_obj = obj;
            best_labels = labels;
        end
    end
    
    if isempty(best_labels)
        consensus_labels = labels; % Fallback to final run if no run achieved k clusters
    else
        consensus_labels = best_labels;
    end
end

function [labels, final_obj] = ITK_algorithm_stable(S, k)
    [n, d] = size(S);
    
    % 1. Additive smoothing and row renormalization to avoid zero entries in log(P/Q)
    alpha = 1e-6; 
    S_smooth = S + (alpha / d);
    S_smooth = S_smooth ./ sum(S_smooth, 2); 
    
    % 2. Random centroid initialization from smoothed rows
    rand_idx = randperm(n, k);
    centroids = S_smooth(rand_idx, :);
    
    labels = zeros(n, 1);
    max_iter = 50;
    
    for iter = 1:max_iter
        prev_labels = labels;
        
        % 3. Assignment step via KL divergence: D(x||y) = sum(x * log(x/y)) (Eq. 1)
        dist_matrix = zeros(n, k);
        for c = 1:k
            c_center = centroids(c, :);
            % KL = sum(P * log(P)) - sum(P * log(Q))
            term1 = sum(S_smooth .* log(S_smooth), 2);
            term2 = S_smooth * log(c_center + eps)';
            dist_matrix(:, c) = term1 - term2;
        end
        
        [min_dist, labels] = min(dist_matrix, [], 2);
        
        % 4. Reassign empty clusters using the farthest sample from current centroids
        for c = 1:k
            if ~any(labels == c)
                [~, far_idx] = max(min_dist);
                labels(far_idx) = c;
                centroids(c, :) = S_smooth(far_idx, :);
                min_dist(far_idx) = 0; % Prevent duplicate selection
            end
        end
        
        % 5. Update centroids as arithmetic means of assigned distributions
        for c = 1:k
            if any(labels == c)
                centroids(c, :) = mean(S_smooth(labels == c, :), 1);
            end
        end
        
        if isequal(labels, prev_labels)
            break;
        end
    end
    
    % Compute total KL-divergence objective across all clusters
    final_obj = 0;
    for c = 1:k
        idx = (labels == c);
        if any(idx)
            c_center = centroids(c, :);
            p = S_smooth(idx, :);
            final_obj = final_obj + sum(sum(p .* log(p ./ (c_center + eps)), 2));
        end
    end
end