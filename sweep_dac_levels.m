clear; close all;
ENGINE = 'simulink';          % 'simulink' or 'matlab'

p   = ds_params();
Vr  = 0.20:0.025:0.50;                      % DAC half-span (V)
A   = linspace(0.02, p.Vin_max, 10);        % input amplitudes inside the range

[VV, AA] = meshgrid(Vr, A);                 % every (Vr, A) pair
fprintf('Running %d simulations with %s ...\n', numel(VV), ENGINE);
dout = run_ds(p, AA(:), p.AGND + VV(:), p.AGND - VV(:), ENGINE);

S = zeros(size(VV));
for m = 1:numel(VV)
    r = ds_sndr(dout(:,m), p);
    S(m) = r.SNDR;
end
peak  = max(S, [], 1);                      % best over amplitude, per Vr
at02  = S(end, :);                          % at A = 0.2 V
ideal = p.SQNR_ideal + 20*log10(p.Vin_max ./ Vr);   % ideal at 0.2 V input

figure('Color','w');
plot(Vr, peak, 'bo-', 'LineWidth', 1.2, 'MarkerFaceColor', 'b'); hold on; grid on;
plot(Vr, at02, 'rs--');
plot(Vr, ideal, 'k:', 'LineWidth', 1.2);
plot([Vr(1) Vr(end)], p.SNDRspec*[1 1], 'm--');
xlabel('DAC half-span V_r (V):   V_{ref\pm} = 0.5 V \pm V_r');
ylabel('SNDR (dB)'); ylim([30 75]);
legend('Peak SNDR (input up to 0.2 V)', 'SNDR at 0.2 V input', ...
       'Ideal SQNR at 0.2 V input', sprintf('Spec %d dB', p.SNDRspec), 'Location', 'southwest');
title('Peak SNDR vs 1-bit DAC levels');
if ~exist('figs', 'dir'), mkdir('figs'); end
saveas(gcf, fullfile('figs', 'peak_sndr_vs_dac.png'));

T = table(Vr(:), p.AGND - Vr(:), p.AGND + Vr(:), peak(:), at02(:), ideal(:), ...
    'VariableNames', {'Vr','VrefN','VrefP','PeakSNDR_dB','SNDR_at_0p2V_dB','Ideal_dB'});
disp(T);
save('sweep_dac_results.mat', 'T', 'S', 'Vr', 'A', 'p');
