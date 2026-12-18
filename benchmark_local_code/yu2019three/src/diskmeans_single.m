function [core, fringe] = diskmeans_single(data, K, alpha, beta)
    % Three-way k-means clustering (Algorithm 1)
    % alpha, beta: Distance thresholds for core and fringe regions
    [idx, centers] = kmeans(data, K);
    dists = pdist2(data, centers);
    
    core = cell(K, 1);
    fringe = cell(K, 1);
    
    for j = 1:K
        % Assign points within distance alpha to core, and in [alpha, beta] to fringe
        core{j} = find(dists(:,j) < alpha);
        fringe{j} = find(dists(:,j) >= alpha & dists(:,j) <= beta);
    end
end