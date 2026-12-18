function [final_labels] = main(clusterings, M, k)
    % clusterings: Base partition matrix (N x M)
    % k: Target number of clusters
    [n, ~] = size(clusterings);
    
    % --- Construct binary ensemble feature representation ---
    [~, X_ensemble] = getAllSegs(clusterings);
    X_ensemble = full(X_ensemble); 
    X_ensemble = X_ensemble'; % N x Total_Clusters

    % --- Steps 1 & 2: Point-level refinement (Eqs. 11 & 12) ---
    % Compute point-level refined co-association matrix CM'
%     fprintf('Step 1: Computing Point-level Refined Matrix (CM''/Eq.11)...\n');
    CM_prime = zeros(n, n);
    for m = 1:M
        partition = clusterings(:, m);
        unique_clusters = unique(partition);
        for l = 1:length(unique_clusters)
            idx = find(partition == unique_clusters(l));
            if length(idx) > 1
                % Pairwise Euclidean distances within cluster in ensemble feature space
                dist_matrix = pdist2(X_ensemble(idx, :), X_ensemble(idx, :));
                L = max(dist_matrix(:));
                % Eq. 12: I' = 1 - (dist / L)
                I_prime = (L > 0) * (1 - dist_matrix / (L + eps)) + (L == 0) * ones(length(idx));
                CM_prime(idx, idx) = CM_prime(idx, idx) + I_prime;
            end
        end
    end
    CM_prime = CM_prime / M;

    % --- Step 3: Cluster stability estimation (Eqs. 13 & 14) ---
%     fprintf('Step 3: Calculating Cluster Stability (S/Eq.13)...\n');
    all_S = [];
    S_cell = cell(M, 1);
    for m = 1:M
        partition = clusterings(:, m);
        u_cls = unique(partition);
        stabs = zeros(length(u_cls), 1);
        for l = 1:length(u_cls)
            idx = find(partition == u_cls(l));
            ni = length(idx);
            if ni > 1
                % Eq. 13: Intra-cluster mean similarity
                sub_CM = CM_prime(idx, idx);
                stabs(l) = (sum(sub_CM(:)) - n) / (ni * (ni - 1));
            end
            all_S = [all_S; stabs(l)];
        end
        S_cell{m} = stabs;
    end
    % Eq. 14: Min-max normalized stability S'
    min_S = min(all_S); max_S = max(all_S);
    for m = 1:M
        S_cell{m} = (S_cell{m} - min_S) / (max_S - min_S + eps);
    end

    % --- Step 4: Two-level refined matrix (Eqs. 15 & 16) ---
%     fprintf('Step 4: Generating Two-level Refined Matrix (CM''''/Eq.15)...\n');
    CM_double_prime = zeros(n, n);
    for m = 1:M
        partition = clusterings(:, m);
        u_cls = unique(partition);
        stabs = S_cell{m};
        for l = 1:length(u_cls)
            idx = find(partition == u_cls(l));
            if length(idx) > 1
                dist_matrix = pdist2(X_ensemble(idx, :), X_ensemble(idx, :));
                L = max(dist_matrix(:));
                % Eq. 16: I'' = I' * S'
                I_double_prime = ((L > 0) * (1 - dist_matrix / (L + eps)) + (L == 0) * ones(length(idx))) * stabs(l);
                CM_double_prime(idx, idx) = CM_double_prime(idx, idx) + I_double_prime;
            end
        end
    end
    W = CM_double_prime / max(CM_double_prime(:)); % Normalize similarity matrix

    % --- Step 6: Path-based transformation (Eqs. 17 & 18) ---
%     fprintf('Step 6: Path-based Transformation (Max-Min Similarity)...\n');
    % Compute max-min path similarity via minimum spanning tree
    W = path_based_transform(W);

    % --- Step 7: Spectral clustering (NCUT) ---
%     fprintf('Step 7: Final Spectral Clustering (NCUT)...\n');
    final_labels = ncut_clustering(W, k);
end

function W_path = path_based_transform(W)
    n = size(W, 1);
    % Convert similarity matrix to distance matrix for MST computation
    Dist = 1 - W; Dist(logical(eye(n))) = 0;
    G = graph(sparse(Dist));
    T = minspantree(G); % Maximum edge weight along MST path equals minimax distance
    T_adj = adjacency(T, 'weighted');
    W_path = zeros(n, n);
    for i = 1:n
        % Compute maximum edge weight along unique MST paths from node i
        [~, max_edges] = bfs_tree_search(T_adj, i);
        W_path(i, :) = 1 - max_edges; % Convert minimax distance back to similarity
    end
end

function [dists, max_edge] = bfs_tree_search(adj, start)
    n = size(adj, 1);
    max_edge = zeros(1, n); visited = false(1, n);
    q = start; visited(start) = true;
    while ~isempty(q)
        u = q(1); q(1) = [];
        [~, v_nodes, weights] = find(adj(u, :));
        for i = 1:length(v_nodes)
            v = v_nodes(i);
            if ~visited(v)
                max_edge(v) = max(max_edge(u), weights(i));
                visited(v) = true; q = [q, v];
            end
        end
    end
    dists = max_edge;
end

function labels = ncut_clustering(W, k)
    D = diag(sum(W, 2));
    L = D - W;
    [V, ~] = eigs(sparse(L), sparse(D), k, 'smallestreal');
    labels = kmeans(V, k, 'Replicates', 20);
end