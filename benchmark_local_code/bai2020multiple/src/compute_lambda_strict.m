function lambda = compute_lambda_strict(baseClsSegs, bcs)
    [N, M] = size(bcs);
    lambda = ones(N, M); 
    % Assign uniform reliability weights when original feature coordinates are unavailable.
end