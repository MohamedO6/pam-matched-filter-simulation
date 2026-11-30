% =========================================================================
%  CIE 237 – Course Project: Simulink PAM SER Simulation
%  Runs Simulink model for PAM-2, PAM-4, PAM-8 over AWGN and plots SER.
% =========================================================================

clear; clc; close all;
projectRoot = fileparts(fileparts(mfilename('fullpath')));
saveFolder = fullfile(projectRoot, 'outputs', 'simulink');
if ~exist(saveFolder, 'dir'), mkdir(saveFolder); end
load_system(fullfile(projectRoot, 'simulink', 'untitled1.slx'));
% The model compares transmitted and detected PAM levels, so the logged metric is SER.
% Unit-energy RRC pulses: average waveform power = symbol energy / 8.
set_param(sprintf('untitled1/AWGN\nChannel'), 'SignalPower', num2str(5/8));
set_param(sprintf('untitled1/AWGN\nChannel1'), 'SignalPower', num2str(21/8));
set_param(sprintf('untitled1/AWGN\nChannel2'), 'SignalPower', num2str(1/8));

%% ── Parameters ───────────────────────────────────────────────────────────
EbNo_dB = 0:2:20;
SER2    = zeros(size(EbNo_dB));
SER4    = zeros(size(EbNo_dB));
SER8    = zeros(size(EbNo_dB));

%% ── Run Simulink Model ───────────────────────────────────────────────────
for i = 1:length(EbNo_dB)
    set_param('untitled1', 'StopTime', '5000');
    set_param(sprintf('untitled1/AWGN\nChannel'),  'EbNo', num2str(EbNo_dB(i)));
    set_param(sprintf('untitled1/AWGN\nChannel1'), 'EbNo', num2str(EbNo_dB(i)));
    set_param(sprintf('untitled1/AWGN\nChannel2'), 'EbNo', num2str(EbNo_dB(i)));
    out      = sim('untitled1');
    SER2(i)  = out.BER_out2(end, 1);
    SER4(i)  = out.BER_out4(end, 1);
    SER8(i)  = out.BER_out8(end, 1);
end

%% ── Theoretical SER ──────────────────────────────────────────────────────
EbNo_lin = 10.^(EbNo_dB / 10);

% PAM-2: BER = Q(sqrt(2*Eb/N0))
SER_th2 = 0.5 * erfc(sqrt(EbNo_lin));

% PAM-4: SER = 2*(M-1)/M * Q(sqrt(6*log2(M)*Eb/N0/(M^2-1)))
SER_th4 = (3/2) * 0.5 .* erfc(sqrt(3*2.*EbNo_lin / (16-1)));

% PAM-8: same exact SER formula, M=8 → k=3, M^2-1=63
SER_th8 = (7/4) * 0.5 .* erfc(sqrt(3*3.*EbNo_lin / (64-1)));

%% ── Figure 1: PAM-2 ──────────────────────────────────────────────────────
fig1 = figure(1);
semilogy(EbNo_dB, SER2,    'bo-', 'LineWidth', 2, 'DisplayName', 'Simulated');  hold on;
semilogy(EbNo_dB, SER_th2, 'b--', 'LineWidth', 2, 'DisplayName', 'Theoretical');
grid on; xlabel('E_b/N_0 (dB)'); ylabel('SER');
title('SER vs E_b/N_0 — PAM-2 (Simulink)');
legend('Location', 'southwest'); ylim([1e-5 1]);

% Save as PNG for LaTeX (\includegraphics{sim_ser_pam2})
exportgraphics(fig1, fullfile(saveFolder, 'sim_ser_pam2.png'), 'Resolution', 300);

%% ── Figure 2: PAM-4 ──────────────────────────────────────────────────────
fig2 = figure(2);
semilogy(EbNo_dB, SER4,    'ro-', 'LineWidth', 2, 'DisplayName', 'Simulated');  hold on;
semilogy(EbNo_dB, SER_th4, 'r--', 'LineWidth', 2, 'DisplayName', 'Theoretical');
grid on; xlabel('E_b/N_0 (dB)'); ylabel('SER');
title('SER vs E_b/N_0 — PAM-4 (Simulink)');
legend('Location', 'southwest'); ylim([1e-5 1]);

exportgraphics(fig2, fullfile(saveFolder, 'sim_ser_pam4.png'), 'Resolution', 300);

%% ── Figure 3: PAM-8 ──────────────────────────────────────────────────────
fig3 = figure(3);
semilogy(EbNo_dB, SER8,    'go-', 'LineWidth', 2, 'DisplayName', 'Simulated');  hold on;
semilogy(EbNo_dB, SER_th8, 'g--', 'LineWidth', 2, 'DisplayName', 'Theoretical');
grid on; xlabel('E_b/N_0 (dB)'); ylabel('SER');
title('SER vs E_b/N_0 — PAM-8 (Simulink)');
legend('Location', 'southwest'); ylim([1e-5 1]);

exportgraphics(fig3, fullfile(saveFolder, 'sim_ser_pam8.png'), 'Resolution', 300);

%% ── Figure 4: All PAM orders on one plot ─────────────────────────────────
fig4 = figure(4);
semilogy(EbNo_dB, SER2,    'bo-', 'LineWidth', 2, 'DisplayName', 'PAM-2 Sim');   hold on;
semilogy(EbNo_dB, SER4,    'ro-', 'LineWidth', 2, 'DisplayName', 'PAM-4 Sim');
semilogy(EbNo_dB, SER8,    'go-', 'LineWidth', 2, 'DisplayName', 'PAM-8 Sim');
semilogy(EbNo_dB, SER_th2, 'b--', 'LineWidth', 1.5, 'DisplayName', 'PAM-2 Theory');
semilogy(EbNo_dB, SER_th4, 'r--', 'LineWidth', 1.5, 'DisplayName', 'PAM-4 Theory');
semilogy(EbNo_dB, SER_th8, 'g--', 'LineWidth', 1.5, 'DisplayName', 'PAM-8 Theory');
grid on; xlabel('E_b/N_0 (dB)'); ylabel('SER');
title('SER vs E_b/N_0 — PAM-2, 4, 8 (Simulink)');
legend('Location', 'southwest', 'FontSize', 8); ylim([1e-5 1]);

exportgraphics(fig4, fullfile(saveFolder, 'sim_ser_all_pam.png'), 'Resolution', 300);
