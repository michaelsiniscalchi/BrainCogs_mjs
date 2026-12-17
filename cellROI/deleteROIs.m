function deleteROIs(subjectID, cellIDs, mainDir)

arguments
    subjectID string
    cellIDs double
    mainDir string = "X:\michael\network-batch\rois" %Default ROI directory
end

%Example:
% mainDir = "X:\michael\network-batch\rois";
% subjectID = "m376";
% cellIDs = [31,45,48];

dataDirs = dir(fullfile(mainDir,['*', char(subjectID),'-plt*']));

%Aggregate roi files for each cellID
delArray = []; %Array of filepaths to delete
shortPaths = [];
for i=1:numel(dataDirs)
    roiDir = dir(fullfile(mainDir, dataDirs(i).name, '*ROI_*'));
    for j=1:numel(cellIDs)
        cellID_str = ['cell', num2str(cellIDs(j),'%03u'), '.mat'];
        cellID_path = string(fullfile(roiDir.folder, roiDir.name, cellID_str));
        if isfile(cellID_path) %Aggregate roi file paths in cell array
            delArray = [delArray; cellID_path];
            shortPaths = [shortPaths; string(fullfile(roiDir.name, cellID_str))];
        end
    end
end

%Verify and delete the files
if ~isempty(delArray)
    [idx, tf] = listdlg('PromptString','Please select files for DELETION.',...
        'ListString',shortPaths, 'ListSize',[500,500]);
    if tf
        for i = idx
            disp(strjoin(['Deleting ', delArray(i), '...'],' '));
            delete(delArray(i));
        end
    end

else
    msgbox('No ROI files found with the specified cellIDs.','Delete ROIs')
end