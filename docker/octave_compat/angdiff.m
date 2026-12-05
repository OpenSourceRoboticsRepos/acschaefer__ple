function d = angdiff(a, b)
  % ANGDIFF Octave shim of the Robotics System Toolbox function.
  %   D = ANGDIFF(A,B) returns B-A wrapped to [-pi,pi].
  %   D = ANGDIFF(A) with a 2-element vector returns A(2)-A(1) wrapped
  %   (for longer vectors, the wrapped DIFF).
  if nargin < 2
    d = diff(a);
  else
    d = b - a;
  end
  pos = d > 0;
  d = mod(d + pi, 2*pi) - pi;
  d(d == -pi & pos) = pi;   % like wrapToPi: positive odd multiples -> +pi
end
