function [best_labels] = main(clusterings, M, k_target)
% clusterings: [N, H] matrix of base partitions
% M: Ensemble size
% k_target: Target number of clusters

[N, H] = size(clusterings);

% 1. Handle missing labels (encoded as 0 or NaN; standardized to 0)
clusterings(isnan(clusterings)) = 0;

% Map observed cluster labels in each base partition to 1:K_j
K_j = zeros(1, H);
for j = 1:H
    unique_labels = unique(clusterings(:,j));
    unique_labels(unique_labels==0) = []; % Exclude missing-label marker
    K_j(j) = length(unique_labels);
    [~, ~, temp_labels] = unique(clusterings(:,j));
    if any(clusterings(:,j) == 0)
        clusterings(:,j) = temp_labels - 1; % Preserve 0 for missing entries
    else
        clusterings(:,j) = temp_labels;
    end
end

max_iter = 150;
tol = 1e-6;
best_loglik = -inf;
best_labels = ones(N, 1);

num_runs = 20; 

for run = 1:num_runs
    % --- 2. Random parameter initialization ---
    % alpha: Mixture component prior probabilities
    alpha = rand(1, k_target);
    alpha = alpha / sum(alpha);
    
    % theta: Conditional multinomial distributions (Eqs. 3 & 4)
    theta = cell(1, H);
    for j = 1:H
        % Each row gives cluster m's label distribution in partition j
        t = rand(k_target, K_j(j));
        theta{j} = t ./ sum(t, 2);
    end
    
    prev_loglik = -inf;
    
    for iter = 1:max_iter
        % --- 3. E-step (Eq. 7) ---
        % Compute posterior responsibilities for each mixture component
        E_z = zeros(N, k_target);
        log_prob = zeros(N, k_target);
        
        for m = 1:k_target
            l_comp = log(alpha(m) + 1e-12);
            for j = 1:H
                idx_present = clusterings(:, j) > 0; % Observed entries only
                labels = clusterings(idx_present, j);
                % Missing entries contribute zero to log-likelihood
                l_comp_j = zeros(N, 1);
                l_comp_j(idx_present) = log(theta{j}(m, labels)' + 1e-12);
                l_comp = l_comp + l_comp_j;
            end
            log_prob(:, m) = l_comp;
        end
        
        % Log-sum-exp normalization for numerical stability
        max_lp = max(log_prob, [], 2);
        prob_normalized = exp(log_prob - max_lp);
        sum_p = sum(prob_normalized, 2);
        E_z = prob_normalized ./ sum_p;
        
        % Log-likelihood convergence check
        loglik = sum(log(sum_p) + max_lp);
        if abs(loglik - prev_loglik) < tol, break; end
        prev_loglik = loglik;
        
        % --- 4. M-step (Eq. 8) ---
        sum_Ez = sum(E_z, 1);
        alpha = sum_Ez / N;
        
        for j = 1:H
            for m = 1:k_target
                % Update theta using observed entries in partition j
                for k = 1:K_j(j)
                    mask = (clusterings(:, j) == k);
                    if any(mask)
                        theta{j}(m, k) = (E_z(mask, m)' * ones(sum(mask), 1)) / (sum_Ez(m) + 1e-12);
                    else
                        theta{j}(m, k) = 1/K_j(j); % Uniform fallback for unobserved label
                    end
                end
                % Normalize conditional distribution
                theta{j}(m, :) = theta{j}(m, :) / (sum(theta{j}(m, :)) + 1e-12);
            end
        end
    end
    
    if loglik > best_loglik
        best_loglik = loglik;
        [~, best_labels] = max(E_z, [], 2);
    end
end
end