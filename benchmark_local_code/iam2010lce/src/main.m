function [labels] = main(clusterings, M, k)
    % clusterings: N x M base clustering matrix (N instances, M ensemble size)
    % M: ensemble size
    % k: target number of clusters
    
    [N, ~] = size(clusterings);
    DC = 0.9; % Decay factor

    % --- Step 1: Build binary cluster-association matrix (BM) ---
    % P is the total number of base clusters in the ensemble
    cluster_labels = cell(M, 1);
    P = 0;
    for m = 1:M
        u = unique(clusterings(:, m));
        cluster_labels{m} = u;
        P = P + length(u);
    end
    
    BM = zeros(N, P);
    col_idx = 1;
    for m = 1:M
        for j = 1:length(cluster_labels{m})
            BM(clusterings(:, m) == cluster_labels{m}(j), col_idx) = 1;
            col_idx = col_idx + 1;
        end
    end

    % --- Step 2: Compute cluster-to-cluster similarity via WCT ---
    % Compute pairwise Jaccard edge weights w_xy between clusters
    W = zeros(P, P);
    for i = 1:P
        for j = i+1:P
            intersect_val = sum(BM(:, i) & BM(:, j));
            union_val = sum(BM(:, i) | BM(:, j));
            if union_val > 0
                W(i, j) = intersect_val / union_val;
                W(j, i) = W(i, j);
            end
        end
    end

    % Compute Weighted Connected-Triple (WCT_xy) similarity
    WCT = zeros(P, P);
    for i = 1:P
        for j = i+1:P
            % Find shared neighbors k connected to both i and j
            neighbors = find(W(i, :) > 0 & W(j, :) > 0);
            if ~isempty(neighbors)
                % WCT_xy^k = min(w_ik, w_jk)
                WCT(i, j) = sum(min(W(i, neighbors), W(j, neighbors)));
                WCT(j, i) = WCT(i, j);
            end
        end
    end

    % Normalize WCT to obtain cluster similarity matrix sim(Cx, Cy)
    WCT_max = max(WCT(:));
    Sim_Clusters = eye(P);
    if WCT_max > 0
        Sim_Clusters = (WCT / WCT_max) * DC;
        Sim_Clusters(logical(eye(P))) = 1; % Unit self-similarity
    end

    % --- Step 3: Build refined cluster-association matrix (RM), Eq. (3) ---
    RM = zeros(N, P);
    col_idx = 0;
    for m = 1:M
        num_clusters_in_m = length(cluster_labels{m});
        current_cols = (col_idx + 1) : (col_idx + num_clusters_in_m);
        
        for n = 1:N
            % Identify the cluster assigned to instance n in base clustering m
            belong_idx = find(BM(n, current_cols) == 1); 
            actual_col = current_cols(belong_idx);
            
            % RM(xi, cl) = sim(cl, C*(xi))
            RM(n, current_cols) = Sim_Clusters(actual_col, current_cols);
        end
        col_idx = col_idx + num_clusters_in_m;
    end

    % --- Step 4: Spectral graph partitioning consensus function (SPEC) ---
    % Build (N+P) x (N+P) bipartite graph adjacency matrix
    A = [zeros(N, N), RM; RM', zeros(P, P)];
    
    % Partition bipartite graph via spectral clustering (Ng et al., 2002)
    labels = spectral_partitioning(A, k);
    % Extract labels for the N instance vertices
    labels = labels(1:N);
end

function idx = spectral_partitioning(W, k)
    % Normalized spectral clustering (Ng-Jordan-Weiss algorithm)
    D = diag(sum(W, 2));
    L = D^(-0.5) * W * D^(-0.5);
    [V, ~] = eigs(L, k, 'la'); % Top k eigenvectors
    % Normalize rows to unit length
    Y = V ./ sqrt(sum(V.^2, 2));
    % Cluster embedded rows via k-means
    idx = kmeans(Y, k, 'Replicates', 5);
end