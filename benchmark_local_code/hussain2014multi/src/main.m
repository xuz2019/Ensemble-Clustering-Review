function [final_labels] = main(clusterings, M, k)
    % clusterings: n x M base partition matrix
    % M: ensemble size
    % k: target number of clusters
    
    n = size(clusterings, 1);

    %% 1. Compute Cluster-Based Similarity Matrix (CBSM)
    fprintf('Computing CBSM...\n');
    CBSM = zeros(n, n);
    for i = 1:M
        % Co-association frequency across base partitions (1 - Hamming distance)
        adj = bsxfun(@eq, clusterings(:, i), clusterings(:, i)');
        CBSM = CBSM + double(adj);
    end
    CBSM = CBSM / M;

    %% 2. Compute Pairwise Dissimilarity Matrix (PDM)
    fprintf('Computing PDM...\n');
    D_base = 1 - CBSM; 
    % Cosine similarity between dissimilarity profile vectors
    norm_D = sqrt(sum(D_base.^2, 2));
    % Add eps to prevent division by zero
    PDM = (D_base * D_base') ./ (norm_D * norm_D' + eps);

    %% 3. Compute Affinity Matrix (AFM)
    fprintf('Computing AFM...\n');
    dist_matrix = 1 - CBSM; 
    c = 0.1; % Scaling factor
    AFM = exp(-(dist_matrix.^2) / c);

    %% 4. Matrix Aggregation and Ultrametric Transformation
    fprintf('Aggregating matrices and computing ultrametric...\n');
    S_avg = (CBSM + PDM + AFM) / 3;
    D_avg = 1 - S_avg;
    
    % Ensure valid symmetric zero-diagonal non-negative distance matrix for squareform
    D_avg = (D_avg + D_avg') / 2;    % Enforce symmetry
    D_avg(1:n+1:end) = 0;           % Zero out diagonal
    D_avg(D_avg < 0) = 0;           % Clamp negative values to zero

    % Transform to ultrametric distance matrix
    D_ultra = convert_to_ultrametric(D_avg);

    %% 5. Consensus Clustering
    fprintf('Running final consensus clustering...\n');
    % Convert to condensed distance vector for linkage
    d_u_vec = squareform(D_ultra, 'tovector');
    
    % Average-linkage hierarchical clustering on the ultrametric matrix
    Z = linkage(d_u_vec, 'average');
    final_labels = cluster(Z, 'maxclust', k);
end

function D_u = convert_to_ultrametric(D)
    % Compute subdominant ultrametric distances via single-linkage cophenetic heights
    
    % 1. Convert to condensed vector form
    d_vec = squareform(D, 'tovector');
    
    % 2. Build single-linkage dendrogram satisfying d(i,j) <= max(d(i,k), d(k,j))
    Z = linkage(d_vec, 'single');
    
    % 3. Extract cophenetic (ultrametric) distance vector
    [~, d_u_vec] = cophenet(Z, d_vec);
    
    % 4. Reshape to square matrix
    D_u = squareform(d_u_vec);
end