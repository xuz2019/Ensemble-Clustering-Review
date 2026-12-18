function nmi = computeNMI(L1, L2)
    % Compute Normalized Mutual Information (Eq. 2), supporting unequal cluster counts
    
    % Remap labels to contiguous indices 1..k
    [~, ~, L1] = unique(L1);
    [~, ~, L2] = unique(L2);
    
    n = length(L1);
    k1 = max(L1);
    k2 = max(L2);
    
    % 1. Build k1 x k2 contingency matrix
    confMat = zeros(k1, k2);
    for i = 1:n
        confMat(L1(i), L2(i)) = confMat(L1(i), L2(i)) + 1;
    end
    
    % 2. Compute Mutual Information: sum(n_hl * log2((n * n_hl) / (n_h * n_l)))
    n_h = sum(confMat, 2); % Row sums (cluster sizes in L1)
    n_l = sum(confMat, 1); % Column sums (cluster sizes in L2)
    
    MI = 0;
    for h = 1:k1
        for l = 1:k2
            if confMat(h, l) > 0
                MI = MI + confMat(h, l) * log2( (n * confMat(h, l)) / (n_h(h) * n_l(l)) );
            end
        end
    end
    
    % 3. Compute marginal entropies
    H1 = 0;
    for h = 1:k1
        prob1 = n_h(h) / n;
        H1 = H1 - prob1 * log2(prob1);
    end
    
    H2 = 0;
    for l = 1:k2
        prob2 = n_l(l) / n;
        H2 = H2 - prob2 * log2(prob2);
    end
    
    % 4. Compute Normalized Mutual Information: (MI / n) / sqrt(H1 * H2)
    if H1 == 0 || H2 == 0
        nmi = 0;
    else
        nmi = (MI / n) / sqrt(H1 * H2);
    end
end