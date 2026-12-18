function aligned = hungarian_relabel(target, reference, k)
    % Build mismatch cost matrix between target clusters and reference clusters
    cost_mat = zeros(k, k);
    valid_idx = find(target > 0); % Consider only samples drawn in the current round
    
    for i = 1:k
        for j = 1:k
            % Cost: number of samples in target cluster j not in reference cluster i
            cost_mat(i,j) = sum(target(valid_idx) == j & reference(valid_idx) ~= i);
        end
    end
    
    % Solve minimum-cost assignment via Hungarian algorithm
    assignment = matchpairs(cost_mat, 1);
    
    aligned = zeros(size(target));
    for p = 1:size(assignment, 1)
        ref_lab = assignment(p, 1);
        tar_lab = assignment(p, 2);
        aligned(target == tar_lab) = ref_lab;
    end
end