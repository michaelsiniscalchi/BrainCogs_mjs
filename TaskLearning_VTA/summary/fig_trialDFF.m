function figs = fig_trialDFF(cellStruct, trials, params)

%Unpack
date    = cellStruct.session_date;
cellID  = cellStruct.cellID;

colors = getFigColors();

%Generate one fig for each event-type in each session
figs = gobjects(numel(cellStruct.session_date), numel(params.trigger));
events = params.trigger;
trialTypes = params.trialTypes;

for i = 1:numel(events)
    for j = 1:numel(date)

        %Check if event occurred on date(j)
        img = cellStruct.(events(i)){j};
        if all(isnan(img(:)))
            continue
        end
        %Initialize figure
        figs(i,j) = figure("Name", strjoin(["trialDFF", events(i), trialTypes{i}, string(date(j),"yyMMdd"), cellID],'-'),... %Maybe include subjectID as well
            "Position",[100,100,400,800],"Visible",params.visible);
        %Sort trialtypes and generate scaled image of data
        X = cellStruct.t;
        dataIdx = 0.5; %Initialize row idx for start of trialType(k)
        for k = 1:numel(trialTypes{i})
            
            nanIdx = all(isnan(img), 2);
            trialType = trialTypes{i}(k);
            trialMask = trials(j).(trialType)(:) & ~nanIdx; %Idx specified trials, removing any NaN rows in img data
            data{k,:} = img(trialMask,:);
            %Store row idx for marking different trial types
            if  k>1
                dataIdx(k) = dataIdx(k-1)+size(data{k-1},1);
            end
        end
        data = cat(1,data{:});
        dataIdx(k+1) = size(data,1)+0.5; %append additional value for last row
        imagesc(X, 1:size(data,1), data);
        hold on;

        %Line for t0
        ylims = ylim;
        plot([0,0], ylims, 'Color', 'k', "LineWidth", 1);
        
        %Colored bars to represent sorted trial types
        for k = 1:numel(dataIdx)-1
            x = [X(end), X(end)];
            y = [dataIdx(k), dataIdx(k+1)];
            p(k) = plot(x,y,"Color", params.colors{i}{k}, "LineWidth", 5, "DisplayName",trialTypes{i}(k));
        end
        clearvars data
        
        %Colorbar
        c = colorbar;
        
        %Title, Labels, and Legend
        title(params.title(i));
        if numel(dataIdx)>2
            ylabel('Trial number (sorted by trial type)');
            legend(p, "Location", "southoutside");
        else
            ylabel('Trial number');
        end
        xlabel('Time relative to event (s)');

    end
end