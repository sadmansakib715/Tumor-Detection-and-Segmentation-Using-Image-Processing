clear all;
close all;
clc;

fprintf('=== BATCH BRAIN TUMOR DETECTION & VERIFICATION ===\n');
fprintf('Using Local Binary Patterns (LBP)\n');
fprintf('==================================================\n\n');

%% ========================================================================
%  NEW: Step 0 - Select Destination Folder for Approved Images
%  ========================================================================
try
    dest_folder = uigetdir('', 'Select a folder to save approved original images');
    if dest_folder == 0
        fprintf('No destination folder selected. Script cancelled.\n');
        return;
    end
    fprintf('✓ Approved images will be saved to: %s\n', dest_folder);
catch ME
    fprintf('Error selecting destination folder: %s\n', ME.message);
    return;
end

%% ========================================================================
%  MODIFIED: Step 1 - Load Multiple Images
%  ========================================================================
fprintf('\nStep 1: Loading MRI images...\n');

% MODIFIED: Ask for multiple files.
[filenames, pathname] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tiff', 'Image Files'}, ...
                                  'Select MRI Images (you can select multiple)', ...
                                  'MultiSelect', 'on','D:\L4T1\BME 404\Project 404\Dataset\Tumor');

% Handle case where user cancels or selects no files
if isequal(filenames, 0)
    fprintf('No files selected. Exiting script.\n');
    return;
end

% If only one file is selected, convert it to a cell array for consistency
if ~iscell(filenames)
    filenames = {filenames};
end

fprintf('Total images selected: %d\n', numel(filenames));

% Ask for processing choice once for the whole batch
choice = input('Choose view type for all images: 1=Top View, 2=Lateral View -> ');
if isempty(choice) || (choice ~= 1 && choice ~= 2)
    choice = 1; % Default to Top View
    fprintf('Defaulting to Top View for all images.\n');
end

%% ========================================================================
%  NEW: Main Processing Loop
%  ========================================================================
for i = 1:numel(filenames)
    current_filename = filenames{i};
    full_filepath = fullfile(pathname, current_filename);
    
    fprintf('\n==================================================\n');
    fprintf('Processing image %d of %d: %s\n', i, numel(filenames), current_filename);
    fprintf('==================================================\n');
    
    try
        
        original_image = imread(full_filepath);
        
        if size(original_image, 3) == 3
            original_image = rgb2gray(original_image);
        end
        original_image = im2double(original_image);
        
        [height, width] = size(original_image);
        fprintf('  Image size: %d x %d pixels\n', height, width);
       
        Total_area=[];
        thres=[];
        ct=1;
        for k=1:-.05:0
            bw=imbinarize(original_image,k);
            stats=regionprops(bw,'Area');
            Total_area(ct)=sum([stats.Area],"all");
            thres(ct)=k;
            ct=ct+1;
        end
        
        Norm_Area=Total_area/max(Total_area(:));
        [~, index_of_closest] = min(abs(Norm_Area - 0.25));
        up_thres = thres(index_of_closest);
        [~, index_of_closest] = min(abs(Norm_Area - 0.02));
        down_thres = thres(index_of_closest);
        [~, index_of_closest] = min(abs(Norm_Area - 0.15));
        mid_thres = thres(index_of_closest);
        predicted_thres=(up_thres+2*down_thres+1*mid_thres)/5;
        
        %% --- Step 2: Preprocessing ---
        fprintf('Step 2: Preprocessing...\n');
        win_size=10;
        filtered_image = medfilt2(original_image, [win_size,win_size]);
        h=fspecial("average",win_size);
        enhanced_image =imfilter(filtered_image,h) ;
        bw=imbinarize(enhanced_image,predicted_thres);
        h=ones(4);
        bw=imdilate(bw,h);
        bw2 = bwpropfilt(bw,'Area',[500, 25000]);
        h=ones(4);
        bw1=imerode(bw2,h);
        if choice==2
            rows=size(original_image,1) ;
            bw1(ceil(rows/2):end,:)=0;
        end
        fprintf('✓ Preprocessing complete\n');
        
        %% --- Step 3: Extract Tumor ---
        [bw_out,properties]=filterRegionsModified(bw1,100);
        
        %% ========================================================================
        %  NEW: Step 4: Interactive Verification and Saving
        %  ========================================================================
        fprintf('Step 4: Displaying for verification...\n');
        
        % Create a figure to display the images side-by-side
        hFig = figure('Name', ['Verification for: ' current_filename], 'NumberTitle', 'off', 'WindowState', 'maximized');
        
        % Subplot 1: Original Image
        subplot(1, 2, 1);
        imshow(original_image, []);
        title('Original Image');
        
        % Subplot 2: Segmented Result
        subplot(1, 2, 2);
        imshow(original_image, []);
        hold on;
        visboundaries(bw_out, 'Color', 'r', 'LineWidth', 2);
        hold off;
        title('Segmented Result');
        
        % Pop-up question dialog
        answer = questdlg('Is this segmentation result correct?', ...
                          'Verification', ...
                          'OK', 'Not OK', 'OK'); % 'OK' is the default
                      
        % Handle the answer
        switch answer
            case 'OK'
                % If OK, copy the ORIGINAL file to the destination folder
                copyfile(full_filepath, dest_folder);
                fprintf('✓ RESULT APPROVED. Original file "%s" saved.\n', current_filename);
            case 'Not OK'
                fprintf('✗ Result not approved. Skipping file "%s".\n', current_filename);
            case '' % User closed the dialog
                fprintf('✗ Verification cancelled. Skipping file "%s".\n', current_filename);
        end
        
        % Close the figure window before processing the next image
        close(hFig);

    catch ME
        fprintf('!!! AN ERROR OCCURRED while processing %s !!!\n', current_filename);
        fprintf('Error message: %s\n', ME.message);
        fprintf('Skipping to the next image.\n');
        if exist('hFig', 'var') && ishandle(hFig)
            close(hFig); % Close figure if an error occurred during verification
        end
    end
end

fprintf('\n=====================================\n');
fprintf('All images have been processed. Script finished.\n');
fprintf('=====================================\n');


%% ========================================================================
%  HELPER FUNCTIONS (Keep these at the end of the script)
%  ========================================================================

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

% NOTE: The LBP part of your original script was not used for the final
% visualization, so it has been omitted here for clarity. If you need it
% for feature analysis, it can be added back inside the loop.