function figs = fig_timeAvgDFF_longitudinal( bootStruct, sessionData, cellIDs, comparison, params )

setup_figprops('GoogleSlides'); %Customize for performance plots
colors = setPlotColors('mjs_tactile2visual');
colorSeries = params.comparisons([params.comparisons.name]==comparison.name).colors;

%% Plot Time-Averaged dF/F Surrounding Specified Behavioral Timepoints for each Cell
S = comparison; %Abbreviate
nCells = numel(bootStruct.(S.trigger(1)).(S.trialType(1)).cells); %Used only to reference number of cells and sessions that include cells(i)
figs = gobjects(nCells);
for i = 1:nCells
    %Restrict plots to cells with > specified minimum number of sessions
    sessionIdx = ismember([sessionData.taskRule],...
        ["tactileCS","visualCS","leftCS","rightCS"]);
    sessions = sessionData(sessionIdx);
    %Check if cell participates in minimum number of sessions
    sessionCheck = bootStruct.(S.trigger(1)).(S.trialType(1)).cells(i).sessions(sessionIdx); %Use first trigger/trialType combo to index cell participation
    if sum(~isnan([sessionCheck.timeAvg])) < params.minNumSessions
        continue
    end

    %Generate Figure
    figs(i) = figure("Name",strjoin(["timeAvgDFF", S.name, ['cell', char(cellIDs(i))]],'-'),...
        "Position", [100,100,960,480]);

    X = 1:numel(sessionCheck);
    for j = 1:numel(S.trigger)
        %Extract time-averaged dF/F for specified cell/trigger/trialType
        data = [bootStruct.(S.trigger(j)).(S.trialType(j)).cells(i).sessions(sessionIdx)];
        dff = [data.timeAvg]; 
        ci = [data.timeAvg_CI];
        %Shade CI
        dataIdx = ~isnan(dff); %Populated data
        startIdx = find([1, diff(dataIdx)==1]); %Index starting session of each segment of populated data
        endIdx = find([diff(dataIdx)==-1, 1]); %Index session before gap or end
        for k = 1:numel(startIdx)
            idx = startIdx(k):endIdx(k);
            errorshade(X(idx), ci(2,idx), ci(1,idx), params.comparisons.colors{j}, params.shadeAlpha);
            hold on;
        end
        %Plot
        p(j) = plot(X, dff, "Color", params.comparisons.colors{j},...
            "LineWidth", params.lineWidth, "DisplayName", S.trigger(j));
    end

    %Shade background to indicate distinct rules
    taskRule = [sessions.taskRule];
    rules = unique(taskRule,'stable');
    shading = gobjects(0);
    ylims = ylim; %Capture current ylims; MATLAB may auto-adjust between loops, etc.
    for j = 1:numel(rules)
        shading(j) = shadeDomain(find(taskRule==rules(j)),...
            ylims, params.shadeOffset, colors.taskRule.(rules(j)), params.shadeAlpha);
    end
    uistack(shading,"bottom"); %Move shading to background

    %Annotate rule switch
    ruleOrder = unique([sessions.taskRule], 'stable');
    switchX = find([sessions.taskRule]==ruleOrder(2),1,'first')-0.5; %Note, a break at each rule switch could be appropriate
    plot([switchX, switchX], ylim, 'LineStyle',':','Color', colors.black, "DisplayName", "Rule switch");
    txtY = min(ylim)+0.05*range(ylim);
    text(switchX,txtY,strjoin(ruleOrder,'->'),...
        'HorizontalAlignment','center','Color',colors.gray);

    %Labels
    xlabel('Session number');
    ylabel('Cellular fluorescence (dF/F)');

    %Legend
    legend(p, 'Location', 'eastoutside');
    
    %Title
    title(strjoin([S.title, ['(Cell ' char(cellIDs(i)) ')']]));
    
    %Tweak axis properties
    fontsize(params.fontSize, 'points');
    axis tight
    box off
end
