function [ Beh, Beh_vect ] = filterImgSessions_plt(sessions)

%Aggregate scalar session data in struct array
for i = 1:numel(sessions)
    %General Session Data
    for f = ["session_date", "taskRule", "nTrials", "nCompleted",...
            "meanLicksTactileCS","meanLicksVisualCS","meanLicksLeftCS","meanLicksRightCS",...
            "meanLicksCSPlus","meanLicksCSMinus","meanLicksReward"]
        Beh(i).(f) = sessions(i).(f);
    end   
end

%Aggregate in single struct with vector-valued terminal fields
for f = string(fieldnames(Beh))'
    Beh_vect.(f) = [Beh.(f)];
end