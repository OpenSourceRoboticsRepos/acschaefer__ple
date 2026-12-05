function files = gunzip(gzfile, outdir)
  % GUNZIP Octave shim: decompress GZFILE into OUTDIR without touching the
  % source (Octave's unpack decompresses next to the source file, which
  % fails on read-only trees). Returns a cell array with the output file.
  if nargin < 2, outdir = fileparts(gzfile); end
  [~, name] = fileparts(gzfile);   % strips .gz
  out = fullfile(outdir, name);
  st = system(sprintf('gzip -dc "%s" > "%s"', gzfile, out));
  if st ~= 0, error('gunzip: failed to decompress %s', gzfile); end
  files = {out};
end
