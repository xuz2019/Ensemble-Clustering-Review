function obj = compute_objective(P_star, ensemble, weights)
    % Compute weighted kernel similarity objective across ensemble members (Section 3.3)
    m = length(weights);
    obj = 0;
    for i = 1:m
        % Compute normalized kernel similarity with base partition i
        sim = wpck_kernel(P_star, ensemble(:, i)); 
        obj = obj + weights(i) * sim;
    end
end