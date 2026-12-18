function [results] = main(clusterings, M, k)
    % clusterings: N x M base clustering matrix (N instances, M base partitions)
    % M: ensemble size
    % k: target number of clusters
    
    [N, ~] = size(clusterings);
    U = (1:N)';                 % Initial instance index set
    results = zeros(N, 1);      % Final cluster labels
    CNC = 1;                    % Current cluster index
    CNode = U;                  % Remaining unassigned instance indices
    
    % HCEKG main divisive loop
    while CNC < k && ~isempty(CNode)
        % 1. Compute knowledge granulation GK(pi) for each base partition
        H = size(clusterings, 2);
        current_P = clusterings(CNode, :);
        GK = zeros(H, 1);
        for i = 1:H
            GK(i) = computeGK(current_P(:, i));
        end
        
        % 2. Compute TMRKG to select the splitting partition
        TMRKG = zeros(H, 1);
        for i = 1:H
            sum_MRKG = 0;
            for j = 1:H
                if i ~= j
                    sum_MRKG = sum_MRKG + computeMRKG(current_P(:, i), current_P(:, j), GK(j));
                end
            end
            TMRKG(i) = sum_MRKG / (H - 1); % Eq. (9)
        end
        
        % Select partition with minimum TMRKG
        [~, split_idx] = min(TMRKG);
        best_p = current_P(:, split_idx);
        
        % 3. Compute density for each cluster in the selected partition
        unique_labels = unique(best_p);
        densities = zeros(length(unique_labels), 1);
        for i = 1:length(unique_labels)
            Y_idx = CNode(best_p == unique_labels(i));
            densities(i) = computeDensity(clusterings(Y_idx, :)); % Eq. (11)
        end
        
        % 4. Extract the cluster with maximum density
        [~, max_den_idx] = max(densities);
        target_label = unique_labels(max_den_idx);
        Y_final_idx = CNode(best_p == target_label);
        
        % Record cluster assignment and remove instances from CNode
        results(Y_final_idx) = CNC;
        CNode = setdiff(CNode, Y_final_idx);
        CNC = CNC + 1;
    end
    
    % 5. Assign remaining instances to the final cluster
    if ~isempty(CNode)
        results(CNode) = k;
    end
end

%% Helper: compute knowledge granulation GK
function gk = computeGK(partition)
    n = length(partition);
    [~, ~, labels] = unique(partition);
    counts = histcounts(labels, 1:max(labels)+1);
    gk = sum(counts.^2) / (n^2); % Eq. (1)
end

%% Helper: compute mean rough knowledge granulation MRKG
function mrkg = computeMRKG(pi, pj, gk_pj)
    % pi, pj: two partition label vectors
    unique_i = unique(pi);
    num_vi = length(unique_i);
    sum_gamma = 0;
    
    for i = 1:num_vi
        X = (pi == unique_i(i)); % Cluster X
        % Compute roughness gamma using lower and upper approximations of X in pj
        unique_j = unique(pj);
        lower_size = 0;
        upper_size = 0;
        for j = 1:length(unique_j)
            Y = (pj == unique_j(j));
            if all(X(Y)) % Y subset of X
                lower_size = lower_size + sum(Y);
            end
            if any(X & Y) % Y intersects X
                upper_size = upper_size + sum(Y);
            end
        end
        
        roughness = (1 - lower_size/upper_size) * gk_pj; % Eq. (6)
        sum_gamma = sum_gamma + roughness;
    end
    mrkg = sum_gamma / num_vi; % Eq. (8)
end

%% Helper: compute cluster density
function d = computeDensity(Y_clusterings)
    % Y_clusterings: base partition label matrix restricted to cluster Y (n_y x M)
    [~, H] = size(Y_clusterings);
    sum_gk = 0;
    for i = 1:H
        sum_gk = sum_gk + computeGK(Y_clusterings(:, i));
    end
    d = sum_gk; % Eq. (11)
end