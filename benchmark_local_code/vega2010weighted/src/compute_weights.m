function weights = compute_weights(clusterings, mode)
    [n, m] = size(clusterings);
    % Compute partition-level validity scores via mean pairwise kernel similarity (CLK weighting, Eq. 3)
    PVIs = zeros(m, 1);
    for i = 1:m
        sim_sum = 0;
        for j = 1:m
            if i ~= j
                sim_sum = sim_sum + wpck_kernel(clusterings(:,i), clusterings(:,j));
            end
        end
        PVIs(i) = sim_sum / (m-1); % Mean kernel similarity to all other partitions
    end
    
    Aj = sum(PVIs);
    % Compute entropy H(Ij)
    phi = PVIs / (Aj + eps);
    H = -sum(phi .* log(phi + eps));
    
    % Eq. (3): omega_i = H * (1 - |PVI_i - Mean(PVI)|)
    weights = H * (1 - abs(PVIs - Aj/m));
    weights = weights / sum(weights); % Normalize weights
end