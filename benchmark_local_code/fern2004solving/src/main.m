function [final_labels] = main(clusterings, M, K)
% clusterings: n x M ensemble label matrix
% M: ensemble size (number of base clusterings)
% K: target number of clusters

[n, ~] = size(clusterings);

%% 1. Construct connectivity matrix A
% Rows correspond to instances and columns to clusters; A(i, j) = 1 if instance i belongs to cluster j.

A = [];
for r = 1:M
    % Extract the r-th base clustering
    current_clustering = clusterings(:, r);
    unique_clusters = unique(current_clustering);
    num_clusters_in_r = length(unique_clusters);
    
    % Build one-hot indicator matrix (n x num_clusters_in_r)
    temp_A = zeros(n, num_clusters_in_r);
    for j = 1:num_clusters_in_r
        temp_A(current_clustering == unique_clusters(j), j) = 1;
    end
    
    % Concatenate cluster indicator columns across all base clusterings
    A = [A, temp_A];
end

t = size(A, 2); % Total number of clusters

%% 2. Construct bipartite graph weight matrix W
% W = [0  A;
%      A' 0]
% Symmetric (n+t) x (n+t) adjacency matrix

W = [zeros(n, n), A; 
     A', zeros(t, t)];

%% 3. Spectral graph partitioning (SPEC)
% Compute degree matrix D
d = sum(W, 2);
% Avoid division by zero
d(d == 0) = eps;
D = diag(d);

% Compute random-walk normalized affinity matrix L = D^(-1) * W
L = D \ W; 

% Extract top K eigenvectors corresponding to the largest eigenvalues
[U, ~] = eigs(sparse(L), K, 'la');

% Row-normalize eigenvector matrix
norm_U = sqrt(sum(U.^2, 2));
norm_U(norm_U == 0) = eps;
U_normalized = bsxfun(@rdivide, U, norm_U);

%% 4. Extract instance partition
% Cluster jointly embedded instances and cluster vertices with k-means
all_labels = kmeans(U_normalized, K, 'Replicates', 5);

% Return labels for the n instance vertices
final_labels = all_labels(1:n);

end