function [final_labels] = main(data, M, k)
    % Inputs:
    % data: d x n data matrix (each column is a sample)
    % M: ensemble size (number of base clusterings)
    % k: target number of clusters
    
    [d, n] = size(data);
    epsilon = 0.2; % Distortion parameter
    
    % Compute projected dimension d' via the Johnson-Lindenstrauss lemma:
    % d' >= c * log(n) / epsilon^2
    d_prime = ceil(4 * log(n) / (epsilon^2)); 
    if d_prime >= d, d_prime = floor(d/2); end % Ensure dimensionality reduction

    cum_M = zeros(n, n); % Cumulative similarity matrix M^C
    fuzziness = 1.1; % Fuzziness exponent for FCM

    % --- Steps 2-6: Generate base clusterings and aggregate ---
    for t = 1:M
        % Generate normal random projection matrix and project data
        R = (1/sqrt(d_prime)) * randn(d_prime, d); 
        Dt = R * data; 
        
        % Apply fuzzy c-means (FCM); output U has size k x n
        options = [fuzziness; 100; 1e-5; 0];
        [~, U] = fcm(Dt', k, options);
        
        % Compute fuzzy similarity matrix using algebraic product t-norm:
        % Mt(i,j) = sum_{s=1}^k (U_si * U_sj)
        Mt = U' * U; 
        
        % Accumulate similarity matrix
        cum_M = cum_M + Mt;
    end
    
    % Compute average similarity matrix M^C
    MC = cum_M / M;
    
    % Consensus clustering: apply FCM to the rows of MC as feature vectors
    [~, U_final] = fcm(MC, k, options);
    
    % Convert fuzzy memberships to hard labels using the fuzzy-max rule (Eq. 4)
    [~, final_labels] = max(U_final, [], 1);
    final_labels = final_labels'; % Return column vector
end