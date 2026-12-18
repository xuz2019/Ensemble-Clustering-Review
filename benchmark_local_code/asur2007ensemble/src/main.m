function [final_labels] = main(clusterings, M, k)
    % Inputs:
    % clusterings: base clustering matrix (n x M)
    % M: number of base clusterings
    % k: target number of clusters
    
    n = size(clusterings, 1);
    
    %% Stage 1: Binary Cluster Membership Matrix Construction
    % Convert base clusterings into a binary indicator matrix over all clusters.
    
    binary_matrix = [];
    for i = 1:M
        member = clusterings(:, i);
        unique_labels = unique(member);
        for j = 1:length(unique_labels)
            % Construct cluster indicator column
            col = (member == unique_labels(j));
            binary_matrix = [binary_matrix, col];
        end
    end
    
    %% Stage 2: Dimensionality Reduction (PCA)
    % Extract low-dimensional features from the sparse binary membership matrix via PCA.
    [~, score, ~] = pca(full(double(binary_matrix)));
    
    % Retain up to the top 50 principal components
    reduced_data = score(:, 1:min(50, size(score,2)));
    
    %% Stage 3: Consensus Clustering
    % Apply average-linkage agglomerative hierarchical clustering (PCA-agglo).
    dist_matrix = pdist(reduced_data);
    tree = linkage(dist_matrix, 'average'); % Average-linkage tree (PCA-agglo)
    final_labels = cluster_custom(tree, k); % Partition into k target clusters
end

function labels = cluster_custom(tree, k)
    labels = cluster(tree, 'maxclust', k);
end