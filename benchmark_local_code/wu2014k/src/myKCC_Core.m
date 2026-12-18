function [labels] = myKCC_Core(dataset, K, w, clusters_per_partition)
    [n, ~] = size(dataset);
    cumulated = cumsum(clusters_per_partition);
    
    % Initialize centroids randomly from unique binary rows
    unique_rows = unique(dataset, 'rows');
    rand_idx = randperm(size(unique_rows, 1), K);
    centroids = unique_rows(rand_idx, :);
    
    labels_old = zeros(n, 1);
    max_iter = 100;
    
    for iter = 1:max_iter
        % --- Step 1: Assignment ---
        % Compute weighted distance from each sample to each centroid
        distances = zeros(n, K);
        for k_idx = 1:K
            dist_val = 0;
            idx1 = 1;
            for m = 1:length(clusters_per_partition)
                idx2 = cumulated(m);
                % Squared Euclidean distance block (U_c utility measure)
                sub_sample = dataset(:, idx1:idx2);
                sub_centroid = centroids(k_idx, idx1:idx2);
                
                % Block-wise squared error
                d = sum((sub_sample - sub_centroid).^2, 2);
                dist_val = dist_val + w(m) * d;
                
                idx1 = idx2 + 1;
            end
            distances(:, k_idx) = dist_val;
        end
        
        [~, labels] = min(distances, [], 2);
        
        % Convergence check
        if isequal(labels, labels_old)
            break;
        end
        labels_old = labels;
        
        % --- Step 2: Update ---
        % Update centroids per partition block via cluster means (Lemma 1)
        idx1 = 1;
        for m = 1:length(clusters_per_partition)
            idx2 = cumulated(m);
            for k_idx = 1:K
                points_in_cluster = (labels == k_idx);
                if any(points_in_cluster)
                    % Centroid equals the mean binary feature vector within the cluster
                    centroids(k_idx, idx1:idx2) = mean(dataset(points_in_cluster, idx1:idx2), 1);
                end
            end
            idx1 = idx2 + 1;
        end
    end
end