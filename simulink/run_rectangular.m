% =========================================================================
%  CIE 237 – Course Project: Simulink Matched Filter — Rectangular Pulse
%  PAM-2 over AWGN using a Discrete FIR Filter as matched filter.
% =========================================================================

clear; clc; close all;
projectRoot = fileparts(fileparts(mfilename('fullpath')));
saveFolder = fullfile(projectRoot, 'outputs', 'simulink');
if ~exist(saveFolder, 'dir'), mkdir(saveFolder); end
load_system(fullfile(projectRoot, 'simulink', 'rectangular.slx'));

%% ── Parameters ───────────────────────────────────────────────────────────
M      = 2;
Nsamp  = 8;

% Rectangular pulse coefficients
pulse_coeff = ones(1, Nsamp);

% Matched filter = time-reversed & normalized rectangular pulse
h_mf = fliplr(pulse_coeff) / Nsamp;

% Signal power for AWGN block
pam_levels   = -(M-1):2:(M-1);
signal_power = mean(pam_levels.^2);

%% ── Simulink Model Setup ─────────────────────────────────────────────────
modelName = 'rectangular';
set_param([modelName '/Discrete FIR Filter'],  'Coefficients', 'pulse_coeff');
set_param([modelName '/Discrete FIR Filter1'], 'Coefficients', 'h_mf');
set_param([modelName sprintf('/AWGN\nChannel')],         'SignalPower',  num2str(signal_power));

%% ── Simulation Loop ──────────────────────────────────────────────────────
EbNo_vec = 0:2:10;
BER_sim  = zeros(size(EbNo_vec));

for k = 1:length(EbNo_vec)
    set_param([modelName sprintf('/AWGN\nChannel')], 'EbNo', num2str(EbNo_vec(k)));
    fprintf('EbNo = %2d dB | ', EbNo_vec(k));
    simOut    = sim(modelName);
    BER_sim(k) = simOut.berVec(end, 1);
    fprintf('BER = %.4e\n', BER_sim(k));
end

%% ── Theoretical BER ──────────────────────────────────────────────────────
EbNo_lin = 10.^(EbNo_vec / 10);
BER_th   = qfunc(sqrt(2 * EbNo_lin));   % PAM-2 theory (reference)

%% ── Figure & Save ────────────────────────────────────────────────────────
fig = figure;
semilogy(EbNo_vec, BER_sim, 'bo-', 'LineWidth', 2, 'MarkerSize', 8, ...
         'DisplayName', 'Simulated');  hold on;
semilogy(EbNo_vec, BER_th,  'r--', 'LineWidth', 2, ...
         'DisplayName', 'Theoretical');
grid on;
xlabel('E_b/N_0 (dB)'); ylabel('BER');
title('PAM-2 Matched Filter — Rectangular Pulse (Simulink)');
legend('Location', 'southwest'); ylim([1e-5 1]); xlim([min(EbNo_vec) max(EbNo_vec)]);

% Name clearly identifies: Simulink + rectangular pulse
% Use in LaTeX as: \includegraphics{slk_rect_ber_pam2}
exportgraphics(fig, fullfile(saveFolder, 'slk_rect_ber_pam2.png'), 'Resolution', 300);

fprintf('\nFigure saved: slk_rect_ber_pam2.png\n');
