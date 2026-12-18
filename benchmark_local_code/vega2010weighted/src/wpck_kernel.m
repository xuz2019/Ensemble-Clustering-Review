function sim = wpck_kernel(P1, P2)
    % Normalized partition kernel \tilde{k}(Pi, Pj)
    % P1, P2: n x 1 cluster label vectors
    
    k11 = compute_k(P1, P1);
    k22 = compute_k(P2, P2);
    k12 = compute_k(P1, P2);
    
    % Eq. (8): \tilde{k} = k(P1, P2) / sqrt(k(P1,P1) * k(P2,P2))
    sim = k12 / sqrt(k11 * k22);
end

function k_val = compute_k(Pi, Pj)
    % Unnormalized partition kernel k(Pi, Pj) evaluated from cluster overlaps (Section 3.2, Eq. 9)
    n = length(Pi);
    uP = unique(Pi);
    uQ = unique(Pj);
    
    k_val = 0;
    % Accumulate normalized squared overlap across all cluster pairs
    for i = 1:length(uP)
        cluster_i = (Pi == uP(i));
        size_i = sum(cluster_i);
        for j = 1:length(uQ)
            cluster_j = (Pj == uQ(j));
            size_j = sum(cluster_j);
            
            % Cluster intersection size
            overlap = sum(cluster_i & cluster_j);
            if overlap > 0
                % Contribution proportional to overlap^2 / (|C_i| * |C_j|)
                k_val = k_val + (overlap^2) / (size_i * size_j);
            end
        end
    end
end