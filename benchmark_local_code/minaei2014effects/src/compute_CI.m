function CI = compute_CI(history)
    % Consistency index (Eq. 4): CI(x) = Max_Frequency_of_Label / Total_Appearances
    [N, ~] = size(history);
    CI = zeros(N, 1);
    
    for i = 1:N
        row_labels = history(i, history(i, :) > 0); % Labels assigned to sample i across rounds
        if isempty(row_labels)
            CI(i) = 0;
        else
            % Relative frequency of the most frequent label
            counts = histcounts(row_labels, 1:max(row_labels)+2);
            CI(i) = max(counts) / length(row_labels);
        end
    end
end