function subjects = getRemoteVRData( subjects, key )

%Aggregate log data into single struct by subject
%#ok<*AGROW>
for i = 1:numel(subjects)

    %Subject ID, ie DB key 'subject_fullname'
    subjectID = subjects(i).ID;

    %Get paths on cup.princeton.edu
    key.subject_fullname = char(subjectID); %Must be char, even though annotation says 'string'
    data_files = fetch(acquisition.SessionStarted & key, 'new_remote_path_behavior_file');
    session_file = cell(numel(data_files),1);
    include = false(numel(data_files),1);
    for j = 1:numel(data_files)
        [~, session_file{j}] = lab.utils.get_path_from_official_dir(data_files(j).new_remote_path_behavior_file);
        include(j) = isfile(session_file{j});
    end
    data_files = data_files(include);
    if isempty(data_files)
        continue
    end

    %Load each matfile and aggregate into structure
    sessionDate = string(unique({data_files(:).session_date}));
    for j = 1:numel(sessionDate)
        key.session_date   = char(sessionDate(j)); %Can also include key fields in ARG #3 for loading individual sessions
        [ dataPath, logs ] = loadRemoteVRFile(key);
        key = rmfield(key,"session_date"); %remove session_date; else constrains fetch for next subject
        if isempty(logs)
            continue
        end

        %Remove empty or short sessions
        logs = logs(~cellfun(@isempty,{logs.numTrials}));
        logDuration = arrayfun(@(idx)...
            datetime(logs(idx).session.end) - datetime(logs(idx).session.start), 1:numel(logs));
        logs = logs(logDuration > minutes(10));
        if all(isempty(logs))
            continue
        end

        %Simplify logs and combine sessions from same date (functionalize)
        newlog.animal = logs(1).animal;
        fields = ["session", "block", "version"];
        for k = 1:numel(fields)
            newlog.(fields{k}) = [logs.(fields{k})];
        end
        logs = newlog;

        %Initialize output structures
        trialData(numel(sessionDate),1) = struct(...
            'session_date', [], 'eventTimes', struct(),...
            'towerPositions', [], 'puffPositions', [],...
            'nTowers', [],'nPuffs', [],...
            'nLicksCue', [], 'nLicksReward', [],...
            'duration', [],'response_time', [],'response_delay', [],...
            'time', [], 'position', [], 'velocity', [], 'heading', [], 'speed', [],...
            'mean_velocity', [], 'duration_cueRegion', [],...
            'x_trajectory', [],'theta_trajectory', [],'time_trajectory', [],...
            'alignedKinematics', [], 'positionRange', [], 'length_cueRegion', [],...
            'collision_locations', [],'pSkid', [],'stuck_locations', [],'stuck_duration', []);

        trials(numel(sessionDate),1) = ...
            struct(...
            'left', [], 'right', [],... %logical
            'towers', [],...
            'leftTowers', [], 'rightTowers',[],...
            'noTowers',[], 'hiTowers', [], 'loTowers', [],...
            'puffs', [],...
            'leftPuffs',[],'rightPuffs',[],...
            'noPuffs', [], 'hiPuffs', [], 'loPuffs', [],...
            'leftCues',[],'rightCues',[], ... %logical
            'visualRule',[],'tactileRule',[],'forcedChoice',[],... %logical
            'visualCSRule',[],'tactileCSRule',[],'leftCSRule',[],'rightCSRule',[],... %logical...
            'noCues', [], 'hiCues', [], 'loCues', [],... %wrt Relevant Cue
            'csPlus', [], 'csMinus', [], 'noCS', [], 'rewardOmission', [],...
            'visualCS',[],'tactileCS',[],'leftCS',[],'rightCS',[],... %Pavlovian linear track
            'correct',[],'error',[],'omit',[],...
            'rewarded',[],'unrewarded',[],'congruent',[],'conflict',[],... %logical
            'priorLeftPuffs', [], 'priorRightPuffs', [], 'priorLeftTowers', [],'priorRightTowers',[],... %Trial History
            'priorLeft',[],'priorRight',[],...
            'priorCorrect',[],'priorError',[], 'priorRewarded',[], 'priorUnrewarded',[],... 
            'repeatPuffSide', [], 'switchPuffSide', [],... %Cue repetition
            'repeatTowerSide', [], 'switchTowerSide', [],... 
            'leftPuffsValued',    [], 'leftPuffsDevalued',   [],... %Cue previously rewarded/unrewarded;
            'rightPuffsValued',   [], 'rightPuffsDevalued',  [],...
            'leftTowersValued',   [], 'leftTowersDevalued',  [],...
            'rightTowersValued',  [], 'rightTowersDevalued', [],...
            'puffSideValued',     [], 'puffSideDevalued',    [],...
            'towerSideValued',    [], 'towerSideDevalued',   [],...
            'forward',[],'stuck',[],'exclude',[],...  %logical
            'level',[],'blockIdx',[]); %unsigned integer

        sessions(numel(sessionDate),1) = struct(...
            'session_date', [], 'level', [], 'taskRule', [], 'reward_scale', [], 'maxSkidAngle', [],...
            'lCue', [], 'lMem', [], 'lMaze', [],...
            'rewardDelay', [],...
            'nTrials', [], 'nCompleted', [], 'nForward', [],...
            'pCorrect', [], 'pCorrect_congruent',[], 'pCorrect_conflict', [], 'pOmit', [],...
            'pLeftTowers', [], 'pLeftPuffs', [], 'pLeftCues', [],...
            'pZeroTowers', [], 'pZeroPuffs', [], 'pZeroTowersPuffs', [],...
            'pStuck', [],...
            'meanLicksTactileCS', [], 'meanLicksVisualCS', [], 'meanLicksLeftCS', [], 'meanLicksRightCS', [],...
            'meanLicksCSPlus', [], 'meanLicksCSMinus', [], 'meanLicksReward', [],...
            'normLicksTactileCS', [], 'normLicksVisualCS', [], 'normLicksLeftCS', [], 'normLicksRightCS', [],...
            'normLicksCSPlus', [], 'normLicksCSMinus', [],...
            'movmeanAccuracy',struct(),...
            'maxmeanAccuracy',NaN,'maxmeanAccuracy_congruent',NaN,'maxmeanAccuracy_conflict',NaN,...
            'median_velocity', [], 'median_response_delay', [], 'median_delay_bias', [],...
            'median_pSkid',[],'median_pStuckDuration',[],...
            'median_duration_cueRegion', [],...
            'medianTowerInterval', [],...
            'medianPuffInterval', [],...
            'bias', [],...
            'psychometric', struct('choice',struct(),'outcome',struct()),...
            'cueHistogram', struct('towers',struct(),'puffs',struct(),'cueCounts',[]),...
            'excludeBlocks', [],...
            'new_remote_path_behavior_file', []);       

        %Incorporate any new log variables created during experiment
        fields = fieldnames(logs);
        if isfield(subjects,'logs') && ~isempty(subjects(i).logs)
            newFields = fields(~ismember(fields,fieldnames(subjects(i).logs)));
            if ~isempty(newFields)
                for k = 1:numel(newFields)
                    [subjects(i).logs.(newFields{k})] = deal(struct); %Initialize new fields
                end
            end
        end
        %Store logs in structure
        subjects(i).logs(j,:) = logs;

        %---Trial Data--------------------------------------------------------------------

        %Anonymous functions for maze dimensions
        ver = @(blockIdx) logs.version(min(blockIdx,numel(logs.version)));
        maze = @(blockIdx) ver(blockIdx).mazes(logs.block(blockIdx).mazeID).variable; %May change based on maze level
        world = @(blockIdx) ver(blockIdx).variables; %Changes with protocol
        lStart = @(blockIdx) str2double(maze(blockIdx).lStart);
        lCue = @(blockIdx) str2double(maze(blockIdx).lCue);
        lMem = @(blockIdx) str2double(maze(blockIdx).lMemory);
        wArm = @(blockIdx)...%Add width of arm minus out-of-range position "border"
            diff(double(string({world(blockIdx).armBorder, world(blockIdx).wArm})));
        lMaze = @(blockIdx) lCue(blockIdx) + lMem(blockIdx) + wArm(blockIdx);

        %Check for empty blocks or trials and remove
        [logs, excludeBlocks] = excludeBadBlocks(logs); %Edit function to exclude specific blocks
        if isempty(logs) || isempty(logs.block)
            continue
        end

        %Initialize trial variables aggregated from logs
        blockIdx = nan(1,numel([logs.block.trial])); %Row vector
        [duration, response_time, response_delay, duration_cueRegion,...
            nLicksCue, nLicksReward,...
            pSkid, stuck_duration] = deal(nan(numel(blockIdx),1)); %Column vectors
        [time, position, heading, velocity, speed,...
            towerPositions, puffPositions,...
            collision_locations, stuck_locations] = deal(cell(numel(blockIdx),1)); %Cell arrays

        %Initialize as one cell per block
        [theta_trajectory, x_trajectory, time_trajectory, positionRange] =...
            deal(cell(numel(logs.block),1)); %Matrices: nLocation x nTrial

        %Get maximum skid angle before engagement of friction
        maxSkidAngle = inf(1,numel(logs.block));
        if isfield(maze(1),'maxSkidAngle')
            maxSkidAngle = arrayfun(@(blockIdx) str2double(maze(blockIdx).maxSkidAngle), 1:numel(logs.block));
        end

        firstTrial = 1; %log.block(k).firstTrial cannot be used: empty trials were removed with removeEmpty()
        for k = 1:numel(logs.block)

            %Index for trials in current block
            Trials = logs.block(k).trial;
            lastTrial = firstTrial + numel(Trials) - 1;
            blockIdx(firstTrial:lastTrial) = k;

            %Event times
            eventTimes(blockIdx==k,1) = getTrialEventTimes(logs, k); %Need logs and block idx for time, because restarts/new blocks cause divergent time references
            
            %Cue positions and number on each side 

            [towerPositions(blockIdx==k,:), puffPositions(blockIdx==k,:)] = getCuePositions(logs, k);
           
            nTowers(blockIdx==k,:) = [...
                arrayfun(@(idx) sum(~isnan(eventTimes(idx).leftTowers)), find(blockIdx==k))',... %Left cues
                arrayfun(@(idx) sum(~isnan(eventTimes(idx).rightTowers)), find(blockIdx==k))']; %Right cues

            nPuffs(blockIdx==k,:) = [...
                arrayfun(@(idx) sum(~isnan(eventTimes(idx).leftPuffs)), find(blockIdx==k))',... %Left cues
                arrayfun(@(idx) sum(~isnan(eventTimes(idx).rightPuffs)), find(blockIdx==k))']; %Right cues

            %Number of licks within cue & outcome periods (for PLT)
            [nLicksCue(blockIdx==k,:), nLicksReward(blockIdx==k,:)] =...
                getLicksPerEpoch(eventTimes(blockIdx==k));
            
            %Response time from trial start to choice (modified after generating trial masks)
            response_time(blockIdx==k)  = arrayfun(@(idx) Trials(idx).time(Trials(idx).iterations), 1:numel(Trials));

            %Duration including ITI
            duration(blockIdx==k)  = [Trials.duration];

            %Running velocity, time, and position
            velocity(blockIdx==k)  = cellfun(@double,{Trials.velocity},'UniformOutput',false); %From ViRMEn; velocity wrt visual feedback
            position(blockIdx==k)  = cellfun(@double,{Trials.position},'UniformOutput',false); %Derived from ViRMEn w/ collision detection, possible scaling, etc          
            time(blockIdx==k)  = cellfun(@double,{Trials.time},'UniformOutput',false);

            %Heading
            heading(blockIdx==k)  = ...
                cellfun(@(C) -angleMPiPi(C(:,3)), position(blockIdx==k),'UniformOutput',false); %Convert from cumulative theta to fwd-relative heading; also flip sign of theta: in virmen, CW->(-inf), CCW->(+inf)

            %Kinematic "velocity" or running speed
            speed(blockIdx==k) = calcRunningSpeed({Trials.sensorDots});
            
            %Mean velocity in Cue Region
            duration_cueRegion(blockIdx==k) = arrayfun(@(idx)...
                Trials(idx).time(max(Trials(idx).iMemEntry, 1))...
                -Trials(idx).time(max(Trials(idx).iCueEntry, 1)),...
                1:numel(Trials));

            %X-position and view angle as matrices
            queryPts = -lStart(k):lMaze(k);
            x_trajectory{k} = getTrialTrajectories({Trials.position}, 'x', queryPts);
            theta_trajectory{k} = getTrialTrajectories({Trials.position}, 'theta', queryPts);

            %Time at first crossing of each Y-position
            time_trajectory{k} = getTimebyPosition(Trials, eventTimes(blockIdx==k), queryPts);
            positionRange{k}(1,:) = queryPts([1,end])';

            %Collision locations along main stem
            length_cueRegion = lCue(k); %Store length of cue region
            yLimits = [0, lCue(k)];
            [ ~, collision_locations(blockIdx==k), pSkid(blockIdx==k) ] =...
                getCollisions({Trials.position}, {Trials.collision}, yLimits);
            

            %Collisions with engagement of "sticky walls"
            resolution = 5;
            if isfinite(maxSkidAngle(k)) && isfield(Trials,'frictionEngagedVec')
                stuck_idx(blockIdx==k,:) = {Trials.frictionEngagedVec}'; %From ViRMEn; velocity wrt visual feedback
                stuck_duration(blockIdx==k) = cellfun(@(pos,fric)...
                    sum(fric) / sum(pos(:,2) >= yLimits(1) & pos(:,2) < yLimits(2)),... Proportion of samples spent with friction engaged
                    {Trials.position},{Trials.frictionEngagedVec});
                stuck_locations(blockIdx==k) = cellfun(@(pos,fric) unique(pos(fric,1:2),'rows')',... Unique stuck locations per trial
                    {Trials.position},{Trials.frictionEngagedVec},'UniformOutput',false);
            elseif isfinite(maxSkidAngle(k))
                [stuck_locations(blockIdx==k), stuck_duration(blockIdx==k)] = ...
                    getStuckCollisions({Trials.position}, {Trials.collision}, yLimits, maxSkidAngle(k),resolution);
            end

            %Increment trial Idx
            firstTrial = lastTrial+1;
        end

        %Kinematics time-locked to events
        timeWindow = [-1, 3]; %outcome is 3 s from CS
        alignedKinematics = ...
            alignVelocityTrace(position, velocity, speed, time, eventTimes, ["firstPuff","firstTower"], timeWindow); %Last arg, window 

        %Concatenate as matrix if only one maze
        if isscalar(unique(cellfun(@(T) size(T,1),x_trajectory)))
            x_trajectory = [x_trajectory{:}];
            theta_trajectory = [theta_trajectory{:}];
            time_trajectory = [time_trajectory{:}];
            positionRange = positionRange{1};
        else
            x_trajectory = {x_trajectory};
            theta_trajectory = {theta_trajectory};
            time_trajectory = {time_trajectory};
            positionRange = {positionRange};
        end

        trialData(j) = struct(...
            'session_date', datetime(sessionDate(j)),...
            'eventTimes', eventTimes,...
            'towerPositions', {towerPositions},...
            'puffPositions', {puffPositions},...
            'nTowers', nTowers,...
            'nPuffs', nPuffs,...
            'nLicksCue', nLicksCue,...
            'nLicksReward', nLicksReward,...
            'duration', duration,...
            'response_time', response_time,...
            'response_delay', response_delay,... %Time from entry into turn region to choice entry
            'time', {time},...
            'position', {position},...
            'heading', {heading},...
            'speed', {speed},...
            'velocity', {velocity},...
            'x_trajectory', x_trajectory,...
            'theta_trajectory', theta_trajectory,...
            'time_trajectory', time_trajectory,...
            'alignedKinematics', alignedKinematics,...
            'positionRange', positionRange,...
            'length_cueRegion', length_cueRegion,...
            'collision_locations', {collision_locations},... %Unique X,Y locations of collisions at cm resolution (X simplified to -1,1 for L/R walls)
            'stuck_locations', {stuck_locations},...
            'stuck_duration', stuck_duration,... %Proportion of time stuck to sidewalls when "stickywalls" enforced
            'pSkid', pSkid,... %Proportion of maze in collision with sidewalls
            'duration_cueRegion', duration_cueRegion,...
            'mean_velocity', cell2mat(cellfun(@mean,velocity,'UniformOutput',false))); %Mean velocity across all iterations in trial (x,y,theta)

        %---Trial masks--------------------------------------------------------------------

        %Initialize non-derived masks
        [left, right,...
            leftTowers, rightTowers,... 
            leftPuffs, rightPuffs,...
            tactileRule, visualRule, forcedChoice,...
            tactileCSRule, visualCSRule, leftCSRule, rightCSRule,...
            csPresented,...
            correct, rewarded, omit, forward, stuck] = deal(false(1,numel(blockIdx)));
        level = nan(1,numel(blockIdx));
        mazeLevel = [logs.block.mazeID];
        for k = 1:numel(logs.block)
            %Cues, choices, and outcomes
            Trials = logs.block(k).trial;

            %Visual cues
            nTowers = trialData(j).nTowers(blockIdx==k,:); %temp
            leftTowers(blockIdx==k) = nTowers(:,1) > nTowers(:,2); %Trials where towers rule instructs left (ie, nLeft>nRight)
            rightTowers(blockIdx==k) = nTowers(:,1) < nTowers(:,2); %Towers rule indicates "right"

            %Tactile cues
            if isfield(Trials,"puffPos") && any(~cellfun(@isempty,[Trials.puffPos]))
                % nPuffs = cellfun(@numel,reshape([Trials.puffPos],2,numel(Trials)))';
                nPuffs = trialData(j).nPuffs(blockIdx==k,:); %temp
                leftPuffs(blockIdx==k) = nPuffs(:,1) > nPuffs(:,2);
                rightPuffs(blockIdx==k) = nPuffs(:,1) < nPuffs(:,2);
            end

            %Sensory rule
            if isfield(Trials,"visualRule")
                forcedChoice(blockIdx==k) = [Trials.forcedChoice];
                visualRule(blockIdx==k) = [Trials.visualRule];
                tactileRule(blockIdx==k) = [Trials.tactileRule];
            end

            %Conditioned stimulus
            if isfield(Trials,"modalityRule") %Pavlovian linear track
                tactileCSRule(blockIdx==k) = [Trials.modalityRule]==StimulusModality('tactile');
                visualCSRule(blockIdx==k) = [Trials.modalityRule]==StimulusModality('visual');
                leftCSRule(blockIdx==k) = [Trials.sideRule]==StimulusLaterality('L');
                rightCSRule(blockIdx==k) = [Trials.sideRule]==StimulusLaterality('R');
                %Check if CS was presented
                CS = [Trials.CS];
                csPresented(blockIdx==k) = [CS.presented];
            end

            %Choices
            left(blockIdx==k) = [Trials.choice]==Choice.L;
            right(blockIdx==k) = [Trials.choice]==Choice.R;

            %Outcomes
            correct(blockIdx==k) = [Trials.choice]==[Trials.trialType]; 
           
            rewarded(blockIdx==k) = correct(blockIdx==k);
            if isfield(Trials,'rewardFactor')
            rewarded(blockIdx==k) = logical([Trials.rewardFactor]); %For cases where correct choice made but reward omitted or choice undefined (ie, Pavlovian Paradigm)
            end
            
            omit(blockIdx==k) = [Trials.choice]==Choice.nil;

            %Trials where mouse turns greater than pi/2 rad L or R in cue or memory segment
            forward(blockIdx==k) = getStraightNarrowTrials({Trials.position},[0, lCue(k)]);
            
            %Trials where mouse gets stuck after collision along cue segment
            stuck(blockIdx==k) = stuck_duration(blockIdx==k)>0;
            
            %Maze level
            level(blockIdx==k) = mazeLevel(k);
            
            %Check for Autopilot version of PLT
            autoPilot(blockIdx==k) = false;
            if isfield(logs.version(logs.block(k).versionIndex).variables,"cruisingSpeed") &&...
                    str2double(logs.version(logs.block(k).versionIndex).variables.cruisingSpeed)
                autoPilot(blockIdx==k) = true;
            end
        end

        %Derived trial masks
        if isfield(Trials,"modalityRule") %Pavlovian linear track
            omit = ~csPresented & ~rewarded & ~autoPilot; %Mouse did not run far enough to encounter stim or reward at end of maze
        end

        forward = forward & ~omit; %Exclude forward trials exceeding time limit
       
        leftCues = ...
            (leftTowers & (visualRule|visualCSRule)) |...
            (leftPuffs & (tactileRule|tactileCSRule)) |...
            (leftCSRule & (leftPuffs | leftTowers)); %Relevant cue
        rightCues = ...
            (rightTowers & (visualRule|visualCSRule)) |... 
            (rightPuffs & (tactileRule|tactileCSRule)) |...
            (rightCSRule & (rightPuffs | rightTowers)); %Relevant cue

        puffs = (leftPuffs | rightPuffs);
        towers = (leftTowers | rightTowers);

        visualCS    = towers & csPresented; %For "reduced" tasks like no distractors or pavlovian linear track
        tactileCS   = puffs & csPresented;
        leftCS      = (leftTowers | leftPuffs) & csPresented;
        rightCS     = (rightTowers | rightPuffs) & csPresented;

        csPlus =...
            (visualCS & visualCSRule) | (tactileCS & tactileCSRule) |...
            (leftCS & leftCSRule) | (rightCS & rightCSRule);
        csMinus =...
            (visualCS & tactileCSRule) | (tactileCS & visualCSRule) |...
            (leftCS & rightCSRule) | (rightCS & leftCSRule);
        noCS = ~(csPlus|csMinus);
        rewardOmission = csPlus & ~rewarded;
       
        noTowers = ~leftTowers & ~rightTowers;
        noPuffs = ~leftPuffs & ~rightPuffs;
        noCues = ~leftCues & ~rightCues; %No relevant cues
        
        [hiTowers, loTowers, hiPuffs, loPuffs] =...
            get_cueQuantiles(trialData(j), forward & ~forcedChoice, 3); %Three quantiles yields P<0.25 and P>=0.75
        hiCues = (hiTowers & visualRule) | (hiPuffs & tactileRule); %Relevant cue
        loCues = (loTowers & visualRule) | (loPuffs & tactileRule); %Relevant cue

        %Amend correct mask to reflect zero-cue trials
        unrewarded = ~rewarded;
        correct = correct & ~noCues; %Correct only if cues were presented (not random wins)
        err = ~(correct | omit | noCues); %exclude omission and zero-cue trials
        
        %Trials where alternative rules agree or conflict
        congruent = ...
            ~(forcedChoice | visualCSRule | tactileCSRule | leftCSRule | rightCSRule) &... %Exclude trials with no choice
            ((leftPuffs & leftTowers) | (rightPuffs & rightTowers)); %Relevant and irrelevant cues on same side
        conflict = ...
            ~(forcedChoice | visualCSRule | tactileCSRule | leftCSRule | rightCSRule) &... %Exclude trials with no choice
            ((leftPuffs & rightTowers) | (rightPuffs & leftTowers)); %Relevant and irrelevant cues on opposite sides

        %Simple and complex trial history masks
        trialMasks = getTrialHistoryMasks(struct(...
            'leftPuffs', leftPuffs, 'rightPuffs', rightPuffs,...
            'leftTowers', leftTowers, 'rightTowers', rightTowers,...
            'left', left, 'right', right,...
            'correct', correct, 'error', err, 'omit', omit,...
            'rewarded', rewarded, 'unrewarded', unrewarded));
        trialMasks = getCueValueMasks(trialMasks); %Previously rewarded/unrewarded cue
            
        %Exclusions
        exclude = omit | ~forward; %Additions made downstream, eg for warm-up blocks, etc
        exclude(ismember(blockIdx, excludeBlocks)) = true; %Exclude trials from blocks specified in excludeBadBlocks()

        %Save to struct
        trials(j) = struct(...
            'left',left,'right',right,...
            'towers',towers,...
            'leftTowers',leftTowers,'rightTowers',rightTowers, ... %Cue side
            'noTowers', noTowers, 'hiTowers', hiTowers, 'loTowers', loTowers,... %Cue count
            'puffs', puffs,...
            'leftPuffs',leftPuffs,'rightPuffs',rightPuffs,... %Cue side
            'noPuffs', noPuffs, 'hiPuffs', hiPuffs, 'loPuffs', loPuffs,... %Cue count
            'visualRule',visualRule,'tactileRule',tactileRule,'forcedChoice',forcedChoice,... %Rule
            'visualCSRule',visualCSRule,'tactileCSRule',tactileCSRule,... %"Pavlovian" Rule
            'leftCSRule', leftCSRule, 'rightCSRule', rightCSRule,... 
            'leftCues',leftCues,'rightCues', rightCues, 'noCues', noCues,... %Relevant cue
            'hiCues', hiCues, 'loCues', loCues,... %Relevant cue
            'tactileCS', tactileCS, 'visualCS', visualCS,'leftCS', leftCS, 'rightCS', rightCS,...
            'csPlus', csPlus,'csMinus', csMinus, 'noCS', noCS, 'rewardOmission', rewardOmission,...            
            'correct',correct,'error', err, 'omit', omit,...
            'rewarded',rewarded,'unrewarded',unrewarded,... %Outcome % 'priorLeft',[0, left(1:end-1)],'priorRight',[0, right(1:end-1)],... %Trial history            % 'priorCorrect',[0, correct(1:end-1)],'priorError',[0, err(1:end-1)],...
            'priorLeftPuffs',      trialMasks.priorLeftPuffs,... %Cue history
            'priorRightPuffs',     trialMasks.priorRightPuffs,... 
            'priorLeftTowers',     trialMasks.priorLeftTowers,... 
            'priorRightTowers',    trialMasks.priorRightTowers,... 
            'priorLeft',           trialMasks.priorLeft,... %Choice history
            'priorRight',          trialMasks.priorRight,... 
            'priorCorrect',        trialMasks.priorCorrect,... %Outcome history
            'priorError',          trialMasks.priorError,...
            'priorRewarded',       trialMasks.priorRewarded,... %Outcome history
            'priorUnrewarded',     trialMasks.priorUnrewarded,...
            'repeatPuffSide',      trialMasks.repeatPuffSide,... %Cue repetition
            'switchPuffSide',      trialMasks.switchPuffSide,...
            'repeatTowerSide',     trialMasks.repeatTowerSide,...
            'switchTowerSide',     trialMasks.switchTowerSide,...
            'leftPuffsValued',     trialMasks.leftPuffsValued,... %Rewarded on previous presentation
            'leftPuffsDevalued',   trialMasks.leftPuffsDevalued,... %Unrewarded on previous presentation
            'rightPuffsValued',    trialMasks.rightPuffsValued,...
            'rightPuffsDevalued',  trialMasks.rightPuffsDevalued,...
            'leftTowersValued',    trialMasks.leftTowersValued,...
            'leftTowersDevalued',  trialMasks.leftTowersDevalued,...
            'rightTowersValued',   trialMasks.rightTowersValued,...
            'rightTowersDevalued', trialMasks.rightTowersDevalued,...
            'puffSideValued',      trialMasks.puffSideValued,... %Collapsed across sides; was current side previously rewarded?
            'puffSideDevalued',    trialMasks.puffSideDevalued,...
            'towerSideValued',     trialMasks.towerSideValued,...
            'towerSideDevalued',   trialMasks.towerSideDevalued,...
            'conflict',conflict,'congruent',congruent,...
            'forward',forward,'stuck',stuck,...
            'exclude',exclude,...
            'level',level,...
            'blockIdx',blockIdx);

        %--- Modify trialData based on trials (trial masks) ----------------------------------------

        %Response time
        trialData(j).response_time(~forward | omit) = NaN;

        %Additional event times
        [eventTimes.reward, eventTimes.noReward]     = deal(NaN); %Time of Reward/noReward--used for encoding model
        [eventTimes(rewarded).reward]     = eventTimes(rewarded).outcome;
        [eventTimes(unrewarded).noReward]     = eventTimes(unrewarded).outcome;
        trialData(j).eventTimes = eventTimes; %Store in output struct

        %Median inter-cue interval
        interTowerIntervals = [...
            arrayfun(@(idx) single(diff(eventTimes(idx).leftTowers)), find(forward),'UniformOutput',false),...
            arrayfun(@(idx) single(diff(eventTimes(idx).rightTowers)), find(forward),'UniformOutput',false)];
        medianTowerInterval = median([interTowerIntervals{:}],'omitmissing');
        interPuffIntervals = [...
            arrayfun(@(idx) single(diff(eventTimes(idx).leftPuffs)), find(forward),'UniformOutput',false),...
            arrayfun(@(idx) single(diff(eventTimes(idx).rightPuffs)), find(forward),'UniformOutput',false)];
        medianPuffInterval = median([interPuffIntervals{:}],'omitmissing');

        %Response delay (latency from turn-entry to choice)
        if any([eventTimes.turnEntry])
            turnTime = [eventTimes.turnEntry]-[eventTimes.logStart];
            trialData(j).response_delay = trialData(j).response_time - turnTime';
        end

        %--- Session data ------------------------------------------------------------------

        %Block data
        [reward_scale, nTrials, nCompleted, nForward,...         %Initialize
            pCorrect, pCorrect_congruent, pCorrect_conflict, pOmit,...
            pLeftTowers, pLeftPuffs, pLeftCues, pStuck,...
            median_velocity, median_pSkid, median_pStuckDuration] = deal([]);
        movmeanAccuracy = struct('all',[],'congruent',[],'conflict',[]);
        maxmeanAccuracy = struct('all',[],'congruent',[],'conflict',[]);

        ruleNames = ["forcedChoice","visualRule","tactileRule","modalityRule","sideRule"];
        rule = strings(1,numel(logs.block));
        for k = 1:numel(logs.block)
            %Task rule: tactile/visual task
            for kk = 1:numel(ruleNames)
                if isfield(maze(k),ruleNames(kk)) && logical(str2double(maze(k).(ruleNames(kk))))
                    rule(k) = ruleNames(kk);
                    break
                end
            end

            if mean(rewarded)>0 && mean(csMinus|csPlus)==0
                rule(k) = "rewardPreExposure";
            elseif mean(rewarded)==0
                rule(k) = "csPreExposure";
            elseif rule(k)=="visualRule"
                rule(k) = "visual";
            elseif rule(k)=="tactileRule"
                rule(k) = "tactile";
            elseif rule(k)=="modalityRule"
                enumeration = str2double(maze(k).modalityRule); %enumeration:= {0,1,2} for {bimodal,tactile,visual}
                rule(k) = strjoin([string(StimulusModality(enumeration)),'CS'],''); 
            elseif rule(k)=="sideRule"
                rule(k) = "leftCS";
                enumeration = str2double(maze(k).sideRule); %enumeration:= {0,1,2} for {bilateral,left,right}
                if StimulusLaterality(enumeration)=="R"
                     rule(k) = "rightCS";
                end
            end

            reward_scale(k) = [logs.block(k).trial(1).rewardScale];

            %Block statistics
            fwdIdx = forward & blockIdx==k; %Forward trials: mouse did not turn back
            nTrials(k) = numel(logs.block(k).trial);
            nCompleted(k) = sum(~omit & blockIdx==k);
            nForward(k) = sum(fwdIdx);
            pCorrect(k) = mean(correct(~omit & ~noCues & blockIdx==k));
            pCorrect_congruent(k) = mean(correct(~omit & ~noCues & congruent & blockIdx==k));
            pCorrect_conflict(k) = mean(correct(~omit & ~noCues & conflict & blockIdx==k));
            pOmit(k) = mean(omit(blockIdx==k));

            %Sensory cues
            pLeftTowers(k) = sum(leftTowers(blockIdx==k))... %Proportion of tower-trials w/ towers on left
                /sum(leftTowers(blockIdx==k)|rightTowers(blockIdx==k));
            pLeftPuffs(k) = sum(leftPuffs(blockIdx==k))... %Same for puffs
                /sum(leftPuffs(blockIdx==k)|rightPuffs(blockIdx==k));
            pLeftCues(k) = sum(leftCues(blockIdx==k))... %Same for relevant cues
                /sum(leftCues(blockIdx==k)|rightCues(blockIdx==k));

            pZeroTowers(k) = sum(noTowers(blockIdx==k))... %Proportion of trials with no towers
                /sum(blockIdx==k);
            pZeroPuffs(k) = sum(noPuffs(blockIdx==k))... %Same for puffs
                /sum(blockIdx==k);
            pZeroTowersPuffs(k) = sum(noTowers(blockIdx==k) & noPuffs(blockIdx==k))... %No towers or puffs
                /sum(blockIdx==k);
            
            %Reward Delay (primarily for PLT)
            rewardDelay = 0;
            if isfield(logs.version(end).variables, 'rewardDelay')
                rewardDelay = str2double(logs.version(end).variables.rewardDelay);
            end

            %Mean Lick Counts
            meanLicksTactileCS(k) = mean(nLicksCue(tactileCS & blockIdx==k));
            meanLicksVisualCS(k)  = mean(nLicksCue(visualCS & blockIdx==k));
            meanLicksLeftCS(k)    = mean(nLicksCue(leftCS & blockIdx==k));
            meanLicksRightCS(k)   = mean(nLicksCue(rightCS & blockIdx==k));          

            meanLicksCSPlus(k)    = mean(nLicksCue(csPlus & blockIdx==k));
            meanLicksCSMinus(k)   = mean(nLicksCue(csMinus & blockIdx==k));           
            
            meanLicksReward(k) = mean(nLicksReward(rewarded & blockIdx==k));

            %Motor
            pStuck(k) = mean(stuck(~omit & blockIdx==k));
            median_velocity(k) = median(trialData(j).mean_velocity(fwdIdx,2)); %Median velocity across all completed trials (x,y,theta)
            median_pSkid(k) = median(trialData(j).pSkid(fwdIdx)); %Median proportion of maze where mouse skidded along walls
            median_pStuckDuration(k) = median(trialData(j).stuck_duration(fwdIdx),'omitnan');
            median_duration_cueRegion(k) = median(trialData(j).duration_cueRegion(fwdIdx),'omitnan');

            %Perceptual bias
            leftSensitivity = sum(leftCues(left & blockIdx==k))/sum(leftCues(blockIdx==k));
            rightSensitivity = sum(rightCues(right & blockIdx==k))/sum(rightCues(blockIdx==k));
            bias(k) = rightSensitivity-leftSensitivity;

            %Motor bias
            median_response_delay = median(trialData(j).response_delay(fwdIdx));
            median_delay_bias = median(trialData(j).response_delay(fwdIdx & right))...
                - median(trialData(j).response_delay(fwdIdx & left));

            %Moving average correct rate (100 trial moving window)
            tempIdx = blockIdx==k & ~exclude & ~noCues;
            tempCorrect = double(correct(tempIdx));
            tempCongruent = congruent(tempIdx);
            tempConflict = conflict(tempIdx);
            tempZeroCue = noTowers(tempIdx)|noPuffs(tempIdx);
            hits = struct('all',tempCorrect,'congruent',tempCorrect,'conflict',tempCorrect);
            hits.congruent(tempConflict|tempZeroCue) = NaN;
            hits.conflict(tempCongruent|tempZeroCue) = NaN;
            for fields = ["all","congruent","conflict"]
                movmeanAccuracy(k).(fields) = movmean(hits.(fields),[99 0],'omitnan','Endpoints','discard');
                maxmeanAccuracy(k).(fields) = max(movmeanAccuracy(k).(fields));
                if isempty(maxmeanAccuracy(k).(fields))
                    maxmeanAccuracy(k).(fields) = NaN;
                end
            end

            %Moving average perceptual bias
            hits = struct('left',NaN(1,sum(blockIdx==k)),'right',NaN(1,sum(blockIdx==k)));
            hits.left(leftCues(blockIdx==k)) = left(leftCues & blockIdx==k);
            hits.right(rightCues(blockIdx==k)) = right(rightCues & blockIdx==k);
            leftSensitivity = movmean(hits.left,[99 0],'omitnan','Endpoints','discard');
            rightSensitivity = movmean(hits.right,[99 0],'omitnan','Endpoints','discard');
            movmeanAccuracy(k).bias = rightSensitivity-leftSensitivity;

        end

        %Psychometric curves & histogram of cue counts for whole session
        cueHistogram = struct('puffs',[],'towers',[],'edges',[]);
        nBins = 4; %bins per cueSide
        exclMask = trials(j).exclude | trials(j).forcedChoice;
        psychometric.choice = getPsychometricCurve("right", trialData(j), trials(j), ~exclMask, nBins);
        psychometric.outcome = getPsychometricCurve("correct", trialData(j), trials(j), ~exclMask, nBins);
       
        %Cue histogram
        nTowers = trialData(j).nTowers;
        nPuffs = trialData(j).nPuffs;
        edges = -max(abs([nTowers(:); nPuffs(:)])) : max(abs([nTowers(:); nPuffs(:)])+1);
        cueHistogram.towers = histcounts(diff(nTowers,[],2), edges);
        cueHistogram.puffs = histcounts(diff(nPuffs,[],2), edges);
        cueHistogram.edges = edges;

        %Histogram of omissions for each cue count
        cueHistogram.omit.towers = histcounts(diff(nTowers(trials(j).omit,:),[],2), edges);
        cueHistogram.omit.puffs = histcounts(diff(nPuffs(trials(j).omit,:),[],2), edges);

        %Store session data
        sessions(j) = struct(...
            'session_date', datetime(sessionDate(j)),...
            'level', mazeLevel,...
            'taskRule', rule,...
            'reward_scale', reward_scale,...
            'maxSkidAngle', maxSkidAngle,...
            'lCue',arrayfun(@(B) lCue(B), 1:numel(logs.block)),...
            'lMem',arrayfun(@(B) lMem(B), 1:numel(logs.block)),...
            'lMaze',arrayfun(@(B) lMaze(B), 1:numel(logs.block)),...
            'rewardDelay', rewardDelay,...
            'nTrials', nTrials,...
            'nCompleted', nCompleted,...
            'nForward', nForward,...
            'pCorrect', pCorrect,...
            'pCorrect_congruent', pCorrect_congruent,...
            'pCorrect_conflict', pCorrect_conflict,...
            'pOmit', pOmit,...
            'pLeftTowers', pLeftTowers,...
            'pLeftPuffs', pLeftPuffs,...
            'pLeftCues', pLeftCues,...
            'pZeroTowers', pZeroTowers,... %Trials with no towers
            'pZeroPuffs', pZeroPuffs,... %Trials with no puffs
            'pZeroTowersPuffs', pZeroTowersPuffs,... %Trials with no towers or puffs
            'pStuck', pStuck,...
            'meanLicksTactileCS', meanLicksTactileCS,...
            'meanLicksVisualCS',  meanLicksVisualCS,...
            'meanLicksLeftCS', meanLicksLeftCS,...
            'meanLicksRightCS',  meanLicksRightCS,...
            'meanLicksCSPlus', meanLicksCSPlus,...
            'meanLicksCSMinus',  meanLicksCSMinus,...
            'meanLicksReward', meanLicksReward,...
            'normLicksTactileCS', meanLicksTactileCS/meanLicksReward,... %Normalized by meanLicksReward
            'normLicksVisualCS',  meanLicksVisualCS/meanLicksReward,...
            'normLicksLeftCS', meanLicksLeftCS/meanLicksReward,...
            'normLicksRightCS',  meanLicksRightCS/meanLicksReward,...
            'normLicksCSPlus', meanLicksCSPlus/meanLicksReward,...
            'normLicksCSMinus',  meanLicksCSMinus/meanLicksReward,...
            'movmeanAccuracy', movmeanAccuracy,...
            'maxmeanAccuracy', [maxmeanAccuracy.all],...
            'maxmeanAccuracy_congruent', [maxmeanAccuracy.congruent],...
            'maxmeanAccuracy_conflict', [maxmeanAccuracy.conflict],...
            'median_velocity', median_velocity,... %Mean velocity across all completed trials (x,y,theta)
            'median_response_delay', median_response_delay,... %Median delay between turn entry and choice
            'median_delay_bias', median_delay_bias,... %Diff median delay R-L
            'median_pSkid', median_pSkid,... %Mean proportion of maze where mouse skidded along walls
            'median_pStuckDuration', median_pStuckDuration,...
            'median_duration_cueRegion', median_duration_cueRegion,...
            'medianTowerInterval', medianTowerInterval,...
            'medianPuffInterval', medianPuffInterval,...
            'bias', bias,...
            'psychometric', psychometric,...
            'cueHistogram', cueHistogram,...
            'excludeBlocks', excludeBlocks,...
            'new_remote_path_behavior_file', dataPath);

        clearvars -except i subjects sessions trials trialData key sessionDate
    end

    %Assign fields to current subject
    subjects(i).trials      = trials;
    subjects(i).trialData   = trialData;
    subjects(i).sessions    = sessions;

    %Remove excluded sessions
    fields = ["logs","trials","trialData","sessions"];
    exclSessionIdx = cellfun(@isempty,{subjects(i).sessions.session_date});
    for j=1:numel(fields)
        subjects(i).(fields(j)) = subjects(i).(fields(j))(~exclSessionIdx);
    end

    clearvars trials trialData sessions;
end

%------- Internal Functions -----------------------------------------------

function speed = calcRunningSpeed( sensorDots )

sensorDots = cellfun(@double, sensorDots, 'UniformOutput', false);  %Displacement matrix of size nIterations x 5: [??, ??, -dY, dX, dT]
dotsPerRev = 26059/10;
cmPerRev = 63.5; %**Check Rig for measurement**
for i = 1:numel(sensorDots)
    dYdX = double(sensorDots{i}(:,3:4)).*[-1,1]; %Displacement matrix of size nIterations x 2: [-dY, dX]
    dT = double(sensorDots{i}(:,5))./1000; %Elapsed time since last iteration (ms-->s)
    dMagnitude = vecnorm(dYdX,2,2).*[sign(dYdX(:,1))]; %Assign speed the sign of Y
    dotsPerSecond = dMagnitude./dT;
    revsPerSecond = dotsPerSecond/dotsPerRev;
    speed{i} = revsPerSecond*cmPerRev; %Speed in cm
end

% Ball circumference = 63.5 cm (from RigParameters.m)
% Dots per Rev = 26059/10

% From function moveArduinoLinearVelocityMEX(vr):
% 
% % Obtain the displacement recorded by one sensor (here the second sensor)
% [dy1,dx1,dY,dX,dT]= arduinoReader('get');
% rawData           = [dy1, dx1, dY, dX, dT];         % For logging