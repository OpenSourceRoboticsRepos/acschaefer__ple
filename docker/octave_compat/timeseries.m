classdef timeseries
  % TIMESERIES Minimal Octave shim of MATLAB's timeseries, covering what
  % carmenread uses: timeseries(data,time,'Name',n), setinterpmethod(fh)
  % with fh(newTime,Time,Data), and resample(t) (.Data, .Time).
  properties
    Data = [];
    Time = [];
    Name = '';
    interp = [];
  end
  methods
    function obj = timeseries(data, time, varargin)
      if nargin >= 1, obj.Data = data; end
      if nargin >= 2, obj.Time = time(:); end
      for k = 1:2:numel(varargin)
        if strcmpi(varargin{k}, 'Name'), obj.Name = varargin{k+1}; end
      end
      obj.interp = @(tq, t, d) interp1(t, d, tq, 'linear');
    end
    function obj = setinterpmethod(obj, fh)
      if ischar(fh)
        m = fh; obj.interp = @(tq, t, d) interp1(t, d, tq, m);
      else
        obj.interp = fh;
      end
    end
    function out = resample(obj, tq)
      out = obj;
      out.Data = obj.interp(tq(:), obj.Time, obj.Data);
      out.Time = tq(:);
    end
  end
end
