/* REXX SMPEPREQ - summarize prerequisite and requisite conditions  */
/* Usage: SMPEPREQ dataset                                           */
/* Reads a saved SMPOUT or SMPRPT data set from an APPLY CHECK or    */
/* ACCEPT CHECK run. A line is reported when it has a relationship   */
/* word (PRE, REQ, IFREQ, NPRE, PREREQUISITE, REQUISITE and their    */
/* plurals) and at least one 7-character SYSMOD ID. Lines that carry */
/* a GIM message ID of severity E or S are marked. The message and   */
/* report layouts were not captured on a live system, so the match   */
/* is by words, not columns. Compare the result with the real report.*/
/* Untested on z/OS. SMP/E decides what a command really needs.      */
/* Exit code: 0 nothing found, 4 lines found, 8 usage or read error. */
parse upper arg dsn .
if dsn = '' then do
  say 'Usage: SMPEPREQ dataset'
  exit 8
end
"ALLOC F(PRQIN) DA("dsn") SHR REUSE"
if rc <> 0 then do
  say 'Cannot allocate' dsn
  exit 8
end
"EXECIO * DISKR PRQIN (STEM ln. FINIS)"
"FREE F(PRQIN)"
alpha = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$'
delims = "(),.'*=-+/:;" || '"'
rel = 'PRE REQ IFREQ NPRE PREREQUISITE PREREQUISITES REQUISITE REQUISITES'
found = 0
errs = 0
do i = 1 to ln.0
  t = translate(ln.i, ' ', delims)
  t = translate(t)
  hit = ''
  ids = ''
  mark = ' '
  do j = 1 to words(t)
    w = word(t, j)
    if wordpos(w, rel) > 0 & wordpos(w, hit) = 0 then hit = hit w
    if length(w) = 9 & left(w, 3) = 'GIM' then do
      s = right(w, 1)
      if s = 'E' | s = 'S' then mark = '*'
    end
    if length(w) = 7 & verify(w, alpha) = 0 then
      if verify(w, '0123456789', 'M') > 0 & left(w, 3) <> 'GIM' then,
        if wordpos(w, ids) = 0 then ids = ids w
  end
  if hit <> '' & ids <> '' then do
    found = found + 1
    if mark = '*' then errs = errs + 1
    say right(i, 5) mark left(strip(hit), 12) strip(ids)
  end
end
say 'Lines with a relationship and a SYSMOD ID:' found
say 'Of those, with an E or S message       :' errs
say '(* marks a line that has a GIM message of severity E or S)'
if found > 0 then exit 4
exit 0
