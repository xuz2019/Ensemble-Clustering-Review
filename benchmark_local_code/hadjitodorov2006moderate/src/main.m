function [results1, D_np3] = main(clusterings, M, k)

    % 1. Generate consensus partition via pairwise co-association and average linkage
    [bcs, baseClsSegs] = getAllSegs(clusterings);
    CA = getCA(baseClsSegs, M);
    s = squareform(CA - diag(diag(CA)),'tovector');
    d = 1 - s;
    results1 = cluster(linkage(d,'average'),'maxclust',k);
    
    % 2. Compute diversity measure D_np3 (Eqs. 11-13) via ARI with consensus partition
    ar_vals = zeros(M, 1);
    for i = 1:M
        ar_vals(i) = MyAdjustedRandIndex(clusterings(:,i), results1);
    end
    
    D_np1 = mean(1 - ar_vals);        % Mean diversity
    D_np2 = std(1 - ar_vals);         % Standard deviation of diversity
    D_np3 = 0.5 * (1 - D_np1 + D_np2); % Combined diversity measure

end

