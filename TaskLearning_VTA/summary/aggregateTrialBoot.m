function bootAvg = aggregateTrialBoot( Img, Beh )

bootAvg.cellIDs = string(unique(cat(1,Img(:).cellID)));
for i = 1:numel(Img)
    trigger = string(fieldnames(Img(i).bootAvg));
    for tr = trigger'
        trial_subset = string(fieldnames(Img(i).bootAvg.(tr)));
        domainNames = ["t", "position"];
        domainMask = ismember(domainNames,trial_subset);
        bootAvg.(tr).(domainNames(domainMask)) =... %Domain of dF/F: "t" or "position" 
            Img(i).bootAvg.(tr).(domainNames(domainMask));
        trial_subset = trial_subset(~ismember(trial_subset,["t","position"]));
        for ts = trial_subset'
            cells = Img(i).bootAvg.(tr).(ts).cells; %abbreviate
            bootFields = string(fieldnames(cells));
            bootAvg.(tr).(ts).cells(numel(bootAvg.cellIDs)).sessions(numel(Img)) =...
                cell2struct(cell(size(bootFields)), bootFields); %Initialize
            %Copy data from each cellID into struct           
            for j = 1:numel(Img(i).cellID)
                idx = bootAvg.cellIDs==string(Img(i).cellID(j));
                bootAvg.(tr).(ts).cells(idx).sessions(i) = cells(j); %Assign single-session bootAvg struct to session array
            end
            %If cellID not present in session, init each field with NaN placeholder
            for idx = find(~ismember(bootAvg.cellIDs, Img(i).cellID))'
                %Initialize as scalar NaN
                bootAvg.(tr).(ts).cells(idx).sessions(i) =... 
                    cell2struct(repmat({nan}, size(bootFields)), bootFields);
                %Double-row matrices
                fields = bootFields(~cellfun(@isempty, regexp(bootFields,'CI','once')));
                for f = fields'
                     bootAvg.(tr).(ts).cells(idx).sessions(i).(f) = [NaN; NaN];
                end
                %Subset label
                bootAvg.(tr).(ts).cells(idx).sessions(i).subset_label = ts;
            end
        end
    end
end

%End up with a struct like this:
%(trigger).(trial_subset).cells(:).sessions(:).(bootFields)

% %Collect behavioral data (seems unnecessary here...)
% bootAvg.sessions = Beh.sessions;