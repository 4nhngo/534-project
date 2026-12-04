function r = ds_sndr(dout, p, doPlot, ttl)

if nargin < 3, doPlot = false; end
if nargin < 4, ttl = ''; end
N   = p.N;
x   = 2*double(dout(:)) - 1;               % 0/1 -> -1/+1
x   = x - mean(x);
n   = (0:N-1).';
w   = 0.5 - 0.5*cos(2*pi*n/N);             % periodic Hann (no toolbox needed)
X   = fft(x .* w);
P   = abs(X(1:N/2+1)).^2;                  % one-sided power (unscaled)
% scale so that a full-scale (+/-1) sine on one bin reads 0 dBFS
Pfs = (N/4)^2;                             % |X| of a unit sine with Hann = N/4
PdBFS = 10*log10(P/Pfs + eps);
f   = (0:N/2).' * p.fs/N;

idx = @(k) k + 1;                          % bin k -> MATLAB index
sigBins  = (p.kin-p.nsig):(p.kin+p.nsig);
bandBins = (p.ndc+1):p.kbw;
nzBins   = setdiff(bandBins, sigBins);

% in-band harmonics (2nd, 3rd, ...) - each takes the Hann main lobe too
hBins = [];
for h = 2:20
    kh = h*p.kin;
    if kh > p.kbw, break; end
    hBins = [hBins, (kh-p.nsig):(kh+p.nsig)];               %#ok<AGROW>
end
hBins = intersect(hBins, nzBins);

Ps  = sum(P(idx(sigBins)));
Pnd = sum(P(idx(nzBins)));
Ph  = sum(P(idx(hBins)));
Pn  = Pnd - Ph;

r.SNDR = 10*log10(Ps/Pnd);
r.SNR  = 10*log10(Ps/Pn);
r.THD  = 10*log10(max(Ph,eps)/Ps);
r.ENOB = (r.SNDR - 1.76)/6.02;
r.Psig_dBFS = 10*log10(Ps/(1.5*Pfs));      % Hann main lobe sums to 1.5x peak
r.f = f;  r.PdBFS = PdBFS;

if doPlot
    figure('Color','w');
    semilogx(f(2:end)/1e3, PdBFS(2:end), 'b'); hold on; grid on;
    yl = [-160 10];
    plot(p.BW/1e3*[1 1], yl, 'r--', 'LineWidth', 1.2);
    ylim(yl); xlim([f(2) p.fs/2]/1e3);
    xlabel('Frequency (kHz)'); ylabel('Output spectrum (dBFS)');
    if isempty(ttl), ttl = 'Simulink 1st-order \Delta\Sigma output spectrum'; end
    title(ttl);
    txt = sprintf(['N = %d, Hann window, f_s = %.0f MHz, f_{in} = %.3f kHz\n' ...
                   'BW = %.2f kHz (bin %d), OSR = %.0f\n' ...
                   'SNDR = %.1f dB, SNR = %.1f dB, THD = %.1f dB'], ...
                   p.N, p.fs/1e6, p.fin/1e3, p.BW/1e3, p.kbw, p.OSR, r.SNDR, r.SNR, r.THD);
    text(f(3)/1e3, -125, txt, 'FontSize', 9, 'BackgroundColor', 'w', 'EdgeColor', 'k');
    legend('Output bit stream', 'Signal band edge', 'Location', 'northwest');
    set(gca, 'Color', 'w');
end
end
