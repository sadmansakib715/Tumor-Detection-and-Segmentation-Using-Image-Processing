clear all;
close all;
clc;

fprintf('=== SIMPLIFIED BRAIN TUMOR DETECTION ===\n');
fprintf('Using Local Binary Patterns (LBP)\n');

fprintf('=====================================\n\n');

try 
    %% Step 1: Loading Image
        fprintf('Step 1: Loading MRI image...\n');
        
        
        choice = input('Choose: 1=Top View Choose:  2=Lateral View----->:');
        if isempty(choice)
            choice = 1;
        end
        
        if choice == 1 || choice==2
            try
                [filename, pathname] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tiff', 'Image Files'}, 'Select MRI Image','D:\L4T1\BME 404\Project 404\Dataset\Destination');
                if filename ~= 0
                    original_image = imread(fullfile(pathname, filename));
                    fprintf('✓ Loaded: %s\n', filename);
                else
                    fprintf('No file selected. Using demo image.\n');
                    
                end
            catch ME
                fprintf('Error loading file: %s\n', ME.message);
                fprintf('Using demo image instead.\n');
               
            end
        else
            
            fprintf('X Couldnt load the image\n');
        end
        
       
        if size(original_image, 3) == 3
            original_image = rgb2gray(original_image);
        end
        original_image = im2double(original_image);
        
        [height, width] = size(original_image);
        fprintf('  Image size: %d x %d pixels\n', height, width);
    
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


%% Step 2: Preprocessing

    fprintf('\nStep 2: Preprocessing...\n');
    win_size=10;
    
   
    filtered_image = medfilt2(original_image, [win_size,win_size]);
    fprintf('✓ Applied median filter\n');
    
    
    h=fspecial("average",win_size);
    enhanced_image =imfilter(filtered_image,h) ;
    %enhanced_image=histeq(enhanced_image);
    bw=imbinarize(enhanced_image,predicted_thres);
    h=ones(4);
    bw=imdilate(bw,h);
    bw2 = bwpropfilt(bw,'Area',[500, 25000]);
    h=ones(2);
    bw1=imerode(bw2,h);
    if choice==2
        rows=size(original_image,1);
        bw1(ceil(rows*.65):end,:)=0;
    end
    fprintf('✓ Enhanced contrast\n');

    %% Step 3: Extract Tumour
    [bw_out,properties]=filterRegionsModified(bw1,100);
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
        lbp_features = enhanced_image; 
    end
    
    
    try
        if ~isequal(lbp_features, enhanced_image)
            lbp_hist = histcounts(lbp_features(:), 0:255) / numel(lbp_features);
        else
            lbp_hist = histcounts(enhanced_image(:), 0:255) / numel(enhanced_image);
        end
        fprintf('✓ LBP histogram calculated\n');
    catch ME
        fprintf('Warning: Could not calculate histogram: %s\n', ME.message);
        lbp_hist = ones(1, 256) / 256; 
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

function lbp_result = calculate_safe_lbp(image, radius, num_points)
    
    
    [rows, cols] = size(image);
    lbp_result = zeros(rows, cols);
    
    try
        
        for i = radius+1:rows-radius
            for j = radius+1:cols-radius
                center_val = image(i, j);
                lbp_code = 0;
                
                
                for p = 0:num_points-1
                    
                    angle = 2*pi*p/num_points;
                    ni = round(i + radius * cos(angle));
                    nj = round(j + radius * sin(angle));
                    
                    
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
        
        lbp_result = image;
    end
end

