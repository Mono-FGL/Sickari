classdef Level5 < matlab.ui.componentcontainer.ComponentContainer
    % Properties that correspond to underlying components
    properties (Access = private, Transient, NonCopyable)
        LevelContentPanel      matlab.ui.container.Panel
        FeedbackLabel          matlab.ui.control.Label
        SubmitButton           matlab.ui.control.Button
        PasskeyEditField       matlab.ui.control.EditField
        PasskeyEditFieldLabel  matlab.ui.control.Label
        StageLabel             matlab.ui.control.Label
        PuzzleTitleLabel       matlab.ui.control.Label
        PuzzleAxes             matlab.ui.control.UIAxes
    end
    properties (Access = private)
        SimTimer          = [];
        CurrentLevel      = 5;
        CurrentStage      = 1;
        TotalSublevels    = 3;
        GameEngine        = [];
        HasInitialized    = false;
        IsCleaningUp      = false;
        LevelClosing      = false;
        isSubmitting      = false;
        
        % Simulation variables for sublevels
        G                 = 6.67430e-11;
        Msun              = 1.989e30;
        Mearth            = 5.972e24;
        AU                = 1.496e11;
        Day               = 86400;
        Pos               = [];
        Vel               = [];
        Mass              = [];
        BodyHandles       = [];
        TrailHandles      = [];
        TrailX            = {};
        TrailY            = {};
        StepCount         = 0;
    end
    
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
                    %% Level 5: ORBITAL MECHANICS & SYSTEMS %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    methods (Access = public)
        function setGameEngine(comp, gameEngine)
            comp.GameEngine = gameEngine;
        end
        function startLevel(comp)
            comp.cleanupLevel();
            comp.IsCleaningUp = false;
            comp.LevelClosing = false;
            if isempty(comp.GameEngine) || ~isvalid(comp.GameEngine)
                return;
            end
            comp.CurrentStage = max(1, min(comp.TotalSublevels, ...
                comp.GameEngine.getSavedStage()));
            comp.loadStage();
        end
        function stage = getCurrentStage(comp)
            stage = comp.CurrentStage;
        end
        function setCurrentStage(comp, stage)
            comp.CurrentStage = max(1, min(comp.TotalSublevels, stage));
            comp.loadStage();
        end
        function stopLevel(comp)
            comp.cleanupLevel();
        end
        function submitAnswer(app)
            app.SubmitButtonPushed([]);
        end
    end
    
    methods (Access = private)
        function loadStage(comp)
            comp.stopTimer();
            if isempty(comp.PuzzleAxes) || ~isvalid(comp.PuzzleAxes)
                return;
            end
            comp.PasskeyEditField.Value = '';
            comp.FeedbackLabel.Text = '';
            
            ax = comp.PuzzleAxes;
            cla(ax);
            ax.Color = [0.015 0.01 0.025];
            ax.XColor = [0.8 0.3 0.35];
            ax.YColor = [0.8 0.3 0.35];
            ax.GridColor = [0.5 0.15 0.2];
            ax.GridAlpha = 0.15;
            ax.LineWidth = 1;
            ax.Box = 'on';
            hold(ax, 'on');
            grid(ax, 'on');
            
            switch comp.CurrentStage
                case 1
                    comp.PuzzleTitleLabel.Text = 'STAGE 1: IDENTIFY THE SYSTEM';
                    comp.StageLabel.Text = sprintf([ ...
                        '1.51 | 2.42 | 4.05 | 6.10\n'...
                        '9.21 | 12.35 | 18.77\n' ...
                        'Question: What system is this?\n' ...
                        '(Enter system name)']);
                    comp.initTrappistSimulation();
                    
                case 2
                    comp.PuzzleTitleLabel.Text = 'STAGE 2: THE IMPOSSIBLE LOOP';
                    comp.StageLabel.Text = sprintf([ ...
                        'Question: What is this loop?\n' ...
                        '(Enter Discoverer name)']);
                    comp.initFigureEightSimulation();
                    
                case 3
                    comp.PuzzleTitleLabel.Text = 'STAGE 3: LIGHTS OUT';
                    comp.StageLabel.Text = sprintf([ ...
                        'Question: What explains this?\n' ...
                        '(Enter the name)']);
                    comp.initLightsOutSimulation();
                    
                otherwise
                    comp.PuzzleTitleLabel.Text = 'LEVEL 5 COMPLETE';
                    comp.StageLabel.Text = 'All orbital anomalies resolved.';
                    cla(comp.PuzzleAxes);
                    return;
            end
            
            comp.SimTimer = timer(...
                'ExecutionMode', 'fixedRate', ...
                'Period', 0.03, ...
                'BusyMode', 'drop', ...
                'TimerFcn', @(~,~) comp.updateSimulation());
            try
                start(comp.SimTimer);
            catch
            end
            drawnow;
        end
        
        function stopTimer(comp)
            if ~isempty(comp.SimTimer)
                t = comp.SimTimer;
                comp.SimTimer = [];
                if isvalid(t)
                    if strcmp(t.Running, 'on')
                        stop(t);
                    end
                    delete(t);
                end
            end
        end
        
        function initTrappistSimulation(comp)
            star_mass = 0.0898 * comp.Msun;
            P_days    = [1.5108 2.4219 4.0492 6.1010 9.2075 12.3524 18.77];
            m_earth   = [1.374  1.308  0.388  0.692  1.039  1.321   0.326];
            masses    = [star_mass; m_earth(:) * comp.Mearth];
            n         = numel(masses);
            P         = P_days(:) * comp.Day;
            a         = (comp.G * (star_mass + masses(2:end)) .* P.^2 / (4*pi^2)).^(1/3);
            angl      = 2*pi * mod((0:n-2) * 0.381966, 1);
            p         = zeros(n, 3);
            v         = zeros(n, 3);
            for k = 1:n-1
                vc = sqrt(comp.G * (star_mass + masses(k+1)) / a(k));
                p(k+1, :) = a(k) * [cos(angl(k)),  sin(angl(k)), 0];
                v(k+1, :) = vc   * [-sin(angl(k)), cos(angl(k)), 0];
            end
            v = v - (masses' * v) / sum(masses);
            p = p - (masses' * p) / sum(masses);

            comp.Pos = p;
            comp.Vel = v;
            comp.Mass = masses;

            ax = comp.PuzzleAxes;
            ax.XLim = [-0.04 * comp.AU, 0.04 * comp.AU];
            ax.YLim = [-0.04 * comp.AU, 0.04 * comp.AU];
            ax.XLabel.String = 'X POSITION';
            ax.YLabel.String = 'Y POSITION';
            ax.Title.String = 'SYSTEM ORBIT';
            ax.Title.Color = [1 0.25 0.3];
            ax.Title.FontName = 'Consolas';

            colors = lines(n);
            comp.BodyHandles = gobjects(n, 1);
            comp.TrailHandles = gobjects(n, 1);
            comp.TrailX = cell(n, 1);
            comp.TrailY = cell(n, 1);

            for i = 1:n
                comp.TrailX{i} = [];
                comp.TrailY{i} = [];
                comp.TrailHandles(i) = plot(ax, NaN, NaN, '-', 'Color', colors(i,:), 'LineWidth', 1.2);
                comp.BodyHandles(i) = plot(ax, comp.Pos(i,1), comp.Pos(i,2), 'o', ...
                    'MarkerFaceColor', colors(i,:), 'MarkerEdgeColor', 'k', 'MarkerSize', max(4, i*2));
            end
            comp.StepCount = 0;
        end

        function initFigureEightSimulation(comp)
            x1 = [0.97000436, -0.24308753];
            v3 = [-0.93240737, -0.86473146];
            
            p_u = [ x1(1),  x1(2), 0;
                   -x1(1), -x1(2), 0;
                    0,      0,     0];
            v_u = [-v3(1)/2, -v3(2)/2, 0;
                   -v3(1)/2, -v3(2)/2, 0;
                    v3(1),    v3(2),   0];

            T0 = sqrt(comp.AU^3 / (comp.G * comp.Msun));
            V0 = comp.AU / T0;

            comp.Pos = p_u * comp.AU;
            comp.Vel = v_u * V0;
            comp.Mass = [comp.Msun; comp.Msun; comp.Msun];
            
            comp.Vel = comp.Vel - (comp.Mass' * comp.Vel) / sum(comp.Mass);
            comp.Pos = comp.Pos - (comp.Mass' * comp.Pos) / sum(comp.Mass);

            ax = comp.PuzzleAxes;
            ax.XLim = [-2 * comp.AU, 2 * comp.AU];
            ax.YLim = [-2 * comp.AU, 2 * comp.AU];
            ax.XLabel.String = 'X POSITION';
            ax.YLabel.String = 'Y POSITION';
            ax.Title.String = 'THREE-BODY ORBIT';
            ax.Title.Color = [1 0.25 0.3];
            ax.Title.FontName = 'Consolas';

            colors = [1.0 0.2 0.3; 0.2 0.8 1.0; 0.4 1.0 0.4];
            comp.BodyHandles = gobjects(3, 1);
            comp.TrailHandles = gobjects(3, 1);
            comp.TrailX = cell(3, 1);
            comp.TrailY = cell(3, 1);

            for i = 1:3
                comp.TrailX{i} = [];
                comp.TrailY{i} = [];
                comp.TrailHandles(i) = plot(ax, NaN, NaN, '-', 'Color', colors(i,:), 'LineWidth', 1.5);
                comp.BodyHandles(i) = plot(ax, comp.Pos(i,1), comp.Pos(i,2), 'o', ...
                    'MarkerFaceColor', colors(i,:), 'MarkerEdgeColor', 'w', 'MarkerSize', 7);
            end
            comp.StepCount = 0;
        end

        function initLightsOutSimulation(comp)
            star_mass = comp.Msun;
            masses = [star_mass; 0.055*comp.Mearth; 1.0*comp.Mearth; 0.107*comp.Mearth];
            r_vals = [0.4 1.0 1.5] * comp.AU;
            angl = [0 2 4];
            n = numel(masses);

            p = zeros(n, 3);
            v = zeros(n, 3);
            for k = 1:n-1
                vc = sqrt(comp.G * star_mass / r_vals(k));
                p(k+1, :) = r_vals(k) * [cos(angl(k)), sin(angl(k)), 0];
                v(k+1, :) = vc * [-sin(angl(k)), cos(angl(k)), 0];
            end

            v = v - (masses' * v) / sum(masses);
            p = p - (masses' * p) / sum(masses);

            comp.Pos = p;
            comp.Vel = v;
            comp.Mass = masses;

            ax = comp.PuzzleAxes;
            ax.XLim = [-2 * comp.AU, 2 * comp.AU];
            ax.YLim = [-2 * comp.AU, 2 * comp.AU];
            ax.XLabel.String = 'X POSITION';
            ax.YLabel.String = 'Y POSITION';
            ax.Title.String = 'GRAVITY COLLAPSE';
            ax.Title.Color = [1 0.25 0.3];
            ax.Title.FontName = 'Consolas';

            colors = [1.0 0.8 0.1; 0.7 0.7 0.7; 0.2 0.6 1.0; 0.9 0.4 0.1];
            comp.BodyHandles = gobjects(4, 1);
            comp.TrailHandles = gobjects(4, 1);
            comp.TrailX = cell(4, 1);
            comp.TrailY = cell(4, 1);

            for i = 1:n
                comp.TrailX{i} = [];
                comp.TrailY{i} = [];
                comp.TrailHandles(i) = plot(ax, NaN, NaN, '-', 'Color', colors(i,:), 'LineWidth', 1.2);
                comp.BodyHandles(i) = plot(ax, comp.Pos(i,1), comp.Pos(i,2), 'o', ...
                    'MarkerFaceColor', colors(i,:), 'MarkerEdgeColor', 'k', 'MarkerSize', max(4, i*3));
            end
            comp.StepCount = 0;
        end

        function updateSimulation(comp)
            if ~isvalid(comp) || isempty(comp.PuzzleAxes) || ~isvalid(comp.PuzzleAxes)
                comp.stopTimer();
                return;
            end

            switch comp.CurrentStage
                case 1
                    dt = 1000;
                case 2
                    dt = 50000;
                case 3
                    dt = 30000;
                    if comp.StepCount > 100
                        comp.Mass(1) = 0; 
                        comp.PuzzleTitleLabel.Text = 'STAGE 3: LIGHTS OUT';
                    end
            end

            n = size(comp.Pos, 1);
            accel = zeros(n, 3);
            
            for i = 1:n
                for j = 1:n
                    if i ~= j
                        r_vec = comp.Pos(j, :) - comp.Pos(i, :);
                        dist = norm(r_vec);
                        min_dist = 1e6;
                        if comp.CurrentStage == 2 || comp.CurrentStage == 3
                            min_dist = 1e9;
                        end
                        if dist > min_dist
                            accel(i, :) = accel(i, :) + comp.G * comp.Mass(j) * r_vec / (dist^3);
                        end
                    end
                end
            end

            comp.Vel = comp.Vel + accel * dt;
            comp.Pos = comp.Pos + comp.Vel * dt;
            comp.StepCount = comp.StepCount + 1;

            for i = 1:n
                comp.TrailX{i} = [comp.TrailX{i}; comp.Pos(i,1)];
                comp.TrailY{i} = [comp.TrailY{i}; comp.Pos(i,2)];
                if numel(comp.TrailX{i}) > 30
                    comp.TrailX{i}(1) = [];
                    comp.TrailY{i}(1) = [];
                end
                set(comp.TrailHandles(i), 'XData', comp.TrailX{i}, 'YData', comp.TrailY{i});
                set(comp.BodyHandles(i), 'XData', comp.Pos(i,1), 'YData', comp.Pos(i,2));
            end

            if comp.CurrentStage == 1 && comp.StepCount > 600
                comp.initTrappistSimulation();
            elseif comp.CurrentStage == 2 && comp.StepCount > 800
                comp.initFigureEightSimulation();
            elseif comp.CurrentStage == 3 && comp.StepCount > 350
                comp.initLightsOutSimulation();
            end
        end

        function cleanupLevel(comp)
            if comp.IsCleaningUp
                return;
            end
            comp.IsCleaningUp = true;
            comp.LevelClosing = true;
            comp.stopTimer();
            comp.IsCleaningUp = false;
        end
    end
    
    % Callbacks that handle component events
    methods (Access = private)
        function SubmitButtonPushed(comp, ~)
            if ~isvalid(comp) || comp.isSubmitting
                return;
            end
            if isempty(comp.GameEngine) || ~isvalid(comp.GameEngine)
                uialert(ancestor(comp, 'figure'), ...
                    'The game engine is disconnected, please restart the level.', 'Connection Error');
                comp.FeedbackLabel.Text = 'Error. GameEngine disconnected.';
                return;
            end
            
            rawInput = comp.PasskeyEditField.Value;
            if isempty(rawInput) || (ischar(rawInput) && isempty(strtrim(rawInput)))
                uialert(ancestor(comp, 'figure'), 'You cannot submit an empty answer.', 'Missing Answer');
                return;
            end
            
            userText = lower(strtrim(char(rawInput)));
            normalizedInput = regexprep(userText, '\s+', '');
            
            answers = {
                {'trappist-1', 'trappist1', 'trappist', 'TRAPPIST-1', 'TRAPPIST1'}
                {'Chrsitopher Moore', 'christopher moore', 'moore', 'Moore', 'chenciner', 'montgomery', 'Chenciner', 'Montgomery', 'chenciner and montgomery', 'Chenciner and Montgomery'}
                {'inertia', 'Inertia'}
            };
            
            acceptedAnswer = answers{comp.CurrentStage};
            isCorrect = false;
            for k = 1:numel(acceptedAnswer)
                normAns = lower(strtrim(acceptedAnswer{k}));
                normAns = regexprep(normAns, '\s+', '');
                if strcmp(normalizedInput, normAns)
                    isCorrect = true;
                    break;
                end
            end
            
            if ~isCorrect
                comp.FeedbackLabel.Text = 'WRONG! Try again.';
                return;
            end
            
            comp.isSubmitting = true;
            previousStage = comp.CurrentStage;
            try
                if comp.CurrentStage < comp.TotalSublevels
                    nextStage = previousStage + 1;
                    comp.CurrentStage = nextStage;
                    comp.GameEngine.updateStage(nextStage);
                    comp.loadStage();
                    comp.FeedbackLabel.Text = 'Correct!';
                    comp.isSubmitting = false;
                else
                    comp.FeedbackLabel.Text = 'Level 5 Complete! All orbits mastered.';
                    drawnow;
                    comp.stopLevel();
                    comp.GameEngine.completeLevel();
                    return;
                end
            catch ME
                comp.CurrentStage = previousStage;
                if ~isempty(comp.GameEngine) && isvalid(comp.GameEngine)
                    comp.GameEngine.updateStage(previousStage);
                end
                comp.isSubmitting = false;
                comp.FeedbackLabel.Text = 'An unexpected error occurred during progression.';
                warning('Level5:SubmissionFailed', 'Submission Failed: %s', ME.message);
            end
        end
    end
    
    methods (Access = protected)
        function update(comp)
            if ~comp.HasInitialized
                if ~isempty(comp.PuzzleAxes) && isvalid(comp.PuzzleAxes)
                    comp.HasInitialized = true;
                    comp.loadStage();
                end
            end
            if isempty(comp.LevelContentPanel) || ~isvalid(comp.LevelContentPanel)
                return;
            end
            width = comp.Position(3);
            height = comp.Position(4);
            comp.LevelContentPanel.Position = [1 1 width height];
        end
        
        function setup(comp)
            comp.Position = [1 1 922 651];
            
            % Create LevelContentPanel
            comp.LevelContentPanel = uipanel(comp);
            comp.LevelContentPanel.ForegroundColor = [0.1412 0.0706 0.0706];
            comp.LevelContentPanel.Title = 'LevelContentPanel';
            comp.LevelContentPanel.BackgroundColor = [0.1412 0.0745 0.0745];
            comp.LevelContentPanel.Position = [1 1 922 651];
            
            % Create PuzzleAxes
            comp.PuzzleAxes = uiaxes(comp.LevelContentPanel);
            title(comp.PuzzleAxes, 'PuzzleAxes')
            xlabel(comp.PuzzleAxes, 'X')
            ylabel(comp.PuzzleAxes, 'Y')
            zlabel(comp.PuzzleAxes, 'Z')
            comp.PuzzleAxes.FontWeight = 'bold';
            comp.PuzzleAxes.Position = [159 265 604 270];
            
            % Create PuzzleTitleLabel
            comp.PuzzleTitleLabel = uilabel(comp.LevelContentPanel);
            comp.PuzzleTitleLabel.HorizontalAlignment = 'center';
            comp.PuzzleTitleLabel.WordWrap = 'on';
            comp.PuzzleTitleLabel.FontWeight = 'bold';
            comp.PuzzleTitleLabel.FontColor = [0.4235 0.9569 1];
            comp.PuzzleTitleLabel.Position = [96 596 729 22];
            comp.PuzzleTitleLabel.Text = 'Puzzle Title';
            
            % Create StageLabel
            comp.StageLabel = uilabel(comp.LevelContentPanel);
            comp.StageLabel.HorizontalAlignment = 'center';
            comp.StageLabel.FontWeight = 'bold';
            comp.StageLabel.FontColor = [1 1 1];
            comp.StageLabel.Position = [159 128 604 164];
            comp.StageLabel.Text = 'StageLabel';
            
            % Create PasskeyEditFieldLabel
            comp.PasskeyEditFieldLabel = uilabel(comp.LevelContentPanel);
            comp.PasskeyEditFieldLabel.BackgroundColor = [0.1412 0.0706 0.0706];
            comp.PasskeyEditFieldLabel.HorizontalAlignment = 'right';
            comp.PasskeyEditFieldLabel.FontWeight = 'bold';
            comp.PasskeyEditFieldLabel.FontColor = [1 1 1];
            comp.PasskeyEditFieldLabel.Position = [31 14 53 22];
            comp.PasskeyEditFieldLabel.Text = 'Passkey';
            
            % Create PasskeyEditField
            comp.PasskeyEditField = uieditfield(comp.LevelContentPanel, 'text');
            comp.PasskeyEditField.FontWeight = 'bold';
            comp.PasskeyEditField.FontColor = [1 1 1];
            comp.PasskeyEditField.BackgroundColor = [0.8667 0.3294 0];
            comp.PasskeyEditField.Position = [99 14 693 22];
            
            % Create SubmitButton
            comp.SubmitButton = uibutton(comp.LevelContentPanel, 'push');
            comp.SubmitButton.ButtonPushedFcn = matlab.apps.createCallbackFcn(comp, @SubmitButtonPushed, true);
            comp.SubmitButton.BackgroundColor = [0.2314 0.6667 0.1961];
            comp.SubmitButton.FontWeight = 'bold';
            comp.SubmitButton.FontColor = [1 1 1];
            comp.SubmitButton.Position = [811 14 100 23];
            comp.SubmitButton.Text = 'Submit';
            
            % Create FeedbackLabel
            comp.FeedbackLabel = uilabel(comp.LevelContentPanel);
            comp.FeedbackLabel.HorizontalAlignment = 'center';
            comp.FeedbackLabel.FontWeight = 'bold';
            comp.FeedbackLabel.FontColor = [1 1 0];
            comp.FeedbackLabel.Position = [86 70 749 59];
            comp.FeedbackLabel.Text = 'Feedback';
        end
    end
end