function [best_k] = modelSelection(X, k_range)
% Compute entropy-based model selection score s(k) (Eqs. 3 and 4)
    scores = zeros(length(k_range), 1);
    for idx = 1:length(k_range)
        k = k_range(idx);
        % Run NMF to obtain factor matrix P, then evaluate row-normalized entropy:
        % P_hat = P ./ sum(P, 2);
        % e_j = - (1/log(k)) * sum(P_hat .* log(P_hat));
        % scores(idx) = 1 - mean(e_j);
    end
    [~, max_idx] = max(scores);
    best_k = k_range(max_idx);
end