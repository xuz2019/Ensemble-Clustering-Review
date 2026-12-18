function labels = nsc_strict(W, k)
    n = size(W, 1);
    D = diag(sum(W, 2));
    % Normalized Laplacian: L = I - D^(-1/2) * W * D^(-1/2)
    D_half = diag(1./sqrt(diag(D) + eps));
    L = eye(n) - D_half * W * D_half;
    
    % Compute the k eigenvectors corresponding to the smallest eigenvalues
    [V, ~] = eigs(L, k, 'smallestreal');
    
    % Row-normalize eigenvectors onto the unit sphere (NJW normalization)
    V_norm = bsxfun(@rdivide, V, sqrt(sum(V.^2, 2) + eps));
    
    % Partition rows via k-means
    labels = kmeans(V_norm, k, 'Replicates', 5);
end