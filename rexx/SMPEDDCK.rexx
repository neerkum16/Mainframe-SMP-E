/* REXX SMPEDDCK - check a DDDEF listing against what a command needs */
/* Usage: SMPEDDCK dataset APPLY|ACCEPT                                */
/* Reads the SMPOUT or SMPLIST output of a LIST DDDEF run for one zone */
/* and reports each DDDEF the lab command needs as FOUND or MISSING.  */
/* It looks for each name as a whole word anywhere in the listing, so */
/* a name that appears only inside the SYSLIB CONCAT list counts as   */
/* FOUND. The listing layout was not captured on a live system.       */
/* Untested on z/OS. SMP/E decides what a command really needs.       */
/* Exit code: 0 all found, 4 something missing, 8 usage or read error. */
parse upper arg dsn cmd .
if dsn = '' | cmd = '' then do
  say 'Usage: SMPEDDCK dataset APPLY|ACCEPT'
  exit 8
end
work = 'SMPWRK1 SMPWRK2 SMPWRK3 SMPWRK4 SMPWRK6',
       'SYSUT1 SYSUT2 SYSUT3 SYSUT4'
select
  when cmd = 'APPLY' then
    need = 'SXYZMAC SXYZSRC SXYZLOAD SXYZDATA AXYZMOD AXYZMAC AXYZDATA',
           'SMPSCDS SMPMTS SMPSTS SMPLTS MACLIB MODGEN SYSLIB' work
  when cmd = 'ACCEPT' then
    need = 'AXYZMAC AXYZSRC AXYZMOD AXYZDATA SMPSCDS SMPSTS',
           'MACLIB MODGEN SYSLIB' work
  otherwise do
    say 'Command must be APPLY or ACCEPT'
    exit 8
  end
end
"ALLOC F(DDLIST) DA("dsn") SHR REUSE"
if rc <> 0 then do
  say 'Cannot allocate' dsn
  exit 8
end
"EXECIO * DISKR DDLIST (STEM ln. FINIS)"
"FREE F(DDLIST)"
seen. = 0
delims = "(),.'*=-+/:;" || '"'
do i = 1 to ln.0
  t = translate(ln.i, ' ', delims)
  t = translate(t)
  do j = 1 to words(need)
    n = word(need, j)
    if wordpos(n, t) > 0 then seen.n = seen.n + 1
  end
end
miss = 0
do j = 1 to words(need)
  n = word(need, j)
  if seen.n > 0 then say left(n, 9) 'FOUND'
  else do
    say left(n, 9) 'MISSING'
    miss = miss + 1
  end
end
say 'Checked' words(need) 'names for' cmd':' miss 'missing'
if miss > 0 then exit 4
exit 0
