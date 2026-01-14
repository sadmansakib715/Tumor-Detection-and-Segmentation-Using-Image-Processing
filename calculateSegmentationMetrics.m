function metrics = calculateSegmentationMetrics(predicted_mask, ground_truth_mask)
    % Ensure masks are logical for calculations
    predicted_mask = logical(predicted_mask);
    ground_truth_mask = logical(ground_truth_mask);

    % Calculate TP, FP, FN, TN
    TP = sum(predicted_mask & ground_truth_mask, 'all');
    FP = sum(predicted_mask & ~ground_truth_mask, 'all');
    FN = sum(~predicted_mask & ground_truth_mask, 'all');
    TN = sum(~predicted_mask & ~ground_truth_mask, 'all');
    
    % Add a small epsilon to denominators to avoid division by zero
    eps = 1e-6;

    % Calculate Metrics
    metrics.IoU = TP / (TP + FP + FN + eps);
    metrics.Dice = (2 * TP) / (2 * TP + FP + FN + eps);
    metrics.Accuracy = (TP + TN) / (TP + TN + FP + FN + eps);
    metrics.Precision = TP / (TP + FP + eps);
    metrics.Recall = TP / (TP + FN + eps);
end