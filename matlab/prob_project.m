% =========================================================================
%  CIE 237 – Course Project: Matched Filter & PAM BER Simulation
%  Simulates 2-PAM, 4-PAM, 8-PAM over AWGN using a matched filter.
%  Pulse shapes: Rectangular and a one-symbol Hann pulse.
%
%  NOTE: Matched filter is implemented manually via convolution (conv).
%        All other operations use MATLAB built-ins for simplicity.
% =========================================================================

clear; clc; close all;
rng(42, 'twister');
projectRoot = fileparts(fileparts(mfilename('fullpath')));
saveFolder = fullfile(projectRoot, 'outputs', 'matlab');
if ~exist(saveFolder, 'dir'), mkdir(saveFolder); end
results = struct([]);

%% ── Parameters ───────────────────────────────────────────────────────────
N       = 1e5;           % Number of symbols
L       = 8;             % Samples per symbol (oversampling factor)
M_vals  = [2, 4, 8];    % PAM orders
EbNo_dB = 0:2:20;       % Eb/N0 range in dB

%% ── Pulse Shapes ─────────────────────────────────────────────────────────
% Rectangular: flat pulse of amplitude 1 over one symbol period
p_rect = ones(1, L);

% Hann pulse: tapers to zero within one symbol. This is not a Nyquist
% raised-cosine communication filter; the Simulink model uses root raised cosine.
n      = 0:L-1;
p_rc   = 0.5 * (1 - cos(2*pi*n / (L-1)));

pulses      = {p_rect, p_rc};
pulse_names = {'Rectangular', 'Hann'};

%% ── Figure 1: Pulse Shapes ───────────────────────────────────────────────
figure(1);
for i = 1:2
    subplot(1,2,i);
    stem(0:L-1, pulses{i}, 'filled'); grid on;
    title(pulse_names{i}); xlabel('Sample n'); ylabel('Amplitude');
end
sgtitle('Pulse Shapes'); saveas(gcf, fullfile(saveFolder, 'Fig1_Pulses.png'));

%% ── Main Simulation Loop ─────────────────────────────────────────────────
fig = 2;

for p_idx = 1:2

    p    = pulses{p_idx};
    Ep   = sum(p.^2);          % Pulse energy

    % ── Matched Filter: time-reverse the transmit pulse ──────────────────
    % Convolution with h = fliplr(p) = cross-correlation with p.
    % This maximises SNR at the optimal sampling instant.
    h = fliplr(p);

    fprintf('\n=== %s Pulse | Energy = %.4f ===\n', pulse_names{p_idx}, Ep);

    %% Figure A: Waveforms (PAM-4, Eb/N0 = 6 dB) ─────────────────────────
    M4       = 4;
    alpha4   = -(M4-1):2:(M4-1);          % Alphabet: {-3,-1,+1,+3}
    sym4     = alpha4(randi(M4, 1, N));    % Random symbols
    tx4      = kron(sym4, p);              % Upsample & pulse-shape

    Es4    = mean(alpha4.^2) * Ep;
    sig4   = sqrt(Es4 / (2*log2(M4)*10^(6/10)));
    rx4    = tx4 + sig4 * randn(size(tx4));
    y4     = conv(rx4, h);                 % ← Matched filter (manual conv)

    samp_idx = (0:19)*L + (L-1);          % Sampling instants (first 20 syms)

    figure(fig);
    subplot(3,1,1); plot(tx4(1:20*L)); grid on;
    title(sprintf('Tx Waveform — %s, PAM-4', pulse_names{p_idx}));
    xlabel('Sample'); ylabel('Amplitude');

    subplot(3,1,2); plot(rx4(1:20*L)); grid on;
    title('Rx after AWGN (Eb/N0 = 6 dB)');
    xlabel('Sample'); ylabel('Amplitude');

    subplot(3,1,3); plot(y4(1:20*L+L)/Ep); hold on; grid on;
    plot(samp_idx+1, y4(samp_idx+1)/Ep, 'rv', 'MarkerFaceColor','r', ...
         'DisplayName','Sampling instants');
    title('Matched Filter Output'); xlabel('Sample'); ylabel('Amplitude');
    legend; sgtitle(sprintf('Waveforms — %s', pulse_names{p_idx}));
    saveas(gcf, fullfile(saveFolder, sprintf('Fig%d_Waveforms_%s.png', fig, pulse_names{p_idx})));
    fig = fig + 1;

    %% Figure B: SER & BER vs Eb/N0 ──────────────────────────────────────
    colors = {'b','r','g'};
    figure(fig); hold on; grid on; set(gca,'YScale','log');
    title(sprintf('SER & BER vs Eb/N0 — %s Pulse', pulse_names{p_idx}));
    xlabel('Eb/N0 (dB)'); ylabel('Error Rate'); ylim([1e-5 1]);

    for m_idx = 1:length(M_vals)

        M   = M_vals(m_idx);
        k   = log2(M);
        alp = -(M-1):2:(M-1);           % PAM alphabet

        rng(m_idx * 7);
        sentIndex = randi(M, 1, N);
        sym = alp(sentIndex);      % Random symbols
        tx  = kron(sym, p);             % Transmit waveform
        Es  = mean(alp.^2) * Ep;       % Average symbol energy

        SER_sim = zeros(size(EbNo_dB));
        BER_sim = zeros(size(EbNo_dB));
        SER_th  = zeros(size(EbNo_dB));

        for i = 1:length(EbNo_dB)

            % Noise variance: sigma^2 = Es / (2 * k * Eb/N0)
            sigma2 = Es / (2 * k * 10^(EbNo_dB(i)/10));
            rx     = tx + sqrt(sigma2) * randn(size(tx));

            % ── Matched filter (manual convolution) ───────────────────────
            y = conv(rx, h);

            % ── Sample at peak of each symbol's filter output ─────────────
            samp   = (0:N-1)*L + (L-1);
            z      = y(samp + 1) / Ep;    % Normalise by pulse energy

            % ── Minimum-distance decision ─────────────────────────────────
            [~, dec] = min(abs(z(:) - alp), [], 2);
            detected = alp(dec);

            SER_sim(i) = mean(sym ~= detected);
            % Count differing bits in adjacent Gray-coded symbol labels.
            sentLabel = uint32(sentIndex - 1);
            sentGray = bitxor(sentLabel, bitshift(sentLabel, -1));
            decLabel = uint32(reshape(dec, 1, []) - 1);
            decGray = bitxor(decLabel, bitshift(decLabel, -1));
            bitErrors = bitxor(sentGray, decGray);
            count = 0;
            for bit = 1:k
                count = count + sum(bitget(bitErrors, bit));
            end
            BER_sim(i) = count / (N*k);
        end

        % Theoretical SER for M-PAM:
        % P_s = 2*(M-1)/M * Q( sqrt(6*k*Eb_N0 / (M^2-1)) )
        EbN0_lin = 10.^(EbNo_dB/10);
        arg      = sqrt(6*k*EbN0_lin / (M^2-1));
        SER_th   = 2*(M-1)/M * qfunc(arg);   % Built-in Q function

        BER_th = SER_th / k; % Nearest-neighbor approximation for Gray BER.
        results(p_idx,m_idx).SER = SER_sim;
        results(p_idx,m_idx).BER = BER_sim;
        results(p_idx,m_idx).theorySER = SER_th;

        c = colors{m_idx};

        % Simulated SER
        v = SER_sim > 0;
        semilogy(EbNo_dB(v), SER_sim(v), [c 'o-'], 'LineWidth',2, ...
                 'DisplayName', sprintf('%d-PAM SER sim', M));

        % Theoretical SER
        semilogy(EbNo_dB, SER_th, [c '--'], 'LineWidth',1.5, ...
                 'DisplayName', sprintf('%d-PAM SER theory', M));

        % Gray BER simulated
        v2 = BER_sim > 0;
        semilogy(EbNo_dB(v2), BER_sim(v2), [c ':'], 'LineWidth',1, ...
                 'DisplayName', sprintf('%d-PAM BER sim', M));

        fprintf('  M=%d | SER_sim@10dB=%.4f | SER_th@10dB=%.4f\n', ...
                M, SER_sim(EbNo_dB==10), SER_th(EbNo_dB==10));
    end

    legend('Location','southwest','FontSize',8);
    saveas(gcf, fullfile(saveFolder, sprintf('Fig%d_SER_%s.png', fig, pulse_names{p_idx})));
    fig = fig + 1;

end

%% ── Figure: Pulse Comparison for PAM-2 ──────────────────────────────────
figure(fig); hold on; grid on; set(gca,'YScale','log');
title('SER vs Eb/N0 — PAM-2: Rectangular vs Hann');
xlabel('Eb/N0 (dB)'); ylabel('Symbol Error Rate'); ylim([1e-6 1]);

ls = {'-o', '--s'};   clr = {'b', 'r'};

for p_idx = 1:2
    p  = pulses{p_idx};  h = fliplr(p);  Ep = sum(p.^2);
    alp = [-1 1];

    rng(99);
    sym = alp(randi(2,1,N));
    tx  = kron(sym, p);
    Es  = Ep;   % mean(alp.^2)=1

    SER_sim = zeros(size(EbNo_dB));
    for i = 1:length(EbNo_dB)
        sigma2 = Es / (2 * 10^(EbNo_dB(i)/10));
        rx     = tx + sqrt(sigma2) * randn(size(tx));
        y      = conv(rx, h);                   % Manual matched filter
        samp   = (0:N-1)*L + (L-1);
        z      = y(samp+1) / Ep;
        SER_sim(i) = mean(sym ~= sign(z - 0));  % Decision threshold = 0
    end

    v = SER_sim > 0;
    semilogy(EbNo_dB(v), SER_sim(v), ls{p_idx}, 'Color', clr{p_idx}, ...
             'LineWidth',2, 'DisplayName', pulse_names{p_idx});
end

% Theoretical PAM-2
EbN0_lin = 10.^(EbNo_dB/10);
semilogy(EbNo_dB, qfunc(sqrt(2*EbN0_lin)), 'k--', 'LineWidth',1.5, ...
         'DisplayName','Theory');

legend('Location','southwest');
saveas(gcf, fullfile(saveFolder, sprintf('Fig%d_PulseComparison.png', fig)));

save(fullfile(saveFolder, 'results.mat'), 'results', 'EbNo_dB', 'M_vals', 'N', 'L');
fprintf('\n=== Done. Figures saved in %s ===\n', saveFolder);
