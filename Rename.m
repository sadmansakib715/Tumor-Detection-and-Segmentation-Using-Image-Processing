% --- Batch Renaming Script for Tumor Images ---
clear;
clc;

fprintf('Starting image renaming process...\n');

% 1. Ask the user to select the folder containing the images
folder_path = uigetdir('', 'Select the folder with your Te-no_xxxx.jpg images');

% Check if the user cancelled the dialog
if folder_path == 0
    fprintf('No folder selected. Operation cancelled.\n');
    return;
end

% 2. Get a list of all .jpg files in that folder
% The 'dir' function gets the files and sorts them by name by default.
image_files = dir(fullfile(folder_path, 'Te-no_*.jpg'));

% Check if any image files were found
if isempty(image_files)
    fprintf('No images matching the pattern "Te-me_*.jpg" were found in this folder.\n');
    return;
end

fprintf('Found %d images to rename.\n\n', length(image_files));

% 3. Loop through each file and rename it
for i = 1:length(image_files)
    % Get the original filename
    original_name = image_files(i).name;
    original_full_path = fullfile(folder_path, original_name);
    
    % Create the new filename (e.g., 'Tumor_1.jpg')
    [~, ~, file_extension] = fileparts(original_name); % Gets the '.jpg' part
    new_name = sprintf('No_Tumor_%d%s', i, file_extension);
    new_full_path = fullfile(folder_path, new_name);
    
    % 4. Rename the file using movefile
    try
        movefile(original_full_path, new_full_path);
        fprintf('Renamed "%s"  to  "%s"\n', original_name, new_name);
    catch ME
        fprintf('ERROR renaming "%s": %s\n', original_name, ME.message);
    end
end

fprintf('\n✅ Batch renaming complete!\n');