clear; close all;
ENGINE = 'simulink';         

p   = ds_params();
VFS = (p.VrefP - p.VrefN)/2;                 % full-scale amplitude (0 dBFS)
dBFS = [-60:4:-12, -10:1:0];                 % input levels
A    = VFS * 10.^(dBFS/20);
A    = unique([A, p.Vin_max]);               % make sure 0.2 V itself is a point
dBFS = 20*log10(A/VFS);

fprintf('Running %d amplitudes with %s ...\n', numel(A), ENGINE);
dout = run_ds(p, A, p.VrefP, p.VrefN, ENGINE);
S = zeros(size(A)); N = S;
for m = 1:numel(A)
    r = ds_sndr(dout(:,m), p);
    S(m) = r.SNDR;  N(m) = r.SNR;
end

[pk, ip] = max(S(A <= p.Vin_max + 1e-12));   % peak inside the specified input range
i02 = find(abs(A - p.Vin_max) < 1e-12, 1);
% dynamic range: from the lowest input level where SNDR reaches 0 dB
% (linear interpolation, scanning down from the peak) up to the DAC full scale
k0 = find(S(1:ip) < 0, 1, 'last');
if isempty(k0)
    DR = NaN;
else
    x0 = interp1(S(k0:k0+1), dBFS(k0:k0+1), 0);
    DR = -x0;
end

fprintf('Peak SNDR in the +/-%.2f V range = %.1f dB at %.3f V (%.1f dBFS)\n', ...
    p.Vin_max, pk, A(ip), dBFS(ip));
fprintf('SNDR at 0.2 V = %.1f dB;  dynamic range (SNDR = 0 dB to 0 dBFS) ~ %.1f dB\n', S(i02), DR);

ideal = p.SQNR_ideal + dBFS;                 % 2.61 + 30log(OSR) + level
figure('Color','w');
plot(dBFS, S, 'bo-', 'LineWidth', 1.2, 'MarkerFaceColor', 'b'); hold on; grid on;
plot(dBFS, N, 'g.--');
plot(dBFS, ideal, 'k:', 'LineWidth', 1.2);
yl = [0 80];
plot(20*log10(p.Vin_max/VFS)*[1 1], yl, 'r--');
plot([-60 0], p.SNDRspec*[1 1], 'm--');
ylim(yl); xlim([-60 1]);
xlabel(sprintf('Input amplitude (dBFS, 0 dBFS = %.2f V peak)', VFS));
ylabel('dB');
legend('SNDR (Simulink)', 'SNR (harmonics removed)', 'Ideal 1st-order SQNR', ...
       sprintf('V_{in} = %.1f V peak', p.Vin_max), sprintf('Spec %d dB', p.SNDRspec), ...
       'Location', 'northwest');
title(sprintf('SNDR vs input amplitude (V_{ref-} = %.2f V, V_{ref+} = %.2f V)', p.VrefN, p.VrefP));
if ~exist('figs', 'dir'), mkdir('figs'); end
saveas(gcf, fullfile('figs', 'sndr_vs_amplitude.png'));

% second axis in volts, handy for the report table
figure('Color','w');
plot(A*1e3, S, 'bo-', 'LineWidth', 1.2, 'MarkerFaceColor', 'b'); grid on; hold on;
plot([0 max(A)]*1e3, p.SNDRspec*[1 1], 'm--');
plot(p.Vin_max*1e3*[1 1], [0 80], 'r--');
xlabel('Input amplitude (mV peak, around AGND = 0.5 V)'); ylabel('SNDR (dB)');
title('SNDR vs input amplitude (linear scale)');
legend('SNDR', 'Spec', 'Input range limit', 'Location', 'southeast');
saveas(gcf, fullfile('figs', 'sndr_vs_amplitude_volts.png'));

T = table(A(:), dBFS(:), S(:), N(:), 'VariableNames', {'A_V','dBFS','SNDR_dB','SNR_dB'});
disp(T);
save('sweep_amplitude_results.mat', 'T', 'p');
