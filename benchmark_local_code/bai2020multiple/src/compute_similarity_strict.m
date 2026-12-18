function W = compute_similarity_strict(baseClsSegs)
    % baseClsSegs: nCls x N cluster-sample membership matrix
    % Compute pairwise cluster intersection sizes
    intersection = full(baseClsSegs * baseClsSegs'); 
    sz = sum(baseClsSegs, 2);
    
    % Compute Jaccard similarity between base clusters
    W = intersection ./ (bsxfun(@plus, sz, sz') - intersection + eps);
    W = W - diag(diag(W)); % Zero out diagonal entries
end