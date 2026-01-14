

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
