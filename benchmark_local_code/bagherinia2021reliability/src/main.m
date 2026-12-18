function [finalLabels] = main(clusterings_input, M, k)
    % clusterings_input: base clustering ensemble
    % M: ensemble size
    % k: target number of clusters
    
    phi = 1.0; % Scaling parameter in Eq. (14)
    
    %% 1. Preprocessing: convert base clusterings into fuzzy membership matrices (cell array)
    % Convert hard label matrix to one-hot fuzzy membership matrices
    if ~iscell(clusterings_input)
        N = size(clusterings_input, 1);
        clusterings = cell(M, 1);
        for m = 1:M
            labels = clusterings_input(:, m);
            unique_l = unique(labels);
            num_c = length(unique_l);
            F = zeros(N, num_c);
            for t = 1:num_c
                F(labels == unique_l(t), t) = 1; % One-hot encoding for hard clusterings
            end
            clusterings{m} = F;
        end
    else
        clusterings = clusterings_input;
    end
    
    N = size(clusterings{1}, 1);

    %% 2. Compute RDCI (reliability metric) following Eqs. (6)-(14)
    all_RDCI = cell(M, 1);
    for u = 1:M
        Fu = clusterings{u};
        num_clusters_u = size(Fu, 2);
        all_RDCI{u} = zeros(1, num_clusters_u);
        
        for i = 1:num_clusters_u
            Cui = Fu(:, i);
            total_unreliability = 0;
            
            for v = 1:M
                if u == v, continue; end
                Fv = clusterings{v};
                % Compute Shannon-entropy-based unreliability of cluster Cui w.r.t. Fv
                unr_uv = compute_unreliability(Cui, Fv);
                total_unreliability = total_unreliability + unr_uv;
            end
            
            % Eqs. (13) and (14)
            avg_unr = total_unreliability / (M - 1);
            all_RDCI{u}(i) = exp(-phi * avg_unr); 
        end
    end

    %% 3. Build reliability-weighted fuzzy co-association matrix (RBWFCo), Eq. (16)
    % RBWFCo is an N x N similarity matrix
    RBWFCo = zeros(N, N);
    
    % Accumulate reliability-weighted contributions across base clusterings
    weighted_F_sum = zeros(N, N);
    for m = 1:M
        Fm = clusterings{m};
        RDCI_m = all_RDCI{m};
        % Eq. (16): sum_t RDCI_t * (membership_i * membership_j) = F * diag(RDCI) * F'
        weighted_F_sum = weighted_F_sum + (Fm * diag(RDCI_m) * Fm');
    end
    RBWFCo = weighted_F_sum / M;
    
    % Set diagonal entries to 1
    RBWFCo = RBWFCo - diag(diag(RBWFCo)) + eye(N);

    %% 4. Consensus function: average-linkage hierarchical clustering
    % Convert similarity matrix to distance matrix
    distMat = 1 - RBWFCo;
    distMat = max(distMat, 0); 
    distMat = (distMat + distMat') / 2; % Enforce symmetry
    
    % Convert to condensed distance vector for linkage
    Y = squareform(distMat, 'tovector');
    Z = linkage(Y, 'average');
    finalLabels = cluster(Z, 'maxclust', k);
end

%% Compute cluster unreliability (Eqs. 6, 12, 13)
function unr = compute_unreliability(Cui, Fv)
    num_v = size(Fv, 2);
    S_uv = zeros(1, num_v);
    
    % Compute similarity between Cui and each cluster Cvj in Fv (Eqs. 6 and 7)
    sum_Cui = sum(Cui);
    for j = 1:num_v
        Cvj = Fv(:, j);
        sum_Cvj = sum(Cvj);
        % Fuzzy set correlation r
        if sum_Cui == 0 || sum_Cvj == 0
            r = 0;
        else
            r = 1 - 0.5 * sum(abs(Cui/sum_Cui - Cvj/sum_Cvj));
        end
        S_uv(j) = (1 + r) / 2;
    end
    
    % Normalize similarities (Eq. 12)
    sum_S = sum(S_uv);
    if sum_S == 0
        unr = 0;
    else
        NS = S_uv / sum_S;
        NS(NS <= 0) = 1e-10; % Avoid log(0)
        unr = -sum(NS .* log(NS)); % Shannon entropy
    end
end