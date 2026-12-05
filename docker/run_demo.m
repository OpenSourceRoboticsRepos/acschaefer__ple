% PLE replication demo (GNU Octave). See docker/run_demo.sh.
%  Part 1: the README example (scripts/extrlin.m without plotting).
%  Part 2: a small version of the paper's experiment (runexp + evalexp):
%          VVL, PLE, PLE+, IEF (and optionally SAM) on real Carmen scans and
%          on scans simulated from random polygons; RMSE of the ray radii,
%          compared with the means in the paper's own output/eval.mat.
1; % script file marker (Octave)
function v = ifelse_env(k, d)
  s = getenv(k);
  if isempty(s), v = d; else, v = str2num(s); end %#ok<ST2NM>
end

more off; warning('off', 'all');
cd('/ple/matlab'); startup; addpath('/opt/ple_compat'); pkg load statistics;
nreal = ifelse_env('PLE_NREAL', 6); nsim = ifelse_env('PLE_NSIM', 6);
nlist = ifelse_env('PLE_N', [10 20]); usesam = ifelse_env('PLE_SAM', 0);
ok = true;

%% Part 1: README example.
printf('=== Part 1: README example (belgioioso scan 65, every 2nd ray) ===\n');
t0 = tic;
[~, ls] = carmenread(fullfile('..','data','carmen','belgioioso-corrected.log.gz'));
lsi = ls(65).select(1:2:ls(65).count);
pm = lsi.extrlin('n', 10, 'lmax', 1, 'dr', 0.15);
r = lsi.xpm(pm); lr = lsi.select(lsi.ret); rr = lr.xpm(pm); d = lr.radius - rr;
printf('[demo] %d rays (%d returns) -> polymap with %d polylines, %d vertices (%.1f s)\n', ...
  lsi.count, sum(lsi.ret), pm.count, size(pm.vertex,1), toc(t0));
printf('[demo] rays explained by the lines: %d/%d, radius RMSE %.4f m\n', ...
  sum(isfinite(d)), lr.count, sqrt(mean(d(isfinite(d)).^2)));
disp(pm.vertex);
ok = ok && size(pm.vertex,1) == 10;

%% Part 2: mini experiment.
algs = {'VVL','PLE','PLE+','IEF'}; if usesam, algs{end+1} = 'SAM'; end
paper = load('/ple/matlab/output/eval.mat'); pnames = {'VVL','PLE','PLE+','IEF','SAM','VB'};
pn = [10 20 30 40 50];
% Real scans: scan in the middle of each of the first NREAL Carmen logs.
f = dir(fullfile('..','data','carmen','*-corrected.log.gz'));
scans = {};
for i = 1 : min(nreal, numel(f))
  [~, l] = carmenread(fullfile('..','data','carmen',f(i).name));
  scans{end+1} = l(round(numel(l)/2)); %#ok<AGROW>
end
real = scans;
% Simulated scans (as gendata.m): random polygons, 360 rays, sr=0.03, sa=0.2 deg.
rand('seed', 0); randn('seed', 0);
lsinit = laserscan2([0,0,0], deg2rad(linspace(-180,180,360)), 1);
sim = {};
for i = 1 : nsim
  pg = polygon.rand([0,0], 5+rand*5);
  sim{end+1} = polymap({pg}).samplels(lsinit, 0.03, deg2rad(0.2)); %#ok<AGROW>
end
dsets = {real, sim}; dname = {'real','sim'}; lmaxs = [1, Inf];
for ids = 1:2
  S = dsets{ids};
  printf('\n=== Part 2: %s dataset, %d scans, n = %s ===\n', dname{ids}, numel(S), mat2str(nlist));
  rmse = NaN(numel(S), numel(algs), numel(nlist)); rmsec = rmse; fr = rmse; tt = rmse;
  for isc = 1:numel(S)
    l = S{isc}; lr = l.select(l.ret);
    for ipm = 1:numel(nlist)
      n = nlist(ipm); pms = cell(1, numel(algs));
      for ia = 1:numel(algs)
        t0 = tic;
        switch algs{ia}
          case 'VVL',  pms{ia} = l.visvalingam('lmax', lmaxs(ids), 'n', n);
          case 'PLE',  pms{ia} = l.extrlin('lmax', lmaxs(ids), 'dr', 0.5, 'n', n, 'optimize', false);
          case 'PLE+', pms{ia} = l.extrlin('lmax', lmaxs(ids), 'dr', 0.5, 'n', n, 'optimize', true);
          case 'IEF',  pms{ia} = l.itepf('n', n, 'dth', 0.01, 'nmin', 0);
          case 'SAM',  pms{ia} = l.splam('n', n, 'dth', 0.01, 'nmin', 0);
        end
        tt(isc, ia, ipm) = toc(t0);
      end
      retc = true(lr.count, 1); dr = cell(1, numel(algs));
      for ia = 1:numel(algs)
        dr{ia} = lr.radius - lr.xpm(pms{ia}); retc = retc & isfinite(dr{ia});
      end
      for ia = 1:numel(algs)
        x = dr{ia}; rmse(isc, ia, ipm) = sqrt(mean(x(isfinite(x)).^2));
        rmsec(isc, ia, ipm) = sqrt(mean(x(retc).^2));
        fr(isc, ia, ipm) = sum(isfinite(x)) / lr.count;
      end
    end
    printf('[demo] %s scan %d/%d done (%d rays)\n', dname{ids}, isc, numel(S), l.count); fflush(stdout);
  end
  for ipm = 1:numel(nlist)
    n = nlist(ipm); jp = find(pn == n);
    printf('n = %d        rmse    rmsec   f       t[s]  | paper: rmse    rmsec   f\n', n);
    for ia = 1:numel(algs)
      ja = find(strcmp(pnames, algs{ia}));
      if isempty(jp), p = [NaN NaN NaN]; else
        p = [mean(paper.rmse(ids,:,ja,jp),'omitnan'), mean(paper.rmsec(ids,:,ja,jp),'omitnan'), mean(paper.f(ids,:,ja,jp),'omitnan')];
      end
      printf('  %-6s  %7.4f %7.4f %6.3f %6.2f |      %7.4f %7.4f %6.3f\n', algs{ia}, ...
        mean(rmse(:,ia,ipm)), mean(rmsec(:,ia,ipm)), mean(fr(:,ia,ipm)), mean(tt(:,ia,ipm)), p);
    end
    m = mean(rmsec(:,:,ipm), 1); iP = find(strcmp(algs,'PLE+'));
    best = all(m(iP) <= m(setdiff(1:numel(algs), iP)) + 1e-12);
    printf('[demo] %s n=%d: PLE+ has the lowest common-ray RMSE: %s\n', dname{ids}, n, mat2str(best));
    ok = ok && best;
  end
end

if ok
  printf('\n[demo] RESULT: PASS (README example 10 vertices; PLE+ most accurate on real and simulated scans, as in the paper)\n');
else
  printf('\n[demo] RESULT: FAIL\n'); exit(1);
end
