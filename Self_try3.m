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
    choice = input('Choose: 1=Load file----->:');
    if isempty(choice)
        choice = 2;
    end
    
    if choice == 1
        try
            [filename, pathname] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tiff', 'Image Files'}, 'Select MRI Image','D:\L4T1\BME 404\Project 404\Dataset\Testing\meningioma');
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
    win_size=10;
    
    % Noise removal with median filter
    filtered_image = medfilt2(original_image, [win_size,win_size]);
    fprintf('✓ Applied median filter\n');
    
    % Contrast enhancement
    h=fspecial("average",win_size);
    enhanced_image =imfilter(filtered_image,h) ;
    %enhanced_image=histeq(enhanced_image);
    bw=imbinarize(enhanced_image,.69);
    h=ones(4);
    bw=imerode(bw,h);
    bw1=imfill(bw,"holes");

    fprintf('✓ Enhanced contrast\n');

    %% Step 3: Extract Tumour
    [bw_out,properties]=filterRegionsModified(bw,100);
    %% Step 4 Visualization
    im_output=immultiply(original_image,bw_out);
    %imshow(im_output);
    %% Visualization
    imshow(original_image,[]);
    hold on
    visboundaries(bw_out,'Color','r',LineWidth=3);
    hold off;
    %% LBP append
    bw_3=bw_out+1;
    im_enhanced=immultiply(original_image,bw_3);
    %imshow(im_enhanced);
    %% Step 3: LBP Feature Extraction
    fprintf('\nStep 3: LBP feature extraction...\n');
    
    % Calculate LBP with error handling
    try
        lbp_features = calculate_safe_lbp(bw_3, 1, 8);
        lbp_features=uint8(lbp_features );
        lbp_features(1,:)=255;
        lbp_features(end,:)=255;
        lbp_features(:,1)=255;
        lbp_features(:,end)=255;
        lbp_features=histeq(lbp_features);


        h2=ones(5);
        lbp_features2=imerode(lbp_features,h2);

        lbp_neg=imcomplement(lbp_features2);
        lbp_final=imfill(lbp_neg,'holes');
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
    
    
catch ME
    
end


function [BW_out, properties] = filterRegionsModified(BW_in, tolerance)

if nargin < 2
    tolerance = 100;
end

all_region_props = regionprops(BW_in, 'MajorAxisLength', 'MinorAxisLength', 'PixelIdxList');

major_axis_lengths = [all_region_props.MajorAxisLength];
minor_axis_lengths = [all_region_props.MinorAxisLength];

indices_to_keep = (major_axis_lengths >= 35 & major_axis_lengths <= 250) & ...
                  (minor_axis_lengths >= 35 & minor_axis_lengths <= 250) & ...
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
