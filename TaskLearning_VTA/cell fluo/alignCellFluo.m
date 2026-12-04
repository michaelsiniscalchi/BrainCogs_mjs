%% align2Event()
%
% PURPOSE: To align cellular fluorescence to a specified behavioral/physiological
%               event repeated within an imaging session.
%
% AUTHOR: MJ Siniscalchi, 190910
%
% INPUT ARGS:
%           struct 'cells', containing fields 'dFF' and 't'.
%
% OUTPUTS:
%           struct 'aligned, containing fields:
%                   -'(params.trigTimes).dFF', a cell array (nCells x 1) containing aligned
%                       cellular fluorescence as a matrix (nTriggers x nTimepoints).
%                   -'t', a vector representing time relative to the specified event.
%
%--------------------------------------------------------------------------

function aligned = alignCellFluo( cells, eventTimes, params )

% Get nearest time index for each event time
dFF = cell2mat(cells.dFF');
t = cells.t; %Abbreviate
dt = round(mean(diff(t),'omitnan'), 4); %Use mean dt, rounded to nearest 0.1 ms
rel_idx = round(params.timeWindow(1)/dt) : round(params.timeWindow(end)/dt); %In number of samples

events = fieldnames(eventTimes);
for i = 1:numel(events)
    event_times = [eventTimes.(events{i})]'; %Event times as column vector
    idx = NaN(numel(event_times),numel(rel_idx)); %Indices for all frames in row corresponding to each event
    frameDelay = NaN(size(event_times)); %Time delay between event and next frame time
    for j = 1:numel(event_times)
        idx_t0 = sum(t < event_times(j)) + 1; %First imaging frame after event
        if idx_t0 < numel(t) && idx_t0 > 1 %All events within imaging time range
            idx(j,:) = idx_t0 + rel_idx;
            frameDelay(j) = t(idx_t0) - event_times(j);
        end
    end

    % Handle idxs for out-of-range timepoints
    nanIdx = idx < 1 | idx > numel(t) | isnan(idx); %Idx for out-of-range timepoints
    idx(nanIdx) = 1; %Temporary to generate valid idxs

    % Align signals
    aligned.(events{i}) = cell(numel(cells.dFF),1); %Initialize
    for j = 1:numel(cells.dFF)
        %Populate matrix of dimensions nEvents  x nTimepoints
        cell_dFF = dFF(:,j);
        aligned.(events{i}){j} = cell_dFF(idx);  
        aligned.(events{i}){j}(nanIdx) = NaN; %Exclude out-of-range timepoints temporarily populated with data from t(1)
        
        %Split rows into trial-wise cell arrays if multiple instances per trial
        if numel(event_times) > numel(eventTimes)
            nEvents = cellfun(@numel,{eventTimes.(events{i})}); %Number of events in each trial
            aligned.(events{i}){j} = mat2cell(aligned.(events{i}){j},nEvents);   
        end
    end
    aligned.frameDelay.(events{i}) = frameDelay;
end
%Store approx time relative to specified event
aligned.t = rel_idx * dt; 
aligned.t(1) = round(aligned.t(1)); 
aligned.t(end) = round(aligned.t(end));


%Round first and last values to the edges of the specified time window; 
%only necessary if dt calculated from mean interframe interval is overestimated (on scale of ms)
%Alternative solution: use ceil and floor of relIdx = win/dt at edges;
%however, slightly different numbers of samples per window may result across sessions
%Alt Method 2: Snap to edges
% aligned.t(1) = max(aligned.t(1), params.timeWindow(1)); 
% aligned.t(end) = min(aligned.t(end), params.timeWindow(2));
