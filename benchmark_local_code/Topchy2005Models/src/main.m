function [best_labels] = main(clusterings, M, k_target)
% clusterings: [N, H] matrix with N samples and H base clusterings
% M: Ensemble size (H)
% k_target: Target number of clusters (k)

[N, H] = size(clusterings);

% Map labels in each base partition to consecutive integers starting at 1
for j = 1:H
    [~, ~, clusterings(:,j)] = unique(clusterings(:,j));
end

% Number of clusters K_j in each base clustering
K_j = zeros(1, H);
for j = 1:H
    K_j(j) = max(clusterings(:, j));
end

max_iter = 100;
tol = 1e-6;
best_loglik = -inf;
best_labels = ones(N, 1);

% Multiple EM restarts to mitigate local optima
num_runs = 50; 

for run = 1:num_runs
    % --- 1. Initialization ---
    % Uniform mixture component priors alpha
    alpha = ones(1, k_target) / k_target;
    
    % theta{j}(m, k): probability of label k in partition j given consensus cluster m
    theta = cell(1, H);
    for j = 1:H
        % Randomly initialize and row-normalize with additive offset
        temp_theta = rand(k_target, K_j(j)) + 0.1;
        theta{j} = temp_theta ./ sum(temp_theta, 2);
    end
    
    prev_loglik = -inf;
    
    for iter = 1:max_iter
        % --- 2. E-step: compute posterior probabilities E[z_im] in log space ---
        log_prob = zeros(N, k_target);
        for m = 1:k_target
            % log(alpha_m)
            l_alpha = log(alpha(m) + 1e-10);
            % sum_{j=1 to H} log(theta_{j,m}(y_ij))
            l_theta = zeros(N, 1);
            for j = 1:H
                labels_j = clusterings(:, j);
                % Conditional label probabilities for consensus cluster m in partition j
                current_theta_j_m = theta{j}(m, :);
                l_theta = l_theta + log(current_theta_j_m(labels_j)' + 1e-10);
            end
            log_prob(:, m) = l_alpha + l_theta;
        end
        
        % Log-sum-exp normalization for numerical stability
        max_log_prob = max(log_prob, [], 2);
        exp_prob = exp(log_prob - max_log_prob);
        sum_exp_prob = sum(exp_prob, 2);
        
        E_z = exp_prob ./ sum_exp_prob; % Normalized posterior probabilities
        
        % Compute current log-likelihood
        loglik = sum(log(sum_exp_prob + 1e-10) + max_log_prob);
        
        % Convergence check
        if abs(loglik - prev_loglik) < tol
            break;
        end
        prev_loglik = loglik;
        
        % --- 3. M-step: update model parameters ---
        % Update mixture weights alpha
        sum_Ez = sum(E_z, 1);
        alpha = sum_Ez / N;
        
        % Update multinomial parameters theta
        for j = 1:H
            for m = 1:k_target
                denom = sum_Ez(m) + 1e-10;
                for k = 1:K_j(j)
                    % Sum posterior weights of samples with label k in partition j
                    indicator = (clusterings(:, j) == k);
                    theta{j}(m, k) = sum(E_z(indicator, m)) / denom;
                end
                % Smooth and normalize to sum to 1
                theta{j}(m, :) = (theta{j}(m, :) + 1e-10) / sum(theta{j}(m, :) + 1e-10);
            end
        end
    end
    
    % Retain cluster assignments with the highest log-likelihood
    if loglik > best_loglik
        best_loglik = loglik;
        [~, best_labels] = max(E_z, [], 2);
    end
end
end