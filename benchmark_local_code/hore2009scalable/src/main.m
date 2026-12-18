function [final_labels] = main(clusterings, M, k)
    % Bipartite Merger (BM) consensus clustering (Section 3.1)
    % Inputs:
    %   clusterings: base clustering label matrix (n x M)
    %   M: ensemble size
    %   k: target number of clusters
    
    [bcs, baseClsSegs] = getAllSegs(clusterings);
    data = baseClsSegs';
    [n, dim] = size(data);

    % --- Step 1: Compute base centroids ---
    base_centroids = cell(1, M);
    for i = 1:M
        labels_i = clusterings(:, i);
        centroids_i = zeros(k, dim);
        % Shift 0-based labels to 1-based indexing
        if min(labels_i) == 0, labels_i = labels_i + 1; end
        
        for j = 1:k
            idx = (labels_i == j);
            if any(idx)
                centroids_i(j, :) = mean(data(idx, :), 1);
            end
        end
        base_centroids{i} = centroids_i;
    end

    % --- Step 2: Build consensus chains via bipartite matching ---
    % Use the first partition's centroids as the reference set
    reference_centroids = base_centroids{1}; 
    % Store matched centroids for each consensus chain
    chains = cell(k, 1);
    for j = 1:k
        chains{j} = reference_centroids(j, :);
    end

    % Iteratively match the remaining M-1 partitions to the reference centroids
    for i = 2:M
        current_centroids = base_centroids{i};
        
        % Compute pairwise Euclidean distance matrix (k x k)
        dist_matrix = zeros(k, k);
        for r_idx = 1:k
            for c_idx = 1:k
                dist_matrix(r_idx, c_idx) = norm(reference_centroids(r_idx, :) - current_centroids(c_idx, :));
            end
        end
        
        % Solve minimum-weight linear assignment problem
        assignment_indices = matchpairs(dist_matrix, 1e10, 'min');
        
        % Append matched centroids to their corresponding consensus chains
        % Each row of assignment_indices is [reference_idx, current_idx]
        for row = 1:size(assignment_indices, 1)
            ref_idx = assignment_indices(row, 1);
            cur_idx = assignment_indices(row, 2);
            chains{ref_idx} = [chains{ref_idx}; current_centroids(cur_idx, :)];
        end
    end

    % --- Step 3: Compute global centroids ---
    % Average centroids within each consensus chain
    global_centroids = zeros(k, dim);
    for j = 1:k
        global_centroids(j, :) = mean(chains{j}, 1);
    end

    % --- Step 4: Assign each instance to its nearest global centroid ---
    final_labels = zeros(n, 1);
    for i = 1:n
        % Squared Euclidean distance to each global centroid
        dists = sum((global_centroids - data(i, :)).^2, 2);
        [~, min_idx] = min(dists);
        final_labels(i) = min_idx;
    end
end