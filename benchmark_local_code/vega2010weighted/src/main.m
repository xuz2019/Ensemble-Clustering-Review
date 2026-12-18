function [consensus_partition] = main(clusterings, M, k)
    % clusterings: n x M matrix of base partitions
    % M: Number of partitions
    % k: Target number of clusters
    
    [n, M_actual] = size(clusterings);
    
    %% Step 1: Compute partition weights (CLK mode)
    weights = compute_weights(clusterings, 'CLK'); 

    %% Step 2: Initialize partition and normalize labels to 1:k
    init_idx = randi(M_actual);
    current_partition = clusterings(:, init_idx);
    
    % Map initial partition labels to contiguous integers starting at 1
    [~, ~, current_partition] = unique(current_partition);
    
    % Reassign labels exceeding k uniformly within 1:k
    if max(current_partition) > k
        current_partition(current_partition > k) = randi(k, sum(current_partition > k), 1);
    end

    best_partition = current_partition;
    best_energy = compute_objective(best_partition, clusterings, weights);
    
    %% Step 3: Simulated annealing for consensus partition optimization
    % Annealing schedule parameters (Section 4.3)
    T0 = 100.0;
    beta = 0.98;
    rMax = 10000;
    T_min = 1e-4;
    % T0 = 10.0;
    % beta = 0.90;
    % rMax = 2000;
    % T_min = 1e-2;
    
    T = T0;
    
    for r = 1:rMax
        % Generate neighbor partition by perturbing 1% of samples
        new_partition = current_partition;
        change_idx = randperm(n, max(1, round(n * 0.01)));
        
        % Assign new labels within [1, k]
        new_partition(change_idx) = randi(k, length(change_idx), 1);
        
        % Evaluate objective value of candidate partition
        new_energy = compute_objective(new_partition, clusterings, weights);
        
        % Metropolis acceptance criterion
        delta_e = new_energy - best_energy;
        if delta_e > 0 || rand < exp(delta_e / T)
            current_partition = new_partition;
            if new_energy > best_energy
                best_energy = new_energy;
                best_partition = new_partition;
            end
        end
        
        % Exponential cooling
        T = T * beta;
        if T < T_min, break; end
    end
    
    % Remap final labels to consecutive integers
    [~, ~, consensus_partition] = unique(best_partition);
end