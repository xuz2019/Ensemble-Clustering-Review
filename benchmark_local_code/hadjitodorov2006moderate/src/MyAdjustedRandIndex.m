function ari = MyAdjustedRandIndex(p1, p2)
    % Ensure inputs are column vectors
    p1 = p1(:); p2 = p2(:);
    n = length(p1);
    
    % Remap labels to contiguous indices 1..K
    [~, ~, u1] = unique(p1);
    [~, ~, u2] = unique(p2);
    k1 = max(u1);
    k2 = max(u2);
    
    % Build contingency table: Nij is the overlap count between cluster i in p1 and cluster j in p2
    Nij = zeros(k1, k2);
    for i = 1:n
        Nij(u1(i), u2(i)) = Nij(u1(i), u2(i)) + 1;
    end
    
    % Compute pairwise combination sums for ARI
    % sum(C(n_ij, 2))
    sum_nij = sum(sum(Nij .* (Nij - 1) / 2));
    
    % sum(C(a_i, 2)) and sum(C(b_j, 2))
    ai = sum(Nij, 2);
    bj = sum(Nij, 1);
    sum_ai = sum(ai .* (ai - 1) / 2);
    sum_bj = sum(bj .* (bj - 1) / 2);
    
    % Expected index
    expected_index = (sum_ai * sum_bj) / (n * (n - 1) / 2);
    
    % Max index
    max_index = 0.5 * (sum_ai + sum_bj);
    
    % Compute ARI
    den = max_index - expected_index;
    if den == 0
        ari = 0;
    else
        ari = (sum_nij - expected_index) / den;
    end
end