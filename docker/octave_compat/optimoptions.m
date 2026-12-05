function opt = optimoptions(solver, varargin)
  % OPTIMOPTIONS Octave shim: maps the MATLAB Optimization Toolbox option
  % names used by this repository (lslns.fit) to an optimset struct that
  % Octave's core fminunc/fminsearch accept.
  map = {'StepTolerance','TolX'; 'FunctionTolerance','TolFun'; ...
         'OptimalityTolerance','TolFun'; 'MaxIterations','MaxIter'; ...
         'MaxFunctionEvaluations','MaxFunEvals'};
  args = {};
  for k = 1:2:numel(varargin)
    name = varargin{k};
    j = find(strcmpi(map(:,1), name), 1);
    if ~isempty(j), name = map{j,2}; end
    args = [args, {name, varargin{k+1}}]; %#ok<AGROW>
  end
  opt = optimset(args{:});
end
