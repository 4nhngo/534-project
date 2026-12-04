function p = ds_params()
%DS_PARAMS  Design parameters for the ECSE 534 first-order, 1-bit lowpass
%   delta-sigma modulator (system-level model).
%
%   p = ds_params() returns a struct used by every other script.
%   Change numbers HERE only, so the Simulink model, the FFT analysis and
%   the sweeps all stay consistent.

% ---- Specification --------------------------------------------------------
p.studentID = 261042471;
p.a         = mod(p.studentID, 1000)/1000;   % a = 0.471
p.BW        = (1 + p.a)*10e3;                % 14.71 kHz signal bandwidth
p.SNDRspec  = 50;                            % dB, peak SNDR target
p.VDD       = 1.0;                           % V
p.AGND      = 0.5;                           % V, analog ground (mid-supply)
p.Vin_max   = 0.2;                           % V, input range is +/-0.2 V around AGND

% ---- Sampling / oversampling ---------------------------------------------
p.fs   = 4e6;                     % Hz, sampling (clock) frequency
p.Ts   = 1/p.fs;                  % s
p.OSR  = p.fs/(2*p.BW);           % ~136
p.SQNR_ideal = 6.02*1 + 1.76 - 5.17 + 30*log10(p.OSR);   % 1st order, N=1 bit (lecture 19)

% ---- FFT set-up (coherent sampling) --------------------------------------
p.N     = 65536;                  % FFT length (2^16)
p.kin   = 79;                     % input tone bin (prime -> coherent, no repeats)
p.fin   = p.kin*p.fs/p.N;         % = 4.8218 kHz test tone
p.kbw   = floor(p.BW/p.fs*p.N);   % last in-band bin (= 241)
p.Nskip = 1000;                   % start-up samples thrown away before the FFT
p.nsig  = 2;                      % signal bins = kin-nsig ... kin+nsig (Hann main lobe)
p.ndc   = 2;                      % bins 0..ndc treated as DC and ignored

% ---- 1-bit DAC levels and integrator ------------------------------------
p.VrefP = 0.75;                   % V, DAC output when bit = 1 (chosen 2026-12-01 from the DAC sweep)
p.VrefN = 0.25;                   % V, DAC output when bit = 0
p.kint  = 0.5;                    % integrator gain C1/CF (sets op-amp swing only,
                                  % it does NOT change the 1-bit SNDR)

% ---- Default test amplitude ----------------------------------------------
p.Ain   = 0.2;                    % V peak, full input range

% ---- Simulink model name -------------------------------------------------
p.model = 'ds1_model';
p.Tstop = (p.N + p.Nskip - 1)*p.Ts;   % gives exactly N+Nskip samples
end
