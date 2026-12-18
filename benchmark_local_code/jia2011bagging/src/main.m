function [final_consensus] = main(clusterings, Num, k)
    % Inputs:
    % clusterings: n x H matrix of base clusterings
    % Num: number of selected ensemble members
    % k: target number of clusters
    
    [n, H] = size(clusterings);
    T = 1; % Number of bagging iterations
    
    % Store relevance scores across T iterations: Rank = 1 - NMI(Pi, P*) (Eq. 1)
    all_ranks = zeros(T, H);
    
    % --- Step 1: Rank base clusterings via bagging (Algorithm 2) ---
    for t = 1:T
        % 1. Sample H/2 members with replacement
        subset_idx = randsample(H, floor(H/2), true);
        sub_clusterings = clusterings(:, subset_idx);
        
        % 2. Build temporary consensus partition P* (use MCLA for n > 2000, else CSPA)
        if n > 2000
            temp_consensus = mcla(sub_clusterings', k); 
        else
            temp_consensus = cspa(sub_clusterings', k); 
        end
        
        % 3. Evaluate relevance of each member Pi against P* via 1 - NMI
        for i = 1:H
            nmi_val = computeNMI(clusterings(:, i), temp_consensus);
            all_ranks(t, i) = 1 - nmi_val; 
        end
    end
    
    % --- Step 2: Aggregate average rank RC(final) across iterations (Eq. 8) ---
    RC_final = mean(all_ranks, 1);
    
    % --- Step 3: Select the top Num members with lowest rank (highest NMI) ---
    [~, sorted_idx] = sort(RC_final, 'ascend'); 
    selected_indices = sorted_idx(1:Num);
    
    % --- Step 4: Generate final consensus partition from selected subset (Algorithm 3) ---
    selected_clusterings = clusterings(:, selected_indices);
    if n > 2000
        final_consensus = mcla(selected_clusterings', k);
    else
        final_consensus = cspa(selected_clusterings', k);
    end
end