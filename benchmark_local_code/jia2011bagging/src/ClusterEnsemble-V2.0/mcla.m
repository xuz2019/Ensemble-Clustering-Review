% function cl = mcla(cls,k)
%
% DESCRIPTION
%  Performs MCLA for CLUSTER ENSEMBLES
%
% Copyright (c) 1998-2011 by Alexander Strehl

function cl = mcla(cls,k)

disp('CLUSTER ENSEMBLES using MCLA');

if ~exist('k'),
   k = max(max(cls));
end;

[~, n] = size(cls);

disp('mcla: preparing graph for meta-clustering');
clb = clstoclbs(cls);
cl_lab = clcgraph(clb,k,'simbjac');
num_meta_clusters = max(cl_lab);
clb_cum = zeros(num_meta_clusters, n);
for i=1:max(cl_lab),
   matched_clusters = find(cl_lab==i);

   if ~isempty(matched_clusters)
        % Average membership vectors for matched clusters
        clb_cum(i,:) = mean(clb(matched_clusters,:), 1);
    else
        % Fill empty meta-clusters with zeros to prevent NaN propagation
        clb_cum(i,:) = 0; 
   end
   
end;
cl = clbtocl(clb_cum);

