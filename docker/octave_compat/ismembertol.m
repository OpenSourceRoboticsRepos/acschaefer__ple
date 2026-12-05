function [tf, loc] = ismembertol(A, B, varargin)
  % ISMEMBERTOL Octave shim of MATLAB's ismembertol.
  %   Supports ISMEMBERTOL(A,B), ISMEMBERTOL(A,B,TOL) and the 'ByRows'
  %   option. TOL (default 1e-12 for double) is scaled by max(abs([A(:);B(:)]))
  %   as in MATLAB. LOC is the index of the first matching element/row of B.
  tol = 1e-12; byrows = false;
  k = 1;
  if numel(varargin) >= 1 && isnumeric(varargin{1})
    tol = varargin{1}; k = 2;
  end
  while k <= numel(varargin)
    switch lower(varargin{k})
      case 'byrows', byrows = logical(varargin{k+1});
      case 'datascale', error('ismembertol shim: DataScale not supported');
    end
    k = k + 2;
  end
  v = abs([A(:); B(:)]); v = v(isfinite(v));
  if isempty(v), s = 1; else, s = max(v); end
  t = tol * s;
  if ~byrows
    A = A(:); B = B(:);
  end
  n = size(A, 1);
  tf = false(n, 1); loc = zeros(n, 1);
  for i = 1:n
    m = find(all(abs(B - A(i,:)) <= t, 2), 1);
    if ~isempty(m), tf(i) = true; loc(i) = m; end
  end
end
