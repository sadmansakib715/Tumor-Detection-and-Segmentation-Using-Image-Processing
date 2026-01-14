
close all;
clc;
fprintf('=== SINGLE IMAGE BRAIN TUMOR SEGMENTATION ANALYSIS ===\n');

%% Step 1: Select Image and Ground Truth Mask
% Prompt user to select the MRI image
[image_file, image_path] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp'}, 'Select MRI Image',"D:\L4T1\BME 404\Project 404\Files\Statistical\Image_Dir");
if image_file == 0
    fprintf('Image selection cancelled. Exiting.\n');
    return;
end
original_image = imread(fullfile(image_path, image_file));
fprintf('-> Loaded Image: %s\n', image_file);

% Prompt user to select the corresponding ground truth mask
% [mask_file, mask_path] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp'}, 'Select Ground Truth Mask');
% if mask_file == 0
%     fprintf('Mask selection cancelled. Exiting.\n');
%     return;
% end
ground_truth_mask = BW;
%fprintf('-> Loaded Mask: %s\n', mask_file);


%% Step 2: Preprocessing and Segmentation (Your Algorithm)
if size(original_image, 3) == 3
    original_image = rgb2gray(original_image);
end
if size(ground_truth_mask, 3) == 3
    ground_truth_mask = rgb2gray(ground_truth_mask);
end
original_image = im2double(original_image);
%ground_truth_mask = imbinarize(ground_truth_mask); % Ensure mask is binary

Total_area=[];
thres=[];
ct=1;
for i=1:-.05:0
    bw=imbinarize(original_image,i);
    stats=regionprops(bw,'Area');
    Total_area(ct)=sum([stats.Area],"all");
    thres(ct)=i;
    ct=ct+1;
end

Norm_Area=Total_area/max(Total_area(:));
target_y = 0.25;


[~, index_of_closest] = min(abs(Norm_Area - target_y));


up_thres = thres(index_of_closest);

target_y = 0.02;


[~, index_of_closest] = min(abs(Norm_Area - target_y));


down_thres = thres(index_of_closest);


target_y = 0.15;


[~, index_of_closest] = min(abs(Norm_Area - target_y));


mid_thres = thres(index_of_closest);
predicted_thres=(up_thres+2*down_thres+1*mid_thres)/5;


% Your segmentation logic
%predicted_thres = graythresh(original_image) * 0.9;
win_size = 10;
filtered_image = medfilt2(original_image, [win_size, win_size]);
h = fspecial("average", win_size);
enhanced_image = imfilter(filtered_image, h);
bw = imbinarize(enhanced_image, predicted_thres);
h = ones(4);
bw = imdilate(bw, h);
bw2 = bwpropfilt(bw, 'Area', [500, 25000]);
h = ones(2);
bw1 = imerode(bw2, h); % This is your algorithm's output
[bw_out,properties]=filterRegionsModified(bw1,100);


%% Step 3: Calculate and Display Metrics
% Calculate metrics for the single pair
metrics = calculateSegmentationMetrics(bw_out, ground_truth_mask);
metrics.Filename = image_file;

fprintf('\n--- ANALYSIS FOR: %s ---\n', image_file);
fprintf('IoU (Jaccard): %.4f\n', metrics.IoU);
fprintf('Dice Coefficient:  %.4f\n', metrics.Dice);
fprintf('Accuracy:        %.4f\n', metrics.Accuracy);
fprintf('Precision:       %.4f\n', metrics.Precision);
fprintf('Recall:          %.4f\n', metrics.Recall);
fprintf('------------------------------------\n');


% %% Step 4: Visualize Results
% % Create a side-by-side comparison figure
% figure('Name', 'Segmentation Results', 'NumberTitle', 'off');
% subplot(1, 3, 1);
% imshow(original_image);
% title('Original MRI Image');
% 
% subplot(1, 3, 2);
% imshow(ground_truth_mask);
% title('Ground Truth Mask');
% 
% subplot(1, 3, 3);
% imshow(bw_out);
% title('Predicted Mask');
% 
% % Create a second figure with outlines overlaid on the original image
% figure('Name', 'Outline Comparison', 'NumberTitle', 'off');
% imshow(original_image);
% hold on;
% visboundaries(ground_truth_mask, 'Color', 'green', 'LineWidth', 2, 'LineStyle', '--');
% visboundaries(bw_out, 'Color', 'red', 'LineWidth', 2);
% hold off;
% legend('Ground Truth', 'Predicted');
% title('Prediction vs. Ground Truth');


%% Step 5: Append Results to an Excel File
excel_filename = 'single_analysis_log.xlsx';
results_table = struct2table(metrics);

try
    if ~exist(excel_filename, 'file')
        % If the file doesn't exist, create it with headers
        writetable(results_table, excel_filename, 'Sheet', 1);
        fprintf('\n✅ Created new log file and saved results to: %s\n', excel_filename);
    else
        % If the file exists, append the new row without headers
        writetable(results_table, excel_filename, 'Sheet', 1, 'WriteMode', 'append', 'WriteVariableNames', false);
        fprintf('\n✅ Appended results to existing log file: %s\n', excel_filename);
    end
catch ME
    fprintf('\n❌ Error saving to Excel: %s\n', ME.message);
end



function [BW_out, properties] = filterRegionsModified(BW_in, tolerance)

    if nargin < 2
        tolerance = 100;
    end
    
    all_region_props = regionprops(BW_in, 'MajorAxisLength', 'MinorAxisLength', 'PixelIdxList');
    
    major_axis_lengths = [all_region_props.MajorAxisLength];
    minor_axis_lengths = [all_region_props.MinorAxisLength];
    
    indices_to_keep = (major_axis_lengths >= 28 & major_axis_lengths <= 250) & ...
        (minor_axis_lengths >= 25 & minor_axis_lengths <= 250) & ...
        (abs(major_axis_lengths - minor_axis_lengths) < tolerance);
    
    BW_out = false(size(BW_in));
    
    if any(indices_to_keep)
        pixel_indices_to_keep = vertcat(all_region_props(indices_to_keep).PixelIdxList);
        BW_out(pixel_indices_to_keep) = true;
    end
    
    if nargout > 1
        properties = regionprops(BW_out, {'Area', 'Eccentricity', 'EquivDiameter', 'EulerNumber', 'MajorAxisLength', 'MinorAxisLength', 'Orientation', 'Perimeter'});
    else
        properties = [];
    end

end
