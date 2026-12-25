/* REXX SMPEHOLD - list error, system and user holds in saved output */
/* Usage: SMPEHOLD dataset [ERROR|SYSTEM|USER|ALL]                   */
/* Reads a saved SMPOUT or SMPRPT data set from a REPORT ERRSYSMODS, */
/* APPLY CHECK or LIST HOLDDATA run. A line is reported when it has  */
/* a hold word (ERROR, SYSTEM, USER, HOLDERROR, HOLDSYSTEM, HOLDUSER)*/
/* and at least one 7-character SYSMOD ID. The report layout was not */
/* captured on a live system, so the match is by words, not columns. */
/* A line can name a reason ID (for example AXYZ001); it is shown as */
/* an ID too. Compare the result with the real report.               */
/* Untested on z/OS. SMP/E decides what a hold really blocks.        */
/* Exit code: 0 no hold lines, 4 hold lines found, 8 usage or error. */
parse upper arg dsn kind .
if dsn = '' then do
  say 'Usage: SMPEHOLD dataset [ERROR|SYSTEM|USER|ALL]'
  exit 8
end
if kind = '' then kind = 'ALL'
if wordpos(kind, 'ERROR SYSTEM USER ALL') = 0 then do
  say 'Kind must be ERROR, SYSTEM, USER or ALL'
  exit 8
end
"ALLOC F(HLDIN) DA("dsn") SHR REUSE"
if rc <> 0 then do
  say 'Cannot allocate' dsn
  exit 8
end
"EXECIO * DISKR HLDIN (STEM ln. FINIS)"
"FREE F(HLDIN)"
alpha = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$'
delims = "(),.'*=-+/:;" || '"'
cnt. = 0
found = 0
do i = 1 to ln.0
  t = translate(ln.i, ' ', delims)
  t = translate(t)
  cat = ''
  ids = ''
  do j = 1 to words(t)
    w = word(t, j)
    if w = 'ERROR' | w = 'HOLDERROR' | w = 'HOLDERR' then cat = 'ERROR'
    if w = 'SYSTEM' | w = 'HOLDSYSTEM' then cat = 'SYSTEM'
    if w = 'USER' | w = 'HOLDUSER' then cat = 'USER'
    if length(w) = 7 & verify(w, alpha) = 0 then
      if verify(w, '0123456789', 'M') > 0 then ids = ids w
  end
  if cat <> '' & ids <> '' then
    if kind = 'ALL' | kind = cat then do
      found = found + 1
      cnt.cat = cnt.cat + 1
      say right(i, 5) left(cat, 7) strip(ids)
    end
end
say 'ERROR  hold lines:' cnt.ERROR
say 'SYSTEM hold lines:' cnt.SYSTEM
say 'USER   hold lines:' cnt.USER
if found > 0 then exit 4
exit 0
