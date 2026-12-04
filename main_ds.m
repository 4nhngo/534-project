clear; close all;
ENGINE = 'simulink';          % 'simulink' or 'matlab'

p = ds_params();
if ~exist('figs', 'dir'), mkdir('figs'); end

fprintf('BW = %.2f kHz, fs = %.1f MHz, OSR = %.1f, ideal SQNR = %.1f dB\n', ...
    p.BW/1e3, p.fs/1e6, p.OSR, p.SQNR_ideal);
fprintf('fin = %.4f kHz (bin %d of %d), in-band bins 1..%d\n', p.fin/1e3, p.kin, p.N, p.kbw);
fprintf('DAC levels: VrefN = %.3f V, VrefP = %.3f V, input amplitude = %.3f V\n', ...
    p.VrefN, p.VrefP, p.Ain);

[dout, vint, vin, vdac] = run_ds(p, p.Ain, p.VrefP, p.VrefN, ENGINE);

% ---- Spectrum and SNDR ----------------------------------------------------
r = ds_sndr(dout, p, true);
fprintf('SNDR = %.2f dB, SNR = %.2f dB, THD = %.2f dB, ENOB = %.2f bits\n', ...
    r.SNDR, r.SNR, r.THD, r.ENOB);
if r.SNDR >= p.SNDRspec, verdict = 'MET'; else, verdict = 'NOT met'; end
fprintf('Spec: peak SNDR >= %d dB -> %s\n', p.SNDRspec, verdict);
saveas(gcf, fullfile('figs', 'psd_nominal.png'));

% ---- Time-domain waveforms (zoom on the first 120 clock cycles) ----------
nshow = 120;
t     = (0:nshow-1).'/p.fs*1e6;           % us
figure('Color','w');
subplot(3,1,1);
plot(t, vin(1:nshow), 'b', 'LineWidth', 1.2); hold on; grid on;
stairs(t, vdac(1:nshow), 'Color', [0.5 0.5 0.5]);
ylabel('V'); ylim([0.1 0.9]);
legend('V_{in}', 'DAC output', 'Location', 'southeast', 'Orientation', 'horizontal');
title('1st-order \Delta\Sigma modulator, time domain (first 120 clock cycles)');
subplot(3,1,2);
stairs(t, vint(1:nshow) + p.AGND, 'm'); grid on; ylabel('Integrator (V)');
subplot(3,1,3);
stairs(t, dout(1:nshow), 'k'); grid on; ylim([-0.2 1.2]);
xlabel('Time (\mus)'); ylabel('Output bit');
saveas(gcf, fullfile('figs', 'time_domain.png'));

fprintf('Integrator output swing: %.3f V to %.3f V (with kint = %.2f)\n', ...
    min(vint)+p.AGND, max(vint)+p.AGND, p.kint);

% ---- Bit-stream average follows the input (pulse-density check) -----------
L    = 64;                                % simple moving-average decimator
davg = filter(ones(L,1)/L, 1, p.VrefN + dout*(p.VrefP-p.VrefN));
davg = davg(L/2+1:end);                   % remove the L/2-sample filter delay
nper = round(p.fs/p.fin);                 % samples per input period (~830)
n2   = L:(L + 3*nper);                    % skip the filter start-up
t2   = (n2-1).'/p.fs*1e3;
figure('Color','w');
plot(t2, vin(n2), 'b', t2, davg(n2), 'r'); grid on;
xlabel('Time (ms)'); ylabel('V');
legend('V_{in}', sprintf('Bit stream, %d-tap moving average', L), 'Location', 'northeast');
title('Pulse-density output tracks the input');
saveas(gcf, fullfile('figs', 'pdm_tracking.png'));
