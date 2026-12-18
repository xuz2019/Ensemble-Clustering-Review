function D_np3 = compute_diversity_Dnp3(partitions, P_star)
    L = size(partitions, 2);
    ar_vals = zeros(L, 1);
    
    % Compute Adjusted Rand Index between each base partition and consensus P*
    for i = 1:L
        ar_vals(i) = MyAdjustedRandIndex(partitions(:,i), P_star);
    end
    
    % D_np1: mean individual diversity
    D_np1 = mean(1 - ar_vals);
    
    % D_np2: standard deviation of individual diversity
    D_np2 = std(1 - ar_vals);
    
    % D_np3: combined diversity measure
    D_np3 = 0.5 * (1 - D_np1 + D_np2);
end