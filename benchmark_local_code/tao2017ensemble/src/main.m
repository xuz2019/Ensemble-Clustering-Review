function [result_label] = main(clusterings, M, k)
    % clusterings: n x M matrix of base partitions
    % M: Ensemble size
    % k: Number of clusters
    
    % --- 1. Parameter initialization (Section 4 defaults) ---
    lambda1 = 1;      
    lambda2 = 0.01;   
    
    % Single-view ensemble configuration (m = 1)
    m = 1; 
    [n, ~] = size(clusterings);
    
    % --- 2. Compute co-association matrix S (Eq. 1) ---
    S = cell(m, 1);
    for v = 1:m
        S{v} = compute_co_association(clusterings);
    end
    
    % --- 3. Variable initialization ---
    J = zeros(n, n);
    Z = zeros(n, n);
    Lambda = zeros(n, n);
    E = cell(m, 1);
    Y = cell(m, 1);
    for v = 1:m
        E{v} = zeros(n, n);
        Y{v} = zeros(n, n);
    end
    
    % Initialize spectral embedding H with k orthonormal columns
    [H, ~, ~] = svd(randn(n, k), 'econ');
    w = zeros(n, 1);
    
    mu = 1e-3;
    mu_max = 1e10;
    rho = 1.1;
    epsilon = 1e-6;
    max_iter = 100;
    
    % --- 4. ADMM optimization loop (Algorithm 1) ---
    for t = 1:max_iter
        % Step A: Update J via singular value thresholding (SVT)
        temp_J = Z + Lambda / mu;
        [U, Sigma, V] = svd(temp_J, 'econ');
        diagS = diag(Sigma);
        th = lambda1 / mu;
        diagS = max(diagS - th, 0);
        J = U * diag(diagS) * V';
        
        % Step B: Update Z via linearized gradient step
        % Compute pairwise squared Euclidean distance matrix P_ij = ||h_i - h_j||^2
        diagHH = sum(H.^2, 2);
        P = bsxfun(@plus, diagHH, diagHH') - 2 * (H * H');
        
        % Compute gradient F
        F = P / (2 * mu);
        Sum_Sv_t_Sv = zeros(n, n);
        for v = 1:m
            % Constraint residual: S{v}*Z + E{v} = S{v} + H*H'
            diff_v = S{v} * Z + E{v} - S{v} - H * H' - Y{v} / mu;
            F = F + S{v}' * diff_v;
            Sum_Sv_t_Sv = Sum_Sv_t_Sv + S{v}' * S{v};
        end
        F = F + (Z - J + Lambda / mu) + (Z * ones(n, 1) - 1 + w / mu) * ones(1, n);
        
        % Linearization step size eta and non-negative projection
        eta = norm(Sum_Sv_t_Sv, 'fro') + 1 + n; 
        Z = max(Z - F / eta, 0);
        
        % Step C: Update E{v} via soft thresholding
        for v = 1:m
            temp_E = S{v} - S{v} * Z + H * H' + Y{v} / mu;
            E{v} = max(abs(temp_E) - lambda2 / mu, 0) .* sign(temp_E);
        end
        
        % Step D: Update H via smallest k eigenvectors of the Laplacian Lz
        Dz = diag(sum(Z, 2));
        Lz = Dz - (Z + Z')/2; 
        [V_spec, D_spec] = eig(Lz);
        [~, ind] = sort(diag(D_spec), 'ascend');
        H = V_spec(:, ind(1:k));
        
        % Step E: Update Lagrange multipliers
        for v = 1:m
            Y{v} = Y{v} + mu * (S{v} - S{v} * Z - E{v} + H * H');
        end
        Lambda = Lambda + mu * (Z - J);
        w = w + mu * (Z * ones(n, 1) - 1);
        
        % Update penalty parameter mu
        mu = min(mu * rho, mu_max);
        
        % Convergence check on primal residual Z - J
        if t > 1 && norm(Z - J, 'inf') < epsilon
            break;
        end
    end
    
    % --- 5. Final clustering via k-means on H ---
    result_label = kmeans(H, k, 'MaxIter', 100, 'Replicates', 10);
end

% Compute co-association matrix via sparse indicator products
function S = compute_co_association(clusterings)
    [n, r] = size(clusterings);
    S = zeros(n, n);
    for i = 1:r
        % Map labels of partition i to contiguous indices
        [~, ~, label_idx] = unique(clusterings(:, i));
        % Build sparse cluster indicator matrix G
        G = sparse(1:n, label_idx, 1, n, max(label_idx));
        % Accumulate co-membership matrix G*G'
        S = S + full(G * G');
    end
    S = S / r;
end