classdef eeclab1 < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure                matlab.ui.Figure
        
        % --- SAĞ PANEL BİLEŞENLERİ ---
        RightPanel              matlab.ui.container.Panel
        
        % Kontroller
        PowerFactorSlider       matlab.ui.control.Slider
        PowerFactorSliderLabel  matlab.ui.control.Label
        
        % Parametre Girişleri
        InputContainer          matlab.ui.container.Panel 
        ParamGrid               matlab.ui.container.GridLayout
        ResistanceField         matlab.ui.control.NumericEditField
        ResistanceLabel         matlab.ui.control.Label
        ReactanceField          matlab.ui.control.NumericEditField
        ReactanceLabel          matlab.ui.control.Label
        BasePowerField          matlab.ui.control.NumericEditField  
        BasePowerLabel          matlab.ui.control.Label
        BaseVoltageField        matlab.ui.control.NumericEditField 
        BaseVoltageLabel        matlab.ui.control.Label

        % Göstergeler (Gauges)
        GaugePanel              matlab.ui.container.Panel
        EffGauge                matlab.ui.control.SemicircularGauge
        EffLabel                matlab.ui.control.Label
        RegGauge                matlab.ui.control.LinearGauge
        RegLabel                matlab.ui.control.Label
        
        % Grafikler
        UIAxes2                 matlab.ui.control.UIAxes
        UIAxes                  matlab.ui.control.UIAxes
        
        % --- SOL PANEL BİLEŞENLERİ ---
        LeftPanel               matlab.ui.container.Panel
        SchematicAxes           matlab.ui.control.UIAxes
        PhasorAxes              matlab.ui.control.UIAxes
        
        % Bilgi Etiketleri
        InfoPanel               matlab.ui.container.Panel
        Lbl_Vload               matlab.ui.control.Label
        Lbl_Iline               matlab.ui.control.Label
        Lbl_PF_Text             matlab.ui.control.Label
    end

    % App-specific methods
    methods (Access = private)
        
        function drawCircuitSchematic(app)
            ax = app.SchematicAxes;
            cla(ax); hold(ax, 'on'); axis(ax, 'equal');
            circuitColor = [0.2 0.2 0.2]; lw = 2;
            
            t = linspace(0, 2*pi, 100);
            plot(ax, 0+0.4*cos(t), 1+0.4*sin(t), 'Color', circuitColor, 'LineWidth', lw);
            text(ax, -0.3, 1, '~', 'FontSize', 20, 'FontWeight','bold');
            text(ax, -0.2, 0.4, 'Grid', 'FontSize', 9);
            plot(ax, [0.4, 1.5], [1.4, 1.4], 'Color', circuitColor, 'LineWidth', lw);
            plot(ax, [0.4, 5.5], [0.6, 0.6], 'Color', circuitColor, 'LineWidth', lw);
            xR = linspace(1.5, 2.5, 10);
            yR = 1.4 + 0.15*sin(linspace(0, 4*pi, 10));
            plot(ax, xR, yR, 'r', 'LineWidth', lw);
            text(ax, 1.8, 1.7, 'R_{eq}', 'Color', 'r', 'FontWeight', 'bold');
            tL = linspace(0, 4*pi, 50);
            xL = 2.5 + tL/12;
            yL = 1.4 + 0.15*abs(sin(tL));
            plot(ax, xL, yL, 'Color', [0 0.6 0], 'LineWidth', lw);
            text(ax, 2.8, 1.7, 'jX_{eq}', 'Color', [0 0.6 0], 'FontWeight', 'bold');
            plot(ax, [3.6, 5.5], [1.4, 1.4], 'Color', circuitColor, 'LineWidth', lw);
            fill(ax, [5.5, 6.5, 6.5, 5.5], [0.5, 0.5, 1.5, 1.5], [0.9 0.9 1]);
            plot(ax, [5.5, 6.5, 6.5, 5.5, 5.5], [0.5, 0.5, 1.5, 1.5, 0.5], 'k', 'LineWidth', lw);
            text(ax, 5.7, 1, 'LOAD', 'FontWeight', 'bold');
            axis(ax, 'off');
        end
        
        function updatePhasorDiagram(app, ~, ~, Theta_deg)
            ax = app.PhasorAxes;
            cla(ax); hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on');
            scale_V = 1; scale_I = 0.8; 
            quiver(ax, 0, 0, scale_V, 0, 'Color', 'b', 'LineWidth', 2, 'MaxHeadSize', 0.2, 'AutoScale','off');
            text(ax, scale_V, 0.1, 'V_{load}', 'Color', 'b', 'FontWeight','bold');
            I_ang_rad = deg2rad(-Theta_deg);
            Ix = scale_I * cos(I_ang_rad); Iy = scale_I * sin(I_ang_rad);
            quiver(ax, 0, 0, Ix, Iy, 'Color', 'r', 'LineWidth', 2, 'MaxHeadSize', 0.2, 'AutoScale','off');
            text(ax, Ix*1.1, Iy*1.1, 'I_{line}', 'Color', 'r', 'FontWeight','bold');
            if abs(Theta_deg) > 1
                ang_vec = linspace(min(0, -Theta_deg), max(0, -Theta_deg), 20);
                plot(ax, 0.3*cos(deg2rad(ang_vec)), 0.3*sin(deg2rad(ang_vec)), 'k--');
                text(ax, 0.35, -0.1*sign(Theta_deg), sprintf('%.1f°', Theta_deg));
            end
            ax.XLim = [-0.2 1.2]; ax.YLim = [-1 1];
            title(ax, 'Phasor Diagram');
            ax.XTick = []; ax.YTick = []; 
        end

        function initializeApp(app)
            drawCircuitSchematic(app);
            PowerFactorSliderValueChanged(app, []); 
        end
    end

    methods (Access = private)
        function PowerFactorSliderValueChanged(app, ~)
            pf = app.PowerFactorSlider.Value;
            R = app.ResistanceField.Value;
            X = app.ReactanceField.Value;
            S_base = app.BasePowerField.Value * 1000; 
            V_base = app.BaseVoltageField.Value;
            
            theta = acosd(pf);
            I_full = S_base / V_base;
            loadPerc = 0:5:120; 
            
            P_out = (S_base * abs(pf)) .* (loadPerc ./ 100);
            P_core = 0.015 * S_base; 
            P_cu = (I_full^2 * R) .* (loadPerc ./ 100).^2;
            P_total = P_out + P_core + P_cu;
            efficiency = (P_out ./ (P_total + 1e-9)) * 100;
            
            reg_values = zeros(size(loadPerc));
            for k = 1:length(loadPerc)
                curr_mag = I_full * (loadPerc(k)/100);
                curr_complex = curr_mag * exp(1j * deg2rad(-theta * sign(pf)));
                v_drop = curr_complex * (R + 1j*X);
                v_in_complex = V_base + v_drop;
                reg_values(k) = ((abs(v_in_complex) - V_base) / V_base) * 100;
            end
            
            plot(app.UIAxes, loadPerc, efficiency, 'LineWidth', 2, 'Color', '#0072BD');
            title(app.UIAxes, 'Efficiency vs Load'); grid(app.UIAxes, 'on');
            plot(app.UIAxes2, loadPerc, reg_values, 'LineWidth', 2, 'Color', '#D95319');
            title(app.UIAxes2, 'Voltage Regulation vs Load'); grid(app.UIAxes2, 'on');
            
            idx_100 = find(loadPerc == 100, 1);
            if isempty(idx_100), idx_100 = length(loadPerc); end
            app.EffGauge.Value = efficiency(idx_100);
            app.RegGauge.Value = reg_values(idx_100);
            
            app.Lbl_Vload.Text = sprintf('V_{load}: %.0f V', V_base);
            app.Lbl_Iline.Text = sprintf('I_{line}: %.1f A', I_full);
            
            if pf >= 0
                pf_str = sprintf('PF: %.2f (Lag)', pf); txtCol = [0 0.5 0];
            else
                pf_str = sprintf('PF: %.2f (Lead)', abs(pf)); txtCol = [0.8 0 0];
            end
            app.Lbl_PF_Text.Text = pf_str;
            app.Lbl_PF_Text.FontColor = txtCol;
            updatePhasorDiagram(app, V_base, I_full, acosd(pf) * sign(pf));
        end
    end

    methods (Access = private)
        function createComponents(app)
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [50 50 1100 650]; 
            app.UIFigure.Name = 'Advanced Transformer Analysis';
            
            % --- SOL PANEL ---
            app.LeftPanel = uipanel(app.UIFigure);
            app.LeftPanel.Position = [10 10 400 630];
            app.LeftPanel.Title = 'Circuit & Vector Analysis';
            app.LeftPanel.BackgroundColor = 'w';
            
            app.SchematicAxes = uiaxes(app.LeftPanel);
            app.SchematicAxes.Position = [10 380 380 200];
            app.SchematicAxes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(app.SchematicAxes);
            
            app.InfoPanel = uipanel(app.LeftPanel);
            app.InfoPanel.Position = [20 280 360 80];
            app.InfoPanel.BackgroundColor = [0.9 0.95 1]; 
            app.InfoPanel.Title = 'Nominal Values (@100% Load)';
            app.Lbl_Vload = uilabel(app.InfoPanel);
            app.Lbl_Vload.Position = [10 30 150 22]; app.Lbl_Vload.FontWeight = 'bold';
            app.Lbl_Iline = uilabel(app.InfoPanel);
            app.Lbl_Iline.Position = [180 30 150 22]; app.Lbl_Iline.FontWeight = 'bold';
            
            app.PhasorAxes = uiaxes(app.LeftPanel);
            app.PhasorAxes.Position = [40 10 320 250];

            % --- SAĞ PANEL ---
            app.RightPanel = uipanel(app.UIFigure);
            app.RightPanel.Position = [420 10 670 630];
            app.RightPanel.Title = 'Simulation Control & Results';
            
            % --- DÜZENLEME BURADA YAPILDI (Overlap Fix) ---
            app.InputContainer = uipanel(app.RightPanel);
            app.InputContainer.Position = [10 520 640 80]; 
            app.InputContainer.BorderType = 'none'; 
            
            gridL = uigridlayout(app.InputContainer, [2, 6]);
            gridL.RowHeight = {'1x', '1x'};
            gridL.ColumnWidth = {'fit','1x','fit','1x','fit','1x'};
            gridL.Padding = [0 0 0 0];
            
            % 1. Satır: R | X | S
            app.ResistanceLabel = uilabel(gridL); app.ResistanceLabel.Text = 'R (Ω):';
            app.ResistanceLabel.Layout.Row = 1; app.ResistanceLabel.Layout.Column = 1;
            
            app.ResistanceField = uieditfield(gridL, 'numeric'); 
            app.ResistanceField.Value = 9.32;
            app.ResistanceField.Layout.Row = 1; app.ResistanceField.Layout.Column = 2;
            app.ResistanceField.ValueChangedFcn = createCallbackFcn(app, @PowerFactorSliderValueChanged, true);
            
            app.ReactanceLabel = uilabel(gridL); app.ReactanceLabel.Text = 'X (Ω):';
            app.ReactanceLabel.Layout.Row = 1; app.ReactanceLabel.Layout.Column = 3;
            
            app.ReactanceField = uieditfield(gridL, 'numeric'); 
            app.ReactanceField.Value = 83.8;
            app.ReactanceField.Layout.Row = 1; app.ReactanceField.Layout.Column = 4;
            app.ReactanceField.ValueChangedFcn = createCallbackFcn(app, @PowerFactorSliderValueChanged, true);

            lblS = uilabel(gridL); lblS.Text = 'S (kVA):';
            lblS.Layout.Row = 1; lblS.Layout.Column = 5;
            
            app.BasePowerField = uieditfield(gridL, 'numeric');
            app.BasePowerField.Value = 75;
            app.BasePowerField.Layout.Row = 1; app.BasePowerField.Layout.Column = 6;
            app.BasePowerField.ValueChangedFcn = createCallbackFcn(app, @PowerFactorSliderValueChanged, true);

            % 2. Satır: V | Slider Label | Slider | PF Text
            lblV = uilabel(gridL); lblV.Text = 'V (Volt):';
            lblV.Layout.Row = 2; lblV.Layout.Column = 1;
            
            app.BaseVoltageField = uieditfield(gridL, 'numeric');
            app.BaseVoltageField.Value = 7970;
            app.BaseVoltageField.Layout.Row = 2; app.BaseVoltageField.Layout.Column = 2;
            app.BaseVoltageField.ValueChangedFcn = createCallbackFcn(app, @PowerFactorSliderValueChanged, true);
            
            app.PowerFactorSliderLabel = uilabel(gridL); 
            app.PowerFactorSliderLabel.Text = 'PF Set:';
            app.PowerFactorSliderLabel.Layout.Row = 2; app.PowerFactorSliderLabel.Layout.Column = 3;
            
            app.PowerFactorSlider = uislider(gridL);
            app.PowerFactorSlider.Limits = [-1 1];
            app.PowerFactorSlider.Value = 0.8;
            app.PowerFactorSlider.Layout.Row = 2; app.PowerFactorSlider.Layout.Column = [4 5]; % 2 sütun kapla
            app.PowerFactorSlider.ValueChangingFcn = createCallbackFcn(app, @PowerFactorSliderValueChanged, true);
            
            app.Lbl_PF_Text = uilabel(gridL);
            app.Lbl_PF_Text.Text = 'PF: 0.80';
            app.Lbl_PF_Text.FontWeight = 'bold';
            app.Lbl_PF_Text.Layout.Row = 2; app.Lbl_PF_Text.Layout.Column = 6;

            % --- Gauges ---
            app.GaugePanel = uipanel(app.RightPanel);
            app.GaugePanel.Position = [10 380 640 130];
            app.GaugePanel.BorderType = 'none';
            
            app.EffGauge = uigauge(app.GaugePanel, 'semicircular');
            app.EffGauge.Position = [50 10 200 100];
            app.EffGauge.Limits = [0 100];
            app.EffGauge.MajorTicks = 0:20:100;
            app.EffLabel = uilabel(app.GaugePanel); app.EffLabel.Text = 'Efficiency (%)';
            app.EffLabel.Position = [100 115 100 22]; app.EffLabel.FontWeight = 'bold';
            
            app.RegGauge = uigauge(app.GaugePanel, 'linear');
            app.RegGauge.Position = [350 30 250 60];
            app.RegGauge.Limits = [0 20]; app.RegGauge.MajorTicks = 0:5:20;
            app.RegLabel = uilabel(app.GaugePanel); app.RegLabel.Text = 'Voltage Regulation (%)';
            app.RegLabel.Position = [400 95 150 22]; app.RegLabel.FontWeight = 'bold';

            % --- Graphs ---
            app.UIAxes = uiaxes(app.RightPanel);
            app.UIAxes.Position = [20 190 620 170]; app.UIAxes.YGrid = 'on';
            app.UIAxes2 = uiaxes(app.RightPanel);
            app.UIAxes2.Position = [20 10 620 170]; app.UIAxes2.YGrid = 'on';

            app.UIFigure.Visible = 'on';
        end
    end

    methods (Access = public)
        function app = eeclab1
            createComponents(app)
            initializeApp(app)
            registerApp(app, app.UIFigure)
            if nargout == 0, clear app, end
        end
        function delete(app), delete(app.UIFigure), end
    end
end