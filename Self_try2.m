%% Simplified Brain Tumor Detection using LBP - Bug-Free Version
% This version focuses on reliability and error handling
% Perfect for beginners or when debugging issues

clear all;
close all;
clc;

fprintf('=== SIMPLIFIED BRAIN TUMOR DETECTION ===\n');
fprintf('Using Local Binary Patterns (LBP)\n');
fprintf('=====================================\n\n');

try
    %% Step 1: Load Image
    fprintf('Step 1: Loading MRI image...\n');
    
    % Ask user for input method
    choice = input('Choose: 1=Load file, 2=Use demo image [2]: ');
    if isempty(choice)
        choice = 2;
    end
    
    if choice == 1
        try
            [filename, pathname] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tiff', 'Image Files'}, 'Select MRI Image');
            if filename ~= 0
                original_image = imread(fullfile(pathname, filename));
                fprintf('✓ Loaded: %s\n', filename);
            else
                fprintf('No file selected. Using demo image.\n');
                original_image = create_safe_demo_image();
            end
        catch ME
            fprintf('Error loading file: %s\n', ME.message);
            fprintf('Using demo image instead.\n');
            original_image = create_safe_demo_image();
        end
    else
        original_image = create_safe_demo_image();
        fprintf('✓ Created demo image\n');
    end
    
    % Convert to grayscale and double
    if size(original_image, 3) == 3
        original_image = rgb2gray(original_image);
    end
    original_image = im2double(original_image);
    
    [height, width] = size(original_image);
    fprintf('  Image size: %d x %d pixels\n', height, width);
    
    %% Step 2: Preprocessing
    fprintf('\nStep 2: Preprocessing...\n');
    
    % Noise removal with median filter
    filtered_image = medfilt2(original_image, [10,10]);
    fprintf('✓ Applied median filter\n');
    
    % Contrast enhancement
    enhanced_image = histeq(uint8(filtered_image));
    enhanced_image = double(enhanced_image);
    fprintf('✓ Enhanced contrast\n');
    
    %% Step 3: LBP Feature Extraction
    fprintf('\nStep 3: LBP feature extraction...\n');
    
    % Calculate LBP with error handling
    try
        lbp_features = calculate_safe_lbp(enhanced_image, 1, 8);
        fprintf('✓ LBP features calculated\n');
    catch ME
        fprintf('Error in LBP calculation: %s\n', ME.message);
        fprintf('Using simplified texture analysis...\n');
        lbp_features = enhanced_image; % Fallback
    end
    
    % Calculate LBP histogram
    try
        if ~isequal(lbp_features, enhanced_image)
            lbp_hist = histcounts(lbp_features(:), 0:255) / numel(lbp_features);
        else
            lbp_hist = histcounts(enhanced_image(:), 0:255) / numel(enhanced_image);
        end
        fprintf('✓ LBP histogram calculated\n');
    catch ME
        fprintf('Warning: Could not calculate histogram: %s\n', ME.message);
        lbp_hist = ones(1, 256) / 256; % Uniform distribution as fallback
    end
    
    %% Step 4: Segmentation
    fprintf('\nStep 4: Segmentation...\n');
    
    try
        % Otsu thresholding
        threshold_val = graythresh(uint8(enhanced_image));
        binary_image = imbinarize(enhanced_image/255, threshold_val);
        fprintf('✓ Applied Otsu thresholding (threshold = %.3f)\n', threshold_val);
        
        % Morphological operations
        se = strel('disk', 4);
        cleaned_image = imopen(binary_image, se);
        cleaned_image = imclose(cleaned_image, se);
        fprintf('✓ Applied morphological operations\n');
        
    catch ME
        fprintf('Error in segmentation: %s\n', ME.message);
        fprintf('Using simple thresholding...\n');
        cleaned_image = enhanced_image > (mean(enhanced_image(:)) + std(enhanced_image(:)));
    end
    
    %% Step 5: Tumor Detection
    fprintf('\nStep 5: Tumor detection...\n');
    
    % Initialize results
    tumor_info = [];
    detection_results = struct();
    
    try
        % Find connected components
        [labeled_regions, num_regions] = bwlabel(cleaned_image);
        fprintf('  Found %d regions\n', num_regions);
        
        if num_regions > 0
            % Get region properties
            props = regionprops(labeled_regions, 'Area', 'BoundingBox', 'Centroid');
            
            % Filter regions by size
            min_size = 50;
            max_size = 3000;
            
            tumor_count = 0;
            for i = 1:num_regions
                area = props(i).Area;
                if area >= min_size && area <= max_size
                    tumor_count = tumor_count + 1;
                    
                    % Classify size
                    if area < 200
                        severity = 'Small';
                    elseif area < 1000
                        severity = 'Medium';
                    else
                        severity = 'Large';
                    end
                    
                    % Store tumor info
                    tumor_info(tumor_count) = struct(...
                        'area', area, ...
                        'centroid', props(i).Centroid, ...
                        'bounding_box', props(i).BoundingBox, ...
                        'severity', severity);
                    
                    fprintf('  Tumor %d: Area=%.1f, Severity=%s\n', tumor_count, area, severity);
                end
            end
            
        else
            tumor_count = 0;
        end
        
        % Prepare detection results
        detection_results.num_tumors = tumor_count;
        if tumor_count == 0
            detection_results.status = 'No tumors detected';
            detection_results.total_area = 0;
        else
            detection_results.status = sprintf('%d tumor(s) detected', tumor_count);
            detection_results.total_area = sum([tumor_info.area]);
        end
        
        fprintf('✓ Tumor detection completed\n');
        
    catch ME
        fprintf('Error in tumor detection: %s\n', ME.message);
        detection_results.status = 'Detection failed';
        detection_results.num_tumors = 0;
        detection_results.total_area = 0;
    end
    
    %% Step 6: Visualization
    fprintf('\nStep 6: Creating visualization...\n');
    
    try
        create_safe_visualization(original_image, enhanced_image, lbp_features, ...
                                 cleaned_image, tumor_info, lbp_hist);
        fprintf('✓ Visualization created\n');
    catch ME
        fprintf('Error in visualization: %s\n', ME.message);
        fprintf('Creating basic visualization...\n');
        create_basic_visualization(original_image, tumor_info);
    end
    
    %% Step 7: Results Summary
    fprintf('\n=== RESULTS SUMMARY ===\n');
    fprintf('Status: %s\n', detection_results.status);
    fprintf('Number of tumors: %d\n', detection_results.num_tumors);
    fprintf('Total tumor area: %.1f pixels\n', detection_results.total_area);
    
    if detection_results.num_tumors > 0
        area_percentage = (detection_results.total_area / (height * width)) * 100;
        fprintf('Tumor area percentage: %.2f%%\n', area_percentage);
        
        fprintf('\nTumor details:\n');
        for i = 1:length(tumor_info)
            fprintf('  Tumor %d: %s (%.1f pixels)\n', i, tumor_info(i).severity, tumor_info(i).area);
        end
    end
    
    fprintf('\n=== ANALYSIS COMPLETED ===\n');
    
    % Ask if user wants to save results
    save_choice = input('\nSave results? (y/n) [n]: ', 's');
    if strcmpi(save_choice, 'y')
        try
            timestamp = datestr(now, 'yyyymmdd_HHMMSS');
            filename = sprintf('tumor_analysis_%s.mat', timestamp);
            save(filename, 'original_image', 'enhanced_image', 'lbp_features', ...
                 'cleaned_image', 'tumor_info', 'detection_results');
            fprintf('Results saved to: %s\n', filename);
        catch ME
            fprintf('Could not save results: %s\n', ME.message);
        end
    end
    
catch ME
    fprintf('\n❌ FATAL ERROR: %s\n', ME.message);
    fprintf('Stack trace:\n');
    for i = 1:length(ME.stack)
        fprintf('  %s (line %d)\n', ME.stack(i).name, ME.stack(i).line);
    end
    fprintf('\nTry running the setup script first: setup\n');
end

%% Helper Functions

function demo_image = create_safe_demo_image()
    % Create a simple, reliable demo image
    try
        img_size = 256;
        demo_image = 100 * ones(img_size, img_size);
        
        % Add brain-like region
        [X, Y] = meshgrid(1:img_size, 1:img_size);
        center = img_size/2;
        brain_mask = ((X-center)/80).^2 + ((Y-center)/90).^2 < 1;
        demo_image(brain_mask) = 120;
        
        % Add tumor-like regions
        tumor1 = ((X-180)/15).^2 + ((Y-120)/20).^2 < 1;
        tumor2 = ((X-100)/10).^2 + ((Y-180)/15).^2 < 1;
        demo_image(tumor1) = 200;
        demo_image(tumor2) = 180;
        
        % Add some noise
        demo_image = demo_image + 10*randn(img_size, img_size);
        demo_image(demo_image < 0) = 0;
        demo_image(demo_image > 255) = 255;
        
    catch
        % Ultimate fallback
        demo_image = 128 * ones(256, 256);
        demo_image(100:150, 100:150) = 200; % Simple bright region
    end
end

function lbp_result = calculate_safe_lbp(image, radius, num_points)
    % Safe LBP calculation with error handling
    
    [rows, cols] = size(image);
    lbp_result = zeros(rows, cols);
    
    try
        % Process interior pixels only
        for i = radius+1:rows-radius
            for j = radius+1:cols-radius
                center_val = image(i, j);
                lbp_code = 0;
                
                % Check neighbors
                for p = 0:num_points-1
                    % Calculate neighbor position
                    angle = 2*pi*p/num_points;
                    ni = round(i + radius * cos(angle));
                    nj = round(j + radius * sin(angle));
                    
                    % Ensure within bounds
                    if ni >= 1 && ni <= rows && nj >= 1 && nj <= cols
                        if image(ni, nj) >= center_val
                            lbp_code = lbp_code + 2^p;
                        end
                    end
                end
                
                lbp_result(i, j) = lbp_code;
            end
        end
    catch ME
        fprintf('Warning: LBP calculation failed: %s\n', ME.message);
        % Return original image as fallback
        lbp_result = image;
    end
end

function create_safe_visualization(original_image, enhanced_image, lbp_features, ...
                                  segmented_image, tumor_info, lbp_hist)
    % Create visualization with error handling
    
    try
        figure('Name', 'Brain Tumor Detection Results', 'Position', [100, 100, 1000, 600]);
        
        % Original image
        subplot(2, 3, 1);
        imshow(original_image, []);
        title('Original MRI');
        
        % Enhanced image
        subplot(2, 3, 2);
        imshow(enhanced_image, []);
        title('Enhanced Image');
        
        % LBP features
        subplot(2, 3, 3);
        imshow(lbp_features, []);
        title('LBP Features');
        
        % Segmented image
        subplot(2, 3, 4);
        imshow(segmented_image);
        title('Segmented Image');
        
        % LBP histogram
        subplot(2, 3, 5);
        if length(lbp_hist) > 1
            bar(lbp_hist);
            title('LBP Histogram');
        else
            text(0.5, 0.5, 'No histogram data', 'HorizontalAlignment', 'center');
            title('LBP Histogram');
        end
        
        % Results
        subplot(2, 3, 6);
        imshow(original_image, []);
        hold on;
        
        if ~isempty(tumor_info)
            for i = 1:length(tumor_info)
                bbox = tumor_info(i).bounding_box;
                centroid = tumor_info(i).centroid;
                
                % Draw bounding box
                rectangle('Position', bbox, 'EdgeColor', 'red', 'LineWidth', 2);
                
                % Mark center
                plot(centroid(1), centroid(2), 'r+', 'MarkerSize', 10, 'LineWidth', 2);
                
                % Add label
                text(centroid(1), centroid(2)-15, sprintf('T%d', i), ...
                     'Color', 'red', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            end
        end
        
        title(sprintf('Results (%d tumors)', length(tumor_info)));
        hold off;
        
    catch ME
        fprintf('Error in detailed visualization: %s\n', ME.message);
        create_basic_visualization(original_image, tumor_info);
    end
end

function create_basic_visualization(original_image, tumor_info)
    % Basic fallback visualization
    
    try
        figure('Name', 'Basic Results');
        imshow(original_image, []);
        hold on;
        
        if ~isempty(tumor_info)
            for i = 1:length(tumor_info)
                centroid = tumor_info(i).centroid;
                plot(centroid(1), centroid(2), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
                text(centroid(1), centroid(2)+20, sprintf('Tumor %d', i), ...
                     'Color', 'red', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            end
        end
        
        title(sprintf('Tumor Detection Results (%d found)', length(tumor_info)));
        hold off;
        
    catch ME
        fprintf('Even basic visualization failed: %s\n', ME.message);
        fprintf('Displaying text results only.\n');
    end
end