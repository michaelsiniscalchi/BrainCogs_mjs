function [ calculate, summarize, figures, mat_file, params ] = params_PavlovianT2V_VTA( dirs, expData, options )

%Handle input args
if nargin<3
    options = struct();
end

%% CALCULATE OR RE-CALCULATE RESULTS
calculate.combined_data             = false;  %Combine relevant behavioral and imaging data in one MAT file ; truncate if necessary
calculate.cellF                     = false; %Extract cellf and neuropilf from ROIs, excluding overlapping regions and extremes of the FOV
calculate.dFF                       = false; %Calculate dF/F, with optional neuropil subtraction
calculate.align_signals             = false; %Interpolate dF/F and align to behavioral events
calculate.trial_average_dFF         = false; %dF/F averaged over specified subsets of trials
calculate.kinematic_average_dFF     = false; %dF/F averaged over binned running speed and acceleration
calculate.encoding_model            = false; %Encoding model
calculate.encoding_stats            = false; %Stats, eg pValues for each regressor and pSignificant neurons

%% SUMMARIZE RESULTS
summarize.behavior                  = false;
summarize.imaging                   = false;
summarize.trialAvgFluo              = false;
summarize.encoding                  = false;
summarize.pickle2mat                = false;
summarize.neuroBehCorr              = false;

summarize.selectivity               = false;
summarize.stats                     = false; %Descriptive stats; needed for all summary plots

summarize.table_experiments         = false;
summarize.table_descriptive_stats   = false;
summarize.table_comparative_stats   = false;

%% PLOT RESULTS

% Behavior
figures.session_summary                 = false;
% Imaging 
figures.FOV_mean_projection             = false;
figures.timeseries                      = false; %Plot all timeseries for each session
% Combined
figures.trial_average_dFF               = false;  %Overlay traces for distinct choices, outcomes, and rules (CO&R)
figures.kinematic_average_dFF           = false;  %Fluorescence as a function of running speed, heading, etc
figures.encoding_observedVsPredicted        = false;   %Observed vs. predicted dFF, etc.
figures.encoding_predictedTrialAvg          = false;   %Predicted dFF, contrasting trial subsets
figures.encoding_eventKernels               = false;   %Stimulus kernel estimates
figures.encoding_coefficients               = false;   %Coefficient estimates for individual predictors (velocity, etc.)
figures.encoding_eventKernelsByPerformance  = false;   %Stimulus kernel estimates
figures.encoding_eventKernelsByPsyTrack     = false;   %Stimulus kernel estimates
figures.encoding_cv                         = false;   %Cross-validation of lambda, ridge traces, etc.

figures.heatmap_modulation_idx              = false;  %Heatmap of selectivity idxs for COR for each session

% Summary
figures.summary_neuroBehCorr            = false; %Neurobehavioral correlates
figures.summary_population_nbCorr       = false; %Summaries across cells, by subject
figures.summary_behavior                = false; %Summary of descriptive stats, eg, nTrials and {trials2crit, pErr, oErr} for each rule
figures.summary_bootAvg                 = false; %Requires options.figures.trial_avg_dFF = true;
figures.summary_bootAvg_longitudinal    = false; 
figures.summary_timeAvg_longitudinal    = false; 
figures.summary_dff_heatmap_bySession   = false; 
figures.summary_selectivity_heatmap     = false; %Heatmap of time- or position-locked selectivity
figures.summary_selectivity_histogram   = false; %Histogram of time-locked selectivity
figures.summary_modulation				= false; %Box/line plots of selectivity results grouped by rule/learning stage for comparison

% Validation
figures.validation_ROIs                 = false;
figures.validation_alignment            = false;

%Amend params based on input options
if isfield(options, 'calculate') %For setting params from SLURM, etc.
    for f = string(fieldnames(options.calculate))'
        calculate.(f) = options.calculate.(f);
    end
end

%Amend params based on input options
if isfield(options, 'summarize') %For setting params from SLURM, etc.
    for f = string(fieldnames(options.summarize))'
        summarize.(f) = options.summarize.(f);
    end
end

if isfield(options, 'figures') %For setting params from SLURM, etc.
    for f = string(fieldnames(options.figures))'
        figures.(f) = options.figures.(f);
    end
end

%General data for cellular fluorescence 
calculate.fluorescence = false;
if any([calculate.cellF, calculate.dFF,... 
        calculate.align_signals,...
        calculate.trial_average_dFF,...
        calculate.kinematic_average_dFF,...
		calculate.encoding_model,...
        calculate.encoding_stats])
	calculate.fluorescence = true;
end

%Load data for main figures
figures.encoding_model = false;
if any([figures.encoding_observedVsPredicted,... 
        figures.encoding_predictedTrialAvg,...
        figures.encoding_eventKernels,...
		figures.encoding_coefficients,...
        figures.encoding_cv,...
        figures.encoding_eventKernelsByPerformance,...
        figures.encoding_eventKernelsByPsyTrack])
	figures.encoding_model = true;
end

%% PATHS TO SAVED DATA
%By experiment
mat_file.stack_info             = @(idx) fullfile(dirs.data,expData(idx).sub_dir,'stack_info.mat');
mat_file.img_beh                = @(idx) fullfile(dirs.results,expData(idx).sub_dir,'img_beh.mat');
mat_file.results.cellFluo       = @(idx) fullfile(dirs.results,expData(idx).sub_dir,'results.mat');
mat_file.results.encoding       = @(idx, mdlName) fullfile(dirs.results, expData(idx).sub_dir,...
                                    strjoin(['encodingMdl-', mdlName, '.mat'], ''));
mat_file.results.encoding_cell  = @(idx, mdlName, cellID) fullfile(dirs.results, expData(idx).sub_dir,...
                                    strjoin(['encodingMdl-', mdlName, '-cell', cellID, '.mat'], ''));
%Aggregated by subject
mat_file.summary.imgBehavior    = @(subjID) fullfile(dirs.summary, subjID, 'imgBehavior.mat'); %Behavior from imaging sessions
mat_file.summary.behavior       = @(subjID) fullfile(dirs.summary, subjID, 'behavior.mat');
mat_file.summary.trialDFF       = @(subjID) fullfile(dirs.summary, subjID, 'trialDFF.mat');
mat_file.summary.trialAvgFluo   = @(subjID) fullfile(dirs.summary, subjID, 'trialAvgFluo.mat'); 
mat_file.summary.psyTrack       = @(subjID) fullfile(dirs.summary, subjID, 'psyTrack.mat');
mat_file.summary.encoding       = @(subjID, mdlName) fullfile(dirs.summary, subjID,...
                                    strjoin(['encodingMdl-', mdlName, '.mat'], ''));
mat_file.summary.neuroBehCorr    = @(subjID, mdlName) fullfile(dirs.summary, subjID,... 
                                    strjoin(['neuroBehCorr-', mdlName, '.mat'], ''));

%Aggregated across subjects
% mat_file.summary.behavior       = fullfile(dirs.summary,'behavior.mat');
mat_file.summary.imaging        = fullfile(dirs.summary,'imaging.mat');
mat_file.summary.selectivity    = fullfile(dirs.summary,'selectivity.mat');
mat_file.stats                  = fullfile(dirs.summary,'summary_stats.mat');
mat_file.validation             = fullfile(dirs.summary,'validation.mat');
%Figure Data
mat_file.figData.fovProj        = @(sessionID) fullfile(dirs.figures,'FOV projections',['figData-',sessionID,'.mat']); %Directory created in code block for figure

%% HYPERPARAMETERS FOR ANALYSIS

% Behavior

% Cellular fluorescence calculations
params.fluo.exclBorderWidth     = 10; %For calc_cellF: n-pixel border of FOV to be excluded from analysis
params.fluo.F0_duration         = 60; %Window for calculating F0, in seconds

% Interpolation and alignment
params.align.timeWindow     = [-1 8]; %Also used for bootavg, etc.
params.align.positionWindow = [-inf inf]; %Also used for bootavg, etc. ***CHECK IF UNUSED HERE***
params.align.interdt        = []; %Query intervals for interpolation in seconds (must be <0.5x original dt; preferably much smaller.)
params.align.binWidth       = 10; %Spatial bins in cm

% Trial averaging
params.bootAvg.timeWindow       = params.align.timeWindow; %Also used for bootavg, etc.
params.bootAvg.positionWindow   = params.align.positionWindow; %Also used for bootavg, etc.
params.bootAvg.dsFactor         = 1; %Downsample from interpolated rate of 1/params.interdt
params.bootAvg.nReps            = 1000; %Number of bootstrap replicates
params.bootAvg.CI               = 90; %Confidence interval as decimal
params.bootAvg.subtractBaseline = false;
params.bootAvg.smoothWin        = 6; %Smoothing window in samples for peak finding, averaging, etc.
params.bootAvg.avgWin           = 1; %Time interval (s) post-cue, or surrounding peak, for averaging
params.bootAvg                  = specBootAvgParams_plt(params.bootAvg); %params.bootAvg.trigger(1:3) = "start","firstcue","outcome", etc...

% Kinematic correlates
params.kinematicAvg.binWidth            = struct("speed", 10, "acceleration", 25, "heading", 0.1); %In cm/s or rad
params.kinematicAvg.smoothing_window    = 25; %In samples
params.kinematicAvg.extreme_cutoff      = 99; %Percentile of speed, heading, etc.

% Encoding model defaults (more spec for multiuple models in specEncodingParams)
params.encoding.dsFactor            = 1; %Downsample from interpolated rate of 1/params.interdt
params.encoding.regularization      = "ridge";
params.encoding.lambda              = [0 logspace(-3, 6, 19)]; %series of lambda values for cross-validation
params.encoding.lambda_kfolds       = 5;
params.encoding.getRidgeTrace       = true;

params.encoding.alpha               = 0.01;
params.encoding.nShuffles           = 200; %Number of shuffles for generating null distribution

params.encoding.modelName           = "FM"; %"FM_cueTypeXpos"; %"FM_cueTypeXpos" "posXcueSide_pos","only_posXcueSide", "only_posXcueType", 'firstCuesRewVelPos' 'only_position' "FM" 
if isscalar(params.encoding.modelName)
    params.encoding                 = specEncodingParams(params.encoding);
end

%% SUMMARY STATISTICS
colors = getFigColors();
params.summary.trialAvg = specSummaryTrialAvgParams(colors);

%% GLOBAL SETTINGS
params.figs.all.colors = colors;

%% FIGURE: MEAN PROJECTION FROM EACH FIELD-OF-VIEW
params.figs.fovProj.projType        = 'varProj'; %'meanProj' or 'varProj'
params.figs.fovProj.calcProj        = true; %Calculate or re-calculate projection from substacks for each trial (time consuming).
params.figs.fovProj.blackLevel      = 20; %As percentile 20
params.figs.fovProj.whiteLevel      = 97; %As percentile 99.7
c = [zeros(256,1) linspace(0,1,256)' zeros(256,1)];
params.figs.fovProj.colormap        = c;
params.figs.fovProj.overlay_ROIs    = true; %Overlay outlines of ROIs
params.figs.fovProj.overlay_npMasks = false; %Overlay outlines of neuropil masks

%% FIGURE: CELLULAR FLUORESCENCE TIMESERIES FOR ALL NEURONS
p = params.figs.all; %Global figure settings: colors structure, etc.
% [p.expIDs, p.cellIDs] = list_exampleCells('timeseries');
p.expIDs           = [];
p.cellIDs          = [];
p.trialMarkers     = true;
p.trigTimes        = 'outcome'; %'cueTimes' or 'responseTimes'
p.dsFactor         = 1; %Downsample factor **if necessary, change to binning or smoothing**
p.ylabel_cellIDs   = true;
p.spacing          = 10; %Spacing between traces in SD 
p.FaceAlpha        = 0.2; %Transparency for rule patches
p.LineWidth        = 1; %LineWidth for dF/F
p.Color            = struct('correct',colors.correct, 'error', colors.err); %Revise with params.figs.all.colors

params.figs.timeseries = p;
clearvars p;
%% FIGURE: TRIAL-AVERAGED CELLULAR FLUORESCENCE

% -------Trial Averaging: choice, outcome, and rule-------------------------------------------------
% [p.expIDs, p.cellIDs] = list_exampleCells('bootAvg');
p.expIDs     = [];
p.cellIDs    = [];
p.panels = specBootAvgPanels_plt( params.figs );

params.figs.bootAvg = p;
clearvars p

%% FIGURE: CELLULAR FLUORESCENCE AS A FUNCTION OF RUNNING SPEED
% i=1;
% p(i).title = "Running Speed";
% p(i).color = ;
params.figs.kinematicAvg = struct(...
    'colors', struct('speed', colors.green, 'acceleration', colors.green2, 'heading', colors.orange),...
    'xLabel', struct('speed', "Running speed (cm/s)", 'acceleration', "Acceleration (cm*s^-2)", 'heading', "Heading (rad)"),...
    'tickLabelFormat', '%.2f');

%% FIGURE: Single-unit encoding model

params.figs.encoding.panels = specEncodingPanels( params.figs ); %For observed vs. predicted dF/F

params.figs.encoding.panels_contrast = specEncodingPanels_contrast( params.figs ); %left-cue vs. right-cue, etc

%% SUMMARY FIGURE: Trial-Averaged dF/F
params.figs.summary_performance = struct(...
    'markerSize', 5,...
    'omitShaping', true);

%% SUMMARY FIGURE: Trial-Averaged dF/F
%Panel specification
P = specBootAvgPanels_plt( params.figs );
comparisons = [...
    "start-priorOutcome",...
    "cue-modality",...
    "puff-side",...
    "tower-side",...
    "outcome",...
    "outcome-priorOutcome",...
    ];
   
%     
P = P(ismember([P.comparison], comparisons));
[P.gridSize] = deal([5,7]); %General grid layout
[P([P.comparison]=="cue-region").gridSize] = deal([6,1]); %Specify for figs with multiple subplots
[P.yLabel] = deal("Cell. fluo. (dF/F)");
params.figs.summaryBootAvg.panels = P;
%Additional params
params.figs.summaryBootAvg.tickLabelFormat = '%.2f';
params.figs.summaryBootAvg.lineWidth = 0.5;
params.figs.summaryBootAvg.fontSize = 6;
clearvars P

%Summary by cell (longitudinal layout)
params.figs.summaryBootAvgLongitudinal = params.figs.summaryBootAvg; %Copy summary boot fig params
P = specBootAvgPanels_plt( params.figs ); %Get panels
% comparisons = ["cueRegion-priorOutcome", "cueRegion-outcome", "cueRegion-puffSide", "cueRegion-towerSide", "cueRegion-zeroCues-cueType"];
comparisons = [...
    "start-priorOutcome",...
    "cue-modality",...
    "puff-side",...
    "tower-side",...
    "outcome",...
    "outcome-priorOutcome",...
    "expected-unexpected-reward",...
    ];
  
P = P(ismember([P.comparison], comparisons));
[P.gridSize] = deal([3,5]); %General grid layout
[P.yLabel] = deal("Cell. fluo. (dF/F)");
params.figs.summaryBootAvgLongitudinal.panels = P;
%Other settings
params.figs.summaryBootAvgLongitudinal.minNumSessions = 3; %Minimum number of tracked sessions
clearvars P

%Summary Figure: time-averaged dF/F compared across trigger/trialType combinations
P = rmfield(params.figs.summaryBootAvgLongitudinal, "panels");
P.lineWidth = 2;
P.shadeAlpha = 0.1;
P.shadeOffset = 0.5;
P.fontSize = 14;

i=1;
% P.comparisons(i).title      = "Cue vs Reward Response Across Sessions"; 
% P.comparisons(i).name       = "csPlus-reward"; 
% P.comparisons(i).labels     = ["CS+", "CS-"]; 
% P.comparisons(i).trigger    = ["firstCue", "outcome"]; %remember to specify trialType=csPlus_rewarded for both cue and outcome response analysis
% P.comparisons(i).trialType  = ["csPlus", "rewarded_csPlus"]; 
% P.comparisons(i).colors     = {colors.data, colors.rewarded};
% i=i+1;
% P.comparisons(i).title      = "CS+ vs CS- Response Across Sessions"; 
% P.comparisons(i).name       = "csPlus-csMinus"; 
% P.comparisons(i).labels     = ["CS+", "CS-"]; 
% P.comparisons(i).trigger    = ["firstCue", "firstCue"]; %remember to specify trialType=csPlus_rewarded for both cue and outcome response analysis
% P.comparisons(i).trialType  = ["csPlus", "csMinus"]; 
% P.comparisons(i).colors     = {colors.rewarded, colors.unrewarded}; 
% i=i+1;
P.comparisons(i).title      = "CS Response Across Sessions"; 
P.comparisons(i).name       = "allCS"; 
P.comparisons(i).labels     = ["tactileCS", "visualCS", "leftCS", "rightCS"]; 
P.comparisons(i).trigger    = ["firstCue", "firstCue","firstCue", "firstCue"]; %remember to specify trialType=csPlus_rewarded for both cue and outcome response analysis
P.comparisons(i).trialType  = ["tactileCS", "visualCS", "leftCS", "rightCS"]; 
P.comparisons(i).colors     = {colors.tactile, colors.visual, colors.left, colors.right2}; 

params.figs.summaryTimeAvgLongitudinal = P; 
clearvars P

%Summary heatmap of dF/F in all trials of each session
P.lineWidth = 10;
P.fontSize = 12;
P.visible = "off"; %Set figure visibility 

i=1;
% P.title(i)          = "Start of Trial";
% P.trigger(i)        = "start";
% P.trialTypes{i}     = ["forward"];
% P.colors{i}         = {colors.gray};
% 
% i=i+1;
% P.title(i)          = "CS Onset";
% P.trigger(i)        = "firstCue";
% P.trialTypes{i}     = ["csPlus", "csMinus"];
% P.colors{i}         = {colors.csPlus, colors.csMinus};
% 
% i=i+1;
% P.title(i)          = "CS Onset";
% P.trigger(i)        = "firstCue";
% P.trialTypes{i}     = ["tactileCS", "visualCS"];
% P.colors{i}         = {colors.purple2, colors.blue2};

% i=i+1;
P.title(i)          = "CS Onset";
P.trigger(i)        = "firstCue";
P.trialTypes{i}     = ["leftCS", "rightCS"];
P.colors{i}         = {colors.left, colors.right};

% i=i+1;
% P.title(i)          = "Outcome Onset";
% P.trigger(i)        = "outcome";
% P.trialTypes{i}     = ["csPlus","csMinus","noCS"];
% P.colors{i}         = {colors.csPlus, colors.csMinus, colors.noCues};

params.figs.summaryHeatmapTrialDFF = P;