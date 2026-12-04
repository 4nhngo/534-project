function [dout, vint, vin, vdac] = run_ds(p, Ain, VrefP, VrefN, engine)

if nargin < 5 || isempty(engine), engine = 'simulink'; end
M = max([numel(Ain) numel(VrefP) numel(VrefN)]);
Ain   = expand(Ain, M);  VrefP = expand(VrefP, M);  VrefN = expand(VrefN, M);
Ntot  = p.N + p.Nskip;
keep  = p.Nskip+1 : Ntot;

dout = zeros(p.N, M); vint = dout; vin = dout; vdac = dout;

switch lower(engine)
  case 'simulink'
    mdl = p.model;
    if ~bdIsLoaded(mdl)
        load_system(mdl);
    end
    fn = fieldnames(p);
    for m = 1:M
        in(m) = Simulink.SimulationInput(mdl);                      %#ok<AGROW>
        for i = 1:numel(fn)                    % push every numeric parameter
            if isnumeric(p.(fn{i})) && isscalar(p.(fn{i}))
                in(m) = in(m).setVariable(fn{i}, p.(fn{i}));
            end
        end
        in(m) = in(m).setVariable('Ain',   Ain(m));
        in(m) = in(m).setVariable('VrefP', VrefP(m));
        in(m) = in(m).setVariable('VrefN', VrefN(m));
    end
    if M > 1
        out = sim(in, 'ShowProgress','on');
    else
        out = sim(in);
    end
    for m = 1:M
        if ~isempty(out(m).ErrorMessage), error('run_ds:sim', '%s', out(m).ErrorMessage); end
        d = out(m).dout(:);  v = out(m).vint(:);  u = out(m).vin(:);  f = out(m).vdac(:);
        if numel(d) < Ntot
            error('run_ds:length', 'Simulink returned %d samples, expected %d.', numel(d), Ntot);
        end
        d = d(1:Ntot); v = v(1:Ntot); u = u(1:Ntot); f = f(1:Ntot);
        dout(:,m) = d(keep); vint(:,m) = v(keep); vin(:,m) = u(keep); vdac(:,m) = f(keep);
    end

  case 'matlab'
    n = (0:Ntot-1).';
    for m = 1:M
        u = p.AGND + Ain(m)*sin(2*pi*p.fin*n*p.Ts);
        v = 0;  bit = zeros(Ntot,1); vs = bit; dv = bit;
        for k = 1:Ntot
            vs(k)  = v;                                   % integrator output
            bit(k) = v > 0;                               % comparator (threshold = AGND)
            dv(k)  = VrefN(m) + bit(k)*(VrefP(m)-VrefN(m));   % 1-bit DAC
            v      = v + p.kint*(u(k) - dv(k));           % delaying integrator 1/(z-1)
        end
        dout(:,m) = bit(keep); vint(:,m) = vs(keep); vin(:,m) = u(keep); vdac(:,m) = dv(keep);
    end

  otherwise
    error('run_ds:engine', 'engine must be ''simulink'' or ''matlab''.');
end
end

function x = expand(x, M)
x = x(:).';
if numel(x) == 1, x = repmat(x, 1, M); end
if numel(x) ~= M, error('run_ds:size', 'Ain, VrefP and VrefN must be scalars or the same length.'); end
end
