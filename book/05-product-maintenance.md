
# Module 5: Product Maintenance

## Module goals

After this module you can:

- Say what a maintenance SYSMOD is, and read its ID and its `++VER` statement to see where it installs and what it depends on.
- Choose between a replacement (`++MAC`, `++SRC`) and an update (`++MACUPD`, `++SRCUPD`) and read the resulting element service level (`FMID`, `RMID`, `UMID`).
- Test prerequisite, requisite, supersede and negative prerequisite relationships with `APPLY CHECK` and `GROUP`.
- Resolve a USER, a SYSTEM and an ERROR hold by the documented methods: `BYPASS`, `++RELEASE` and a fixing PTF that supersedes the held SYSMOD.
- Run `REPORT ERRSYSMODS` and read which installed SYSMODs have an unresolved error hold.
- Detect a regression with `APPLY CHECK` and apply the corrected SYSMOD.
- Back out applied SYSMODs with `RESTORE CHECK` and `RESTORE`, explain why `RESTORE` refuses an accepted SYSMOD, and discard a received SYSMOD with `REJECT`.

Course objectives covered: installing service, identifying and correcting installation problems, interpreting output, resolving maintenance conflicts with reports, handling missing prerequisites and requisites, and resolving error holds.

Prerequisites: the environment from Modules 1 to 4. Conventions are unchanged: high-level qualifier `SMPE.LAB`, zones `GLOBAL`, `TGT1`, `DLB1`, SREL `Z038`, fictional product XYZ, FMID `HXYZ110`. Every code file is listed in `labs/manifest.json` with its verification status, printed under each file below. A file marked `verified: no` has not been run on z/OS.

Curriculum notes: this module covers the 31 sub-topics listed for Module 5 in `curriculum.md`. The curriculum text "Product maintenance +++VER statement" has a typo; the statement is `++VER`, and the heading is corrected through `heading_overrides`. The heading "The REPORT ERROR SYSMODS command" is kept as the curriculum words it; the command is `REPORT ERRSYSMODS`.

State this module expects on entry. Verify each item with the `LIST` output of M05-L01; do not assume it.

| Item | State |
|---|---|
| `HXYZ110` | Installed in `TGT1` and `DLB1` (M01-L02). |
| `UA00001` | Applied in `TGT1` (M01-L03). Accepted in `DLB1` if step 3 of M01-L03 was done. M05-L01 accepts it if not, because `RESTORE` of a later `XYZMAC1` replacement is only clean when the previous level is in `DLB1`. |
| `UM00001` | As left by M01-L04: rejected. Not used here. |
| `JXYZ112`, `UA00010`, `UA00020`, `UA00021` | Applied and accepted (M03, M04). They can no longer be restored. Module 5 does not build on them, except that M05-L11 uses `UA00020` to show a refused `RESTORE`. |
| `UA00002`, `UA00003`, `UA00004` | Received with `HOLDXYZ` (M02-L02, M02-L03): `UA00002` has a USER hold (`CHGCTL1`), `UA00003` a SYSTEM hold (`ACTION`), `UA00004` an ERROR hold (`AXYZ001`, comment "fixed by a later PTF"). `UA00003` requires `UA00002`; `UA00004` needs `UA00002` as prerequisite. Module 5 owns them. They stay unaccepted so `RESTORE` stays possible. |
| `UA00011`, `UA00012` | Received, never applied (M03-L07). Not used here. |
| `HXYZ120`, `HXYZ121` | State depends on M03-L06. Not used here. |
| Used IDs | `UA00001`, `UM00001`, `UA00010` to `UA00012`, `UA00020`, `UA00021`, `UA00097`, `UA00098`, `HXYZ120`, `HXYZ121`, `JXYZ111`, `JXYZ112`. |

New SYSMODs use `UA00030` to `UA00038` and the SOURCEID `LABM05`. `UA00039` is unused. `UA00040` to `UA00049` stay free for Module 6.

Rules for every lab in this module:

- Every APPLY, ACCEPT, RESTORE and REJECT uses `SELECT`. Never run a mass-mode command (one without `SELECT`): it would select `UA00004`, `UA00011`, `UA00012` and the other received SYSMODs.
- Run `APPLY CHECK` and read it before every real `APPLY`. The jobs that do both run the real step only if the check ended with return code 4 or lower.
- Run `M05L01-BACKUP5` before every lab that changes state. It is the rollback.
- The Module 3 and Module 4 restore jobs are stale. `M03L01-RESTORE` would load the CSI as it was in Module 3 against libraries that Modules 3 and 4 have since changed, and `M04L01-RESTOR4` does the same for Module 4 and the target libraries. Do not use either for Module 5. Use `M05L01-RESTOR5`.
- `UA00002` to `UA00004`, and every Module 5 PTF, are never accepted in this module.

Sections listed under `unverified_topics` in this article's front matter describe behavior that was not confirmed against the SMP/E Reference, Commands or User's Guide. Treat them as a starting point and confirm with `LIST` output and the books. The Commands and Reference chapters were read in the z/OS 2.1 and later PDF editions (see Sources); recheck the 2.1 and 2.2 pages against the current release.

Carry-overs, not fixed here:

- The `GLOBALZONE` entry created in M01-L01 carries `FMID(HXYZ110)`. Its effect is unconfirmed.
- `SMPEHOLD`, `SMPEPREQ` and the other REXX utilities have not been run on z/OS. `SMPEHOLD` and `SMPEPREQ` match words, not report columns, because no report was captured.
- Several cited IBM pages are the z/OS 2.1 and 2.2 versions.
- Module 4 unverified items remain open: the `SYSLIB` order on ACCEPT, the entries JCLIN creates in `DLB1`, whether `DLB1` needs `SXYZ*` DDDEFs, and whether `ACCEPT CHECK` catches a missing `TXLIB` DD.
- `labs/expected/` is empty and no manifest entry is verified.

### Unverified details

These points were not confirmed against the IBM books and are open for the first run on z/OS:

- Whether SMP/E treats `SUP(AXYZ001)` alone as enough to resolve the ERROR hold, or needs the held SYSMOD ID as well (`UA00030` names both).
- Whether `./ ENDUP` is required, and how SMP/E handles sequence numbers in columns 73 to 80 of `++MACUPD` text.
- Whether `RESTORE` of a SYSMOD works when its predecessor is applied and not accepted (`ACCUA1` avoids the question).
- Whether `REJECT` refuses applied SYSMODs by default (inferred from the BYPASS operands).
- Whether `NPRE` is enforced from one side only; the labs code it on both functions.
- The `COND=(4,LT,CHK.SMP)` form with a procedure step name.
- The layout of the CHECK and report output that `SMPEHOLD` and `SMPEPREQ` read. Both utilities are untested.

---

## Product maintenance (service)

Service is any change to a product that is already installed: a fix for a problem, a preventive update, or a local change. SMP/E handles all of it as SYSMODs, with the same RECEIVE, APPLY, ACCEPT path as a function (Modules 2 to 4). What differs is the risk. A function arrives as a coherent whole; service arrives as many small changes that each assume a certain level of the product underneath. SMP/E's job in maintenance is to check that assumption: the relationships a SYSMOD declares, the holds that report known problems, and the service level of every element.

```mermaid
flowchart LR
    R["RECEIVE: SYSMOD and HOLDDATA into the global zone"] --> C["APPLY CHECK"]
    C --> H{"Holds, relationships, regression clean?"}
    H -->|No| F["Resolve: BYPASS, ++RELEASE, fixing PTF, missing SYSMOD"]
    F --> C
    H -->|Yes| A["APPLY into TGT1"]
    A --> T{"Tested?"}
    T -->|No| RS["RESTORE: back out"]
    T -->|Yes| AC["ACCEPT into DLB1"]
    AC -.-> N["No RESTORE after this"]
```

This module works on the middle of that picture: the checks before APPLY, the ways to clear what the checks find, and the way back (`RESTORE`) while a SYSMOD is applied and not yet accepted.

---

## Product maintenance sysmods

Three SYSMOD types carry maintenance (see Module 1 and Module 2 for the full list):

| Type | Statement | Purpose |
|---|---|---|
| PTF | `++PTF(id)` | Preventive service for every customer of the product |
| APAR | `++APAR(id)` | Fix for one problem, usually a temporary one |
| USERMOD | `++USERMOD(id)` | Local change to an element, with an ID the site chooses |

A function can also change installed code, and it is the only type that may carry `NPRE` and `DELETE` on its `++VER`. Module 5 therefore uses two new functions for the negative prerequisite lab.

A maintenance SYSMOD names the function it belongs to with `FMID` on `++VER`, carries its changed elements inline or through relative files, and may carry `++HOLD` statements or have HOLDDATA received for it. The SYSMODs this module adds:

| SYSMOD | Type | Relationship and content | Lab |
|---|---|---|---|
| `UA00030` | PTF | `PRE(UA00002)`, `SUP(UA00004,AXYZ001)`; replaces `XYZMAC3`. The fix for the error hold on `UA00004`. | M05-L04 |
| `UA00031` | PTF | `PRE(UA00001)`; replaces `XYZMAC1` without the `UA00002` line. The regression case. | M05-L08 |
| `UA00032` | PTF | `PRE(UA00002)`, `SUP(UA00031,AXYZ002)`; replaces `XYZMAC1` with sequence numbers. The corrected PTF. | M05-L08 |
| `UA00033` | PTF | `PRE(UA00032)`; `++MACUPD` of `XYZMAC1`. | M05-L06, M05-L09 |
| `UA00034` | PTF | `REQ(UA00035)`; adds `XYZSRC3`. | M05-L06, M05-L10 |
| `UA00035` | PTF | Adds `XYZSRC4`. The requisite of `UA00034`. | M05-L06, M05-L10 |
| `UA00036` | Function | `NPRE(UA00037)`; adds `XYZMAC5`. | M05-L10 |
| `UA00037` | Function | `NPRE(UA00036)`; adds `XYZMAC6`. | M05-L10 |
| `UA00038` | PTF | Adds `XYZMAC8`. Carries a USER hold (`CHGCTL2`) from `HOLDM05`. | M05-L05 |

The packages are in `labs/m05/mcs/`. Upload each to the member of `SMPE.LAB.SMPPTFIN` with the same name, and the three HOLDDATA members to `SMPE.LAB.HOLDDATA`.

---

## Product maintenance sysmod naming convention

A SYSMOD ID is seven characters and is unique in a zone. The convention is by owner, not enforced by SMP/E: IBM service uses its own prefixes, a vendor uses its own, and a USERMOD uses an ID the site chooses. The lab convention:

| Prefix | Used for | Examples |
|---|---|---|
| `H` and `J` plus `XYZ` and three digits | Functions of product XYZ | `HXYZ110`, `JXYZ112` |
| `UA` plus five digits | Lab PTFs | `UA00030` |
| `UM` plus five digits | Lab USERMODs | `UM00001` |
| Four letters and three digits | Lab APAR or reason IDs in HOLDDATA | `AXYZ001`, `AXYZ002` |

Two rules matter to maintenance. First, the ID in a `++HOLD` or `++RELEASE` must match the SYSMOD ID exactly, and for an ERROR hold the reason ID is the APAR number that the hold is about (Module 2). Second, when a fixing PTF names `SUP(AXYZ001)`, it matches the reason ID the same way, so a typo in either place leaves the hold unresolved.

The IBM naming rules for real PTFs and APARs were not confirmed for this article. The prefix has no meaning to SMP/E in these labs, and the labs do not depend on it.

---

## Product maintenance ++VER statement

`++VER` is the first control statement after the header of a maintenance SYSMOD. Module 2 gives the full operand table. For maintenance these operands decide what the SYSMOD may be installed on:

| Operand | Maintenance meaning |
|---|---|
| `srel` | The system release. Must match the zone `SREL` (`Z038`). |
| `FMID` | The function this service is for. Only that FMID satisfies it, not a superseding one. |
| `PRE` | Must be installed already or in the same APPLY. |
| `REQ` | Must be installed already or in the same APPLY, in any order. |
| `SUP` | SYSMODs this one supersedes. |
| `NPRE`, `DELETE` | Functions only. |

For an update (`++MACUPD`, `++SRCUPD`), the Reference says `PRE` should name the previous replacing SYSMOD and the last SYSMOD that updated the element. `UA00033` follows it: `PRE(UA00032)`, because `UA00032` replaced `XYZMAC1` last and nothing has updated it since.

`UA00030` is the shortest example of a fix that also supersedes:

`labs/m05/mcs/UA00030.mcs` - member `UA00030` - verified: no

```text
++PTF(UA00030) .
++VER(Z038) FMID(HXYZ110) PRE(UA00002) SUP(UA00004,AXYZ001) .
++MAC(XYZMAC3) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC3 &P1
&NAME    DC    CL8'&P1'
&NAME.2  DC    CL8'FIX1'
         MEND
```

`RECEIVE` does not check `PRE`, `REQ` or `NPRE`. They are enforced by APPLY, ACCEPT and RESTORE, so a received SYSMOD with an unmet prerequisite looks normal until you run `APPLY CHECK`.

Curriculum typo: the sub-topic reads "Product maintenance +++VER statement". There is no `+++VER`.

---

## Updating MAC and SRC elements

A SYSMOD changes a macro or a source member in one of two ways:

| Form | Statement | What it carries | Requirement |
|---|---|---|---|
| Replacement | `++MAC`, `++SRC` | The whole new element | Must carry every earlier change you want to keep |
| Update | `++MACUPD`, `++SRCUPD` | Only `./ CHANGE` statements | The element must already be at the level the update expects |

Facts from the Reference for updates:

- The update text must follow the MCS statement directly and must not contain records that start with `++`.
- Only the IEBUPDTE statements `./ CHANGE` and `./ ENDUP` are allowed. `NAME` on `./ CHANGE` must match the element name. `./ CHANGE` cannot be continued.
- When several updates touch the same lines, SMP/E uses the last one.
- `++MACUPD` operands are `ASSEM`, `DISTMOD`, `DISTSRC`, `DISTLIB`, `MALIAS`, `PREFIX` and `SYSLIB`. `++SRCUPD` takes `DISTLIB`, `DISTMOD` and `SYSLIB`; only the name is required.
- An update that tries to change ownership with `VERSION` cannot be installed.
- An update can set the assembly indicator (through `ASSEM` or the element's own assembly information) and cause modules to be reassembled that you did not expect.

```mermaid
flowchart TD
    B["XYZMAC1 at UA00002: lines PTF1 and PTF2"] --> R["UA00032 replaces: whole macro with sequence numbers"]
    R --> U["UA00033 updates: ./ CHANGE of two lines"]
    R -.-> RM["RMID becomes UA00032"]
    U -.-> UM["UMID gains UA00033, RMID stays UA00032"]
```

`UA00032` is a replacement, written with sequence numbers in columns 73 to 80 so that a later update can name lines:

`labs/m05/mcs/UA00032.mcs` - member `UA00032` - verified: no

```text
++PTF(UA00032) .
++VER(Z038) FMID(HXYZ110) PRE(UA00002) SUP(UA00031,AXYZ002) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO                                                          00000010
&NAME    XYZMAC1 &P1                                                    00000020
&NAME    DC    CL8'&P1'                                                 00000030
&NAME.2  DC    CL8'PTF1'                                                00000040
&NAME.3  DC    CL8'PTF2'                                                00000050
&NAME.4  DC    CL8'PTF32'                                               00000060
         MEND                                                           00000070
```

`UA00033` is an update. It replaces the line numbered 60 and inserts a line numbered 65:

`labs/m05/mcs/UA00033.mcs` - member `UA00033` - verified: no

```text
++PTF(UA00033) .
++VER(Z038) FMID(HXYZ110) PRE(UA00032) .
++MACUPD(XYZMAC1) DISTLIB(AXYZMAC) .
./ CHANGE NAME=XYZMAC1
&NAME.4  DC    CL8'PTF33'                                               00000060
&NAME.5  DC    CL8'PTF33B'                                              00000065
./ ENDUP
```

The sequence-number rules were not stated in the Reference pages read, and the examples there show the numbers only in sample data. Whether `./ ENDUP` is required, and how SMP/E treats unnumbered members, are unverified; see M05-L09 for what to check.

A replacement is the safer choice when the element is small or when many earlier SYSMODs touched it. An update keeps the SYSMOD small and shows exactly what changed, but it is only valid on top of the exact level it expects, which is why its `PRE` must be right.

---

## Updating MOD (and LMOD) elements

A load module is built from MOD elements, so there are two levels to update. A MOD is replaced by `++MOD` (an object deck supplied inline or through `TXLIB`, as `JXYZ112` does for `XYZMOD1` in Module 3) or changed in place with `++ZAP`. The LMOD, the load module in the target library, is then rebuilt by SMP/E with the link-edit that the JCLIN recorded in the `LMOD` entry. Service for a module therefore does not name the LMOD; it names the MOD, and SMP/E relinks every LMOD that contains it.

```mermaid
flowchart LR
    S["SYSMOD: ++MOD or ++ZAP"] --> M["MOD entry: RMID or UMID changes"]
    M --> L["LMOD entries that contain the MOD"]
    L --> LE["Relink into SXYZLOAD with the JCLIN link-edit"]
```

The labs do not update a MOD. A `++ZAP` needs verification data in its text and exact syntax from the Reference, which was not confirmed for this article, and a `++MOD` replacement would need an object deck and a `TXLIB` DD like the one in M03-L04. The `UA00033` pattern (a small update on top of a known level, with `PRE` on the last replacing SYSMOD) is the one to follow when you write a MOD update. Confirm the `++ZAP` statement and the relink behavior in the Reference before relying on this section.

---

## Sysmod relationships

A SYSMOD can declare four relationships on `++VER`. A fifth, the conditional requisite `++IF`, belongs to Module 6.

| Relationship | Operand | Rule | Enforced at |
|---|---|---|---|
| Prerequisite | `PRE` | Installed already or in the same run | APPLY, ACCEPT, RESTORE |
| Requisite | `REQ` | Installed already or in the same run, any order | APPLY, ACCEPT, RESTORE |
| Supersede | `SUP` | This SYSMOD includes the named ones | APPLY, ACCEPT |
| Negative prerequisite | `NPRE` | Named function must not be installed (functions only) | APPLY, ACCEPT |

The SYSMODs of this module form this graph. An arrow points from a SYSMOD to what it needs; a dotted arrow is "supersedes".

```mermaid
flowchart TD
    UA2["UA00002"] --> UA1["UA00001"]
    UA3["UA00003"] -->|REQ| UA2
    UA4["UA00004"] -->|PRE| UA2
    UA30["UA00030"] -->|PRE| UA2
    UA30 -.->|SUP| UA4
    UA31["UA00031"] -->|PRE| UA1
    UA32["UA00032"] -->|PRE| UA2
    UA32 -.->|SUP| UA31
    UA33["UA00033"] -->|PRE| UA32
    UA34["UA00034"] -->|REQ| UA35["UA00035"]
    UA36["UA00036 function"] ---|NPRE both ways| UA37["UA00037 function"]
```

`APPLY` with `CHECK` is how you read the graph before installing. `GROUP` follows `PRE`, `REQ` and `IFREQ` to include what is missing.

---

## The prerequisite relationship

`PRE(id)` says that the named SYSMOD must be installed before this one: already in the zone, or earlier in the same APPLY. SMP/E installs the selected SYSMODs in prerequisite order, so a `PRE` inside the same run is satisfied.

If the prerequisite is neither installed nor selected, `APPLY` does not select the SYSMOD and the report names the missing SYSMOD. Two ways to resolve it: apply the prerequisite first, or add `GROUP` so SMP/E adds the unapplied `PRE`, `REQ` and `IFREQ` SYSMODs for you. `BYPASS(PRE)` exists, but it leaves the zone with a SYSMOD whose assumption is false; no lab uses it.

In these labs: `UA00002` has `PRE(UA00001)`, which M01-L03 satisfied. `UA00033` has `PRE(UA00032)`. In M05-L06 step `PRE1` selects `UA00033` alone and is expected to be refused, and step `PRE2` adds `GROUP` and is expected to pull in `UA00032`. Record the message IDs and compare the report layout with the one in Module 3.

A prerequisite chain also decides what `RESTORE` allows later: you cannot restore a SYSMOD that another applied SYSMOD needs (see Sysmod relationships and restore).

---

## The requisite relationship

`REQ(id)` says that the named SYSMOD must also be installed, already or in the same run, but in any order. Two SYSMODs that name each other are corequisites and must be applied in the same command. A requisite is for SYSMODs that need each other's text but are not strictly ordered.

`UA00034` has `REQ(UA00035)`. `UA00003` has `REQ(UA00002)`; M05-L03 applies them one after the other. The checks in M05-L06:

| Step | Selection | Expected |
|---|---|---|
| `REQ1` | `UA00034` alone | Refused: requisite `UA00035` is not installed or selected |
| `REQ2` | `UA00034` with `GROUP` | `UA00035` is added to the selection |
| `REQ3` | `UA00034` and `UA00035` | Accepted, with no `GROUP` |

M05-L10 then applies the pair for real. A requisite that is held or unavailable can be replaced by a superseding SYSMOD if you code `GROUPEXTEND` instead of `GROUP`.

`SMPEPREQ` summarizes the lines of a saved CHECK report that mention `PRE`, `REQ`, `IFREQ` or `NPRE` together with SYSMOD IDs:

`rexx/SMPEPREQ.rexx` - member `SMPEPREQ` - verified: no

```rexx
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
```

It matches words, not columns, because the report layout was not captured. Compare its result with the report itself.

---

## The supersede relationship

`SUP(id,...)` says that this SYSMOD contains the function of the named ones. Once it is installed, the named SYSMODs are not needed and are not installed; anything that needs them is satisfied by the superseding SYSMOD. In `GROUPEXTEND`, SMP/E looks for a superseding SYSMOD when a requisite is held or unavailable.

Supersede is how a fix replaces a broken PTF without installing the broken one. `UA00030` names `SUP(UA00004,AXYZ001)`. It supersedes the held PTF `UA00004`, and its `AXYZ001` entry matches the reason ID of the ERROR hold, so the hold has a resolver. Naming both is the lab's choice. Module 2 shows the reason ID alone (`SUP(AXYZ001)`) as the way to satisfy the hold; whether SMP/E needs the held SYSMOD ID as well is unverified.

```mermaid
flowchart LR
    UA4["UA00004: ERROR hold AXYZ001, received"] -.->|"superseded by"| UA30["UA00030: PRE UA00002, SUP UA00004 and AXYZ001"]
    UA30 --> APP["APPLY UA00030 into TGT1"]
    APP --> R["UA00004 is not installed and the hold has a resolver"]
```

M05-L04 applies `UA00030` and then runs a `CHECK` on `UA00004` to see how SMP/E reports a superseded SYSMOD. A superseding SYSMOD must itself carry the prerequisites of what it supersedes (here `PRE(UA00002)`, which `UA00004` needed), or the zone would have service without its base.

---

## The negative prerequisite relationship

`NPRE(id)` names a function that must not be installed together with this one. The Reference allows it only on functions, so a PTF cannot carry it. Module 5 therefore tests it with two new functions, `UA00036` and `UA00037`, each naming the other:

`labs/m05/mcs/UA00036.mcs` - member `UA00036` - verified: no

```text
++FUNCTION(UA00036) .
++VER(Z038) NPRE(UA00037) .
++MAC(XYZMAC5) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC5 &P1
&NAME    DC    CL8'&P1'
         MEND
```

`labs/m05/mcs/UA00037.mcs` - member `UA00037` - verified: no

```text
++FUNCTION(UA00037) .
++VER(Z038) NPRE(UA00036) .
++MAC(XYZMAC6) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC6 &P1
&NAME    DC    CL8'&P1'
         MEND
```

The sequence in M05-L10: apply `UA00036`, then run `APPLY SELECT(UA00037) CHECK`. The check is expected to be refused because the negative prerequisite `UA00036` is installed. The labs code `NPRE` in both directions. Whether SMP/E enforces it from only one side was not confirmed, so the pair is the safe construction.

Use `NPRE` for functions that cannot coexist: two products that own the same element, or two levels of a feature. A negative prerequisite is different from supersede: supersede says "I include that one", `NPRE` says "I cannot live with that one".

`UA00036` and `UA00037` are functions with new IDs from the `UA` range. They are not deltas of `HXYZ110`; they add `XYZMAC5` and `XYZMAC6`. They stay applied after M05-L10.

---

## TZONE sysmod entries – examples

After APPLY, the target zone holds a `SYSMOD` entry for every installed SYSMOD. The entry records, as subentries, what SMP/E needs to enforce the relationships later: the type and status, the `FMID`, the relationships from `++VER` (`PRE`, `REQ`, `SUP`), the elements the SYSMOD changed (`MAC`, `SRC`, `MOD`, `DATA`), the source ID, and the dates. `LIST SYSMODS` prints the entry for each SYSMOD; `LIST SYSMODS` after `UA00030` is the example of a PTF that supersedes.

| Subentry (expected) | `UA00002` | `UA00030` | `UA00033` |
|---|---|---|---|
| Status | Applied | Applied | Applied |
| `FMID` | `HXYZ110` | `HXYZ110` | `HXYZ110` |
| `PRE` | `UA00001` | `UA00002` | `UA00032` |
| `SUP` | none | `UA00004`, `AXYZ001` | none |
| Element subentries | `MAC` `XYZMAC1` | `MAC` `XYZMAC3` | `MACUPD` of `XYZMAC1` |
| `SOURCEID` | `LABSRC1` | `LABM05` | `LABM05` |

The table is what to look for, not captured output. The exact subentry names and layout were not confirmed; read your own `LIST SYSMODS` output from M05-L03, M05-L04 and M05-L09 and save it to `labs/expected/` under the lab ID. The distribution zone gets the same entry for an accepted SYSMOD (Module 4); nothing here is accepted, so `DLB1` is unchanged.

---

## Related APPLY command parameters

These are the `APPLY` operands this module uses, all from the Commands book:

| Operand | Effect | Used in |
|---|---|---|
| `SELECT(id,...)` | Names the SYSMODs. Always used here. | every lab |
| `CHECK` | Dry run: tests for errors, reports the libraries that would change and the SYSMODs that would regress, updates nothing permanent | every APPLY |
| `GROUP` | Adds unapplied `PRE`, `REQ` and `IFREQ` SYSMODs of the selection. Ignored with no other selection operand. Cannot be combined with `GROUPEXTEND`. | M05-L06, M05-L10 |
| `GROUPEXTEND` (`GEXT`) | As `GROUP`; for a requisite that is held or unavailable, takes a superseding SYSMOD, and for an error reason ID one that matches or supersedes it. `NOAPARS` and `NOUSERMODS` exclude those types. If no replacement exists, the dependent SYSMOD ends. | text only |
| `BYPASS(HOLDUSER(reason))` | Treats the USER hold as a warning | M05-L03 |
| `BYPASS(HOLDSYSTEM(reason))` | Treats the SYSTEM hold as a warning. A SYSMOD list can narrow it: `BYPASS(HOLDSYSTEM(ACTION(UA00003)))`. | M05-L03 |
| `BYPASS(HOLDERROR(apar))` | Treats the ERROR hold as a warning. With no list, all error reasons are bypassed. | M05-L04 (CHECK only) |
| `BYPASS(HOLDCLASS, HOLDFIXCAT, ID, IFREQ, PRE, REQ, XZIFREQ)` | Other bypasses. Not used. | none |
| `REDO` | Reapply a SYSMOD that is already applied. Only the selected SYSMODs, not those added by `GROUP`. | none |

A `CHECK` run is cheap and changes no library. The labs use this pair in one job:

```
//CHK      EXEC SMPPROC
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
```

`COND` bypasses the real step if the check ended above return code 4. The `COND` form with a step and a procedure step name is standard JCL but was not run on z/OS; if your site rejects it, run the check job first and the apply job second.

Keep `BYPASS` narrow. A bypass with a reason ID hides only that hold; a bypass without one hides every hold of that type.

---

## Element service level

The service level of an element says which SYSMODs last changed it. SMP/E keeps it in the element entry: `FMID` is the function that introduced the element, `RMID` is the SYSMOD that last replaced it, and `UMID` lists the SYSMODs that updated it since. Module 3 introduced the three fields for target-zone elements and Module 4 for distribution-zone elements. This module uses them to prove what a SYSMOD did.

| Change | `FMID` | `RMID` | `UMID` |
|---|---|---|---|
| Function installs `XYZMAC1` | `HXYZ110` | `HXYZ110` | none |
| `UA00002` replaces it | `HXYZ110` | `UA00002` | none |
| `UA00032` replaces it again | `HXYZ110` | `UA00032` | none |
| `UA00033` updates it | `HXYZ110` | `UA00032` | `UA00033` |

The last two rows are what M05-L08 and M05-L09 should show for `XYZMAC1` in `TGT1`. The table is the expectation, not captured output. A replacement is expected to reset `UMID`, since the new element contains the earlier updates; confirm that with `LIST MAC(XYZMAC1)` after `UA00032`.

The service level is also what regression detection uses (see Sysmod regression): a SYSMOD that would install an element at a level that does not include the current `RMID` or `UMID` is a candidate for regression.

---

## Tracking the service level of an element

The only way to track a level is to read it from the zone after every change. `M05L09-TRKMAC` lists `XYZMAC1` in both zones and all SYSMODs in the target zone:

`labs/m05/jcl/M05L09-TRKMAC.jcl` - member `TRKMAC` - verified: no

```jcl
//M05L09T  JOB (ACCT),'SMPE M05 L09T',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. RECORD FMID, RMID AND UMID OF XYZMAC1 IN BOTH ZONES.
//TGT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
//DLB      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  LIST MAC(XYZMAC1) .
/*
```

Procedure used in the labs. Run the job after each SYSMOD that touches `XYZMAC1` and fill in a table like this one:

| After | `RMID` in `TGT1` | `UMID` in `TGT1` | `RMID` in `DLB1` | Expected change |
|---|---|---|---|---|
| Entry state (M05-L01) | `UA00002` | none | `UA00001` or `UA00002` depending on whether `UA00002` was accepted; it was not | `DLB1` lags `TGT1` |
| `UA00032` (M05-L08) | `UA00032` | none | unchanged | `RMID` moves in `TGT1` only |
| `UA00033` (M05-L09) | `UA00032` | `UA00033` | unchanged | `UMID` gains an entry |
| RESTORE `UA00033` (M05-L11) | `UA00032` | none | unchanged | Back to the previous row |

The `DLB1` column stays at the level of the last ACCEPT because nothing in this module is accepted (apart from `UA00001`, if M05-L01 needed it). That gap between the two zones is what makes `RESTORE` possible: SMP/E rebuilds the target element from the distribution copy, so the distribution copy has to hold the previous level.

Never build a tracking sheet from memory. Save the `LIST` output of each step under `labs/expected/M05L09-TRKMAC-<step>.txt`.

---

## Element entries - service level

Each element type has its own entry layout, and the service level fields sit in all of them (Module 3 for the target zone, Module 4 for the distribution zone):

| Entry | Zone | Service level fields | Module 5 use |
|---|---|---|---|
| `MAC` | `TGT1` | `FMID`, `RMID`, `UMID`, `DISTLIB`, `LASTUPD` | `XYZMAC1`, `XYZMAC3`, `XYZMAC5`, `XYZMAC6`, `XYZMAC8` |
| `SRC` | `TGT1` | as `MAC` | `XYZSRC3`, `XYZSRC4` |
| `MAC` | `DLB1` | `FMID`, `RMID`, `UMID` | `XYZMAC1` for the lag against `TGT1` |
| `SYSMOD` | both | status, `FMID`, relationships, element list | every SYSMOD |

A `++MACUPD` records its update in `UMID` of the target `MAC` entry and a `++MAC` replacement in `RMID`. For macros, `LASTUPD` names the last SYSMOD to change the element and the type of change (not confirmed in detail here; read `LIST MAC` output).

The element lists in the `SYSMOD` entries give you the reverse view: starting from a SYSMOD, find every element it touches. This is the view used for impact analysis before a `RESTORE`.

---

## Exception sysmods

An exception SYSMOD is held back from normal installation because it has a hold. SMP/E marks it in the global zone through HOLDDATA and reports it in the `SMPOUT` of APPLY. The three categories this module works with and what each needs (the fourth, FIXCAT, is in Module 7):

| Category | Meaning | Cleared by | Lab |
|---|---|---|---|
| `USER` | A local hold, for example for change control | `BYPASS(HOLDUSER(reason))` or `++RELEASE` | M05-L03, M05-L05 |
| `SYSTEM` | An action you must do first (IPL, install an exit) | `BYPASS(HOLDSYSTEM(reason))` after you did the action | M05-L03 |
| `ERROR` | A known problem the SYSMOD causes | A PTF that fixes it and supersedes or matches the reason ID, or `BYPASS(HOLDERROR(apar))` | M05-L04 |

An exception SYSMOD is not a failed SYSMOD. It is an unapplied one that SMP/E refuses until you resolve its hold. HOLDDATA arrives by `RECEIVE HOLDDATA` or inside the SYSMOD as `++HOLD`. A `++RELEASE` is supplied only in SMPHOLD data, and it does not remove a hold from a `++HOLD` coded inside the SYSMOD.

`SMPEHOLD` extracts hold words with SYSMOD IDs from a saved report. Use it on the CHECK output of M05-L03 to see the three exception SYSMODs at once:

`rexx/SMPEHOLD.rexx` - member `SMPEHOLD` - verified: no

```rexx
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
```

The utility is untested and matches words, not report columns.

---

## Resolving error holds

An ERROR hold means a SYSMOD has a known problem described by an APAR. The ways to resolve it, in order of preference:

1. Install the fix. A PTF that names the reason APAR on `SUP` (or supersedes the held SYSMOD) satisfies the hold. SMP/E then selects the fix instead of the broken one.
2. Use `GROUPEXTEND` so SMP/E looks for the superseding SYSMOD for you.
3. Bypass with `BYPASS(HOLDERROR(apar))` after you decided the risk is acceptable. Never leave the bypass in an automated job.

```mermaid
flowchart TD
    H["UA00004: ERROR hold, reason AXYZ001"] --> Q{"Fix available?"}
    Q -->|Yes| F["RECEIVE the fix, UA00030 with SUP(UA00004,AXYZ001)"]
    F --> A["APPLY CHECK then APPLY UA00030"]
    Q -->|No| B["BYPASS(HOLDERROR(AXYZ001)) with a recorded decision"]
```

M05-L04 does the first path. `M05L04-ERRCHK` checks `UA00004` and then checks it with `BYPASS(HOLDERROR(AXYZ001))`; the bypass step is never run for real:

`labs/m05/jcl/M05L04-ERRCHK.jcl` - member `ERRCHK` - verified: no

```jcl
//M05L04C  JOB (ACCT),'SMPE M05 L04C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. CHK2 SHOWS THE BYPASS METHOD AND IS NEVER RUN
//* FOR REAL IN THIS MODULE: THE FIXING PTF IS THE METHOD USED.
//CHK1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK .
/*
//CHK2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK
    BYPASS(HOLDERROR(AXYZ001)) .
/*
```

`M05L04-APPFIX` applies the fix and then checks `UA00004`, which is expected to be reported as superseded:

`labs/m05/jcl/M05L04-APPFIX.jcl` - member `APPFIX` - verified: no

```jcl
//M05L04A  JOB (ACCT),'SMPE M05 L04A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REC IS A CHECK RUN: UA00004 IS NOW SUPERSEDED BY UA00030.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00030) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00030) .
  LIST MAC(XYZMAC3) .
  LIST SYSMODS .
/*
//REC      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK .
/*
```

For a SYSMOD that is already applied, an ERROR hold can appear later through new HOLDDATA. That case is `REPORT ERRSYSMODS` (see The REPORT ERROR SYSMODS command).

---

## Resolving system holds

A SYSTEM hold means you must do something on the system before or after the SYSMOD (an IPL, a dynamic change, an exit to install, a data set to allocate). SMP/E cannot do it. It makes you acknowledge it by bypassing the hold, which then turns the hold into a warning message that stays in the output as a record.

Sequence in M05-L03 for `UA00003` (SYSTEM hold `ACTION`):

1. Read the hold text in the `CHECK` output. The lab's text is only a placeholder, so decide what the "action" is: for example, note the time and record that no action is needed.
2. Do the action.
3. Apply with `BYPASS(HOLDSYSTEM(ACTION))`.

`M05L03-APPUA3` applies `UA00003` after its requisite `UA00002` is in:

`labs/m05/jcl/M05L03-APPUA3.jcl` - member `APPUA3` - verified: no

```jcl
//M05L03B  JOB (ACCT),'SMPE M05 L03B',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RUN AFTER THE SYSTEM HOLD ACTION IS DONE (SEE M05-L03).
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00003) CHECK
    BYPASS(HOLDSYSTEM(ACTION)) .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00003)
    BYPASS(HOLDSYSTEM(ACTION)) .
  LIST SRC(XYZSRC1) .
  LIST SYSMODS .
/*
```

The USER hold on `UA00002` works the same way. `M05L03-APPUA2` applies it with `BYPASS(HOLDUSER(CHGCTL1))`:

`labs/m05/jcl/M05L03-APPUA2.jcl` - member `APPUA2` - verified: no

```jcl
//M05L03A  JOB (ACCT),'SMPE M05 L03A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* THE REAL APPLY RUNS ONLY IF THE CHECK ENDED WITH RC 4 OR LOWER.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002) CHECK
    BYPASS(HOLDUSER(CHGCTL1)) .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002)
    BYPASS(HOLDUSER(CHGCTL1)) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
```

Both bypasses name the reason ID. A bypass without a list would bypass every hold of that category for every selected SYSMOD, which hides unrelated holds. The Commands book allows narrowing further by SYSMOD, as in `BYPASS(HOLDSYSTEM(ACTION(UA00003)))`.

After an IPL-type action, SMP/E has no way to verify that you did it. The record of the decision is yours.

---

## The RELEASE MCS statement

`++RELEASE(sysmod_id)` removes a hold from the global zone. It is valid only in SMPHOLD data, and its operands are:

| Operand | Meaning |
|---|---|
| `ERROR`, `FIXCAT`, `SYSTEM` or `USER` | The hold category (required) |
| `REASON(id)` | The reason ID of the hold (required) |
| `FMID(fmid)` | The function (required) |
| `DATE(yyddd)` | Optional date |

It removes the hold unconditionally. The Commands text recommends `BYPASS` for most cases, because a release removes the hold for all zones that use the global zone, and without a trace at APPLY time. It does not affect a `++HOLD` coded inside the SYSMOD.

The lab uses a new USER hold on `UA00038` and then releases it:

`labs/m05/mcs/HOLDM05.mcs` - member `HOLDM05` - verified: no

```text
++HOLD(UA00038) FMID(HXYZ110) USER REASON(CHGCTL2)
   DATE(26346) COMMENT(CHANGE CONTROL APPROVAL FOR UA00038) .
```

`labs/m05/mcs/HOLDM05R.mcs` - member `HOLDM05R` - verified: no

```text
++RELEASE(UA00038) FMID(HXYZ110) USER REASON(CHGCTL2) DATE(26346) .
```

`M05L05-CHK38` checks `UA00038` (expected: refused for the USER hold `CHGCTL2`). `M05L05-RCVHREL` receives `HOLDM05R`. `M05L05-APP38` checks again (expected: no hold) and applies. The release has no `COMMENT` operand because that operand is not confirmed for `++RELEASE`.

`labs/m05/jcl/M05L05-RCVHREL.jcl` - member `RCVHREL` - verified: no

```jcl
//M05L05R  JOB (ACCT),'SMPE M05 L05R',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RECEIVE THE ++RELEASE FOR THE USER HOLD ON UA00038.
//REL      EXEC SMPPROC
//SMP.SMPPTFIN DD DUMMY
//SMP.SMPHOLD  DD DISP=SHR,DSN=SMPE.LAB.HOLDDATA(HOLDM05R)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE HOLDDATA .
  LIST HOLDDATA .
/*
```

Use `++RELEASE` only when the hold itself was wrong or was received by mistake (a USER hold from a test, say). To get past a valid hold, use `BYPASS`.

---

## Maintenance exposure

Maintenance exposure is the risk that comes from the service level of your system: too little service leaves you with known problems that others have already fixed, too much untested service leaves you open to new ones. This section is a working definition for the course. The IBM text for the term was not confirmed for this article, and it is listed in `unverified_topics`.

The controls in SMP/E that limit exposure:

| Exposure | Control |
|---|---|
| Installing service with a known problem | ERROR holds, `REPORT ERRSYSMODS` |
| Installing service that needs a manual action | SYSTEM holds |
| Installing service the site has not approved | USER holds, `SOURCEID` selection |
| Installing service that would reverse a fix | Regression detection in APPLY CHECK |
| Installing service that cannot be backed out | Apply before accept; `RESTORE` while applied |

Process rules for the labs:

- Apply first, accept only after testing.
- Select by `SOURCEID(LABM05)` or by `SELECT`, never everything received.
- Check HOLDDATA before and after each receive.
- Record every bypass with a reason and a date.

Treat the table as a checklist, not as SMP/E behavior.

---

## The REPORT ERROR SYSMODS command

The command is `REPORT ERRSYSMODS`. The curriculum wording "REPORT ERROR SYSMODS" is not the command name.

It reports installed SYSMODs that have unresolved error holds, so it answers "did a problem show up for something I already installed". In the global zone it reports received SYSMODs with error holds instead. The facts from the Commands book:

- `ZONES(zone,...)` is required.
- Optional operands include `BEGINDATE`, `ENDDATE`, `FORFMID` and `NOPUNCH`.
- It lists SYSMODs that resolve each hold and writes `APPLY` and `ACCEPT` commands for them to `SMPPUNCH` (unless `NOPUNCH`).
- A SYSMOD is reported only if no installed SYSMOD matches or supersedes the reason ID.

Lab sequence (M05-L07): `UA00002` is applied and has no error hold. `M05L07-RCVHLDE` receives `HOLDM05E`, a new ERROR hold `AXYZ002` on the applied `UA00002`:

`labs/m05/mcs/HOLDM05E.mcs` - member `HOLDM05E` - verified: no

```text
++HOLD(UA00002) FMID(HXYZ110) ERROR REASON(AXYZ002)
   DATE(26346) COMMENT(XYZMAC1 PTF2 LINE WRONG - FIXED BY UA00032) .
```

`M05L07-ERRRPT` runs the report:

`labs/m05/jcl/M05L07-ERRRPT.jcl` - member `ERRRPT` - verified: no

```jcl
//M05L07E  JOB (ACCT),'SMPE M05 L07E',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. RUN BEFORE AND AFTER UA00032 IS APPLIED (M05-L08).
//* SAVE SMPRPT AND SMPOUT OF BOTH RUNS FOR SMPEHOLD.
//RPT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REPORT ERRSYSMODS ZONES(TGT1) .
/*
```

Expected: `UA00002` is listed with reason `AXYZ002`, and no resolving SYSMOD is shown as installed. `UA00032` (`SUP(AXYZ002)`) is the resolver; if you receive it before running the report, it is expected to be listed and the punched `APPLY` command to name it. Run the report again after M05-L08 and expect `UA00002` not to be listed.

Save the report to `labs/expected/M05L07-ERRRPT.txt` and check the punched commands before using them.

---

## Sysmod regression

A regression is the loss of a change that an earlier SYSMOD made. It happens when a SYSMOD replaces an element with a version that was built without the change in an earlier SYSMOD. The SMP/E concept in this course: SMP/E compares the SYSMOD against the service level of what is installed, and warns when installing it would take the element back below a level already installed. `APPLY CHECK` is the tool to see it before installing.

The lab case (M05-L08). `UA00002` changed `XYZMAC1` and added a `PTF2` line. `UA00031` has `PRE(UA00001)` only and replaces `XYZMAC1` without that line:

`labs/m05/mcs/UA00031.mcs` - member `UA00031` - verified: no

```text
++PTF(UA00031) .
++VER(Z038) FMID(HXYZ110) PRE(UA00001) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC1 &P1
&NAME    DC    CL8'&P1'
&NAME.2  DC    CL8'PTF1'
&NAME.4  DC    CL8'PTF31'
         MEND
```

Installing it would drop the `UA00002` change. `M05L08-REGCHK` checks both `UA00031` and its correction `UA00032`:

`labs/m05/jcl/M05L08-REGCHK.jcl` - member `REGCHK` - verified: no

```jcl
//M05L08C  JOB (ACCT),'SMPE M05 L08C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. REG1 IS EXPECTED TO REPORT A REGRESSION.
//REG1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00031) CHECK .
/*
//REG2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) CHECK .
/*
```

Expected: the check for `UA00031` reports that `UA00002` would regress (record the message ID); the check for `UA00032` does not. `UA00032` names `PRE(UA00002)` and `SUP(UA00031,AXYZ002)`, so it replaces the element with a version that has all the lines, and it carries the fix for the error hold `AXYZ002` from M05-L07.

```mermaid
flowchart LR
    A["XYZMAC1 at UA00002: PTF1, PTF2"] --> B["UA00031: PTF1, PTF31, no PTF2"]
    A --> C["UA00032: PTF1, PTF2, PTF32"]
    B -.->|"APPLY CHECK warns"| X["regression of UA00002"]
    C --> OK["no regression"]
```

The exact rules SMP/E uses to decide a regression (which fields, which entries) were not confirmed. `UA00031` is built so that the case is obvious, and a real regression report must be read, not predicted. Module 6 does not depend on this.

---

## Sysmod construction rules

Rules for building a SYSMOD so it does not cause a regression or a relationship problem. These are the rules the lab packages follow, from the Reference text on `PRE` and on updates plus practice; the IBM text for the section was not confirmed.

1. Name `PRE` for every SYSMOD that changed an element this one replaces, so SMP/E installs them in order.
2. A replacement contains every earlier change that should survive. `UA00032` has all of the `UA00002` lines.
3. An update names `PRE` for the last SYSMOD that replaced or updated the element (`UA00033` names `UA00032`).
4. A SYSMOD that fixes another names it on `SUP` and, if there is a hold, the reason ID on `SUP` as well.
5. `NPRE` and `DELETE` only on functions.
6. One purpose per SYSMOD. A fix and a feature in the same PTF cannot be backed out separately.
7. Use the `FMID` of the function the element belongs to, not the function of the SYSMOD that last changed it.
8. Put sequence numbers in columns 73 to 80 of any element that later updates will name by line. `UA00032` does.

A SYSMOD that violates rule 1 or 2 is the usual source of a regression. A SYSMOD that violates rule 3 fails when you apply an update to the wrong base. Rule 8 is a lab convention; the Reference was not found to require it.

---

## Managing regression

Steps to follow, in the order the lab uses:

1. Check before you apply. `APPLY SELECT(...) CHECK` for the whole set of SYSMODs.
2. Read the regression messages. Record the SYSMOD that would regress and the SYSMOD that would do it.
3. Look for a SYSMOD that supersedes both. Search the received PTFs and the HOLDDATA (`LIST SYSMODS` in the global zone; `REPORT ERRSYSMODS`).
4. Apply the superseding SYSMOD (here `UA00032`), with `PRE` for the one that would regress. Do not apply the one that regresses.
5. Recheck the service level: `LIST MAC(XYZMAC1)` shows the new `RMID`.
6. If no superseding SYSMOD exists, do not bypass. Hold the SYSMOD (a USER hold) and ask the vendor.

M05-L08 applies `UA00032` after the check:

`labs/m05/jcl/M05L08-APP32.jcl` - member `APP32` - verified: no

```jcl
//M05L08A  JOB (ACCT),'SMPE M05 L08A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00032 IS APPLIED, NEVER UA00031.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
```

After it, `UA00031` stays received and is superseded by `UA00032`. M05-L11 rejects it so it cannot be applied by mistake.

If you must bypass a regression, SMP/E has a bypass for it; which operand and what it hides were not confirmed. No lab uses it, and no bypass should remain in an unattended job.

---

## Restore processing

`RESTORE` backs out SYSMODs that are applied in the target zone and not yet accepted. Module 4 covered the refusal for accepted SYSMODs; this module does the successful restore.

How it works: SMP/E takes the elements the SYSMOD changed and re-creates them in the target libraries from the distribution libraries, then updates the target zone entries (the SYSMOD goes back to received status). So the distribution libraries must hold the level you are going back to. That is why M05-L01 accepts `UA00001` if it is not accepted, and why the labs do not accept `UA00002` and the Module 5 PTFs.

```mermaid
flowchart LR
    T["Target libraries and TGT1 with SYSMOD applied"] --> R["RESTORE SELECT(sysmod)"]
    D["Distribution libraries and DLB1: previous level"] --> R
    R --> T2["Elements rebuilt at the previous level, SYSMOD back to received"]
```

Rules from the Commands book (listed in the next sections): not applied or already accepted SYSMODs are refused; related SYSMODs left out of the selection are refused unless you add `GROUP`; and some function conditions are refused. `RESTORE` is not the rollback of the lab: `M05L01-RESTOR5` is, because it restores the whole environment.

Whether a restore of `UA00002` works when `UA00001` is applied but not accepted is unverified, which is why `ACCUA1` exists.

---

## Concatenating macro libraries for assemblies

Module 4 explains the `SYSLIB` concatenation of `DLB1` (`MACLIB`, `MODGEN`, `AXYZMAC`) and Module 3 the one in `TGT1`. This module adds nothing to the concatenation but depends on it. When a `++MAC` or `++MACUPD` changes `XYZMAC1`, SMP/E reassembles any module whose `ASSEM` or `SYSLIB` records say it uses the macro. Without the concatenated macro libraries, such an assembly would fail.

For `RESTORE` the target macro library is rebuilt from the distribution macro library `AXYZMAC`, so a missing or wrong concatenation in `DLB1` causes the same failure there. Check the `SYSLIB` DDDEF (7 DDDEFs added in Module 4) before the restore labs by running `M05L01-STATE5`.

Module 4's open question about the ACCEPT `SYSLIB` order stays open. If an assembly fails in a Module 5 lab, look at the order first.

---

## The RESTORE command

Operands of `RESTORE` used in this module (Commands book):

| Operand | Effect | Lab |
|---|---|---|
| `SELECT(id,...)` | The SYSMODs to restore | all |
| `CHECK` | Dry run | M05-L11 |
| `GROUP` | Adds the applied SYSMODs that depend on the selection | M05-L11 |
| `BYPASS(ID, XZIFREQ)` | Bypass specific checks. Not used. | none |
| `COMPRESS`, `RC`, `RETRY`, `XZGROUP` | Other operands. Not used. | none |

Refusals the Commands book lists:

- a SYSMOD that is not applied in the target zone, or is accepted in the related distribution zone;
- a SYSMOD whose related SYSMODs are applied and left out (without `GROUP`);
- some functions (`++VER DELETE`, `++DELETE`) under certain conditions;
- requisite conditions in the set-to zone, which cannot be bypassed.

`M05L11-RSTCK33` has three check steps. `RST1` is `UA00032`, which `UA00033` needs, so it is expected to report `UA00033`. `RST2` is `UA00033` alone, expected clean. `RST3` is `UA00032` with `GROUP`, expected to add `UA00033`:

`labs/m05/jcl/M05L11-RSTCK33.jcl` - member `RSTCK33` - verified: no

```jcl
//M05L11C  JOB (ACCT),'SMPE M05 L11C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. RST1 IS EXPECTED TO REPORT THE DEPENDENT UA00033.
//RST1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00032) CHECK .
/*
//RST2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00033) CHECK .
/*
//RST3     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00032) GROUP CHECK .
/*
```

`M05L11-RSTAPP` restores `UA00033` after a check, so only that SYSMOD is restored. `M05L11-RSTACC` shows the refusal for an accepted one (see Module 4, M04-L04):

`labs/m05/jcl/M05L11-RSTACC.jcl` - member `RSTACC` - verified: no

```jcl
//M05L11A  JOB (ACCT),'SMPE M05 L11A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00020 WAS ACCEPTED IN M04-L06. EXPECT RESTORE TO BE REFUSED.
//* COMPARE WITH M04L04-RSTCHK (M04-L04).
//RST      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00020) CHECK .
/*
```

---

## Sysmod relationships and restore

Relationships limit what you can restore. A SYSMOD that another applied SYSMOD needs, through `PRE` or `REQ`, cannot be restored on its own: SMP/E would leave the dependent in an invalid state. Either restore the dependents too (with `GROUP`, in dependency order) or restore only the leaves.

| Case | Result | Where |
|---|---|---|
| Restore `UA00033` (nothing needs it) | Allowed | M05-L11 `RST2` |
| Restore `UA00032` (`UA00033` needs it) | Refused alone, allowed with `GROUP` | M05-L11 `RST1`, `RST3` |
| Restore `UA00020` | Refused: accepted | M05-L11 `RSTACC` |

For `NPRE`, restoring `UA00036` makes `UA00037` installable again, and the `CHECK` of `UA00037` after that is expected to be clean. The lab leaves `UA00036` applied.

A superseded SYSMOD cannot be restored if nothing was installed in its name. `UA00004` was never applied, so `RESTORE SELECT(UA00004)` is not applicable.

Whether SMP/E restores a SYSMOD whose predecessor is applied and not accepted (`UA00002` over `UA00001`) is unverified.

---

## Reject processing

`REJECT` discards received SYSMODs from the global zone and the `SMPPTS`. It is how you get rid of SYSMODs you should not install: superseded ones, wrong ones, ones the vendor withdrew. It does not touch the target or distribution libraries.

Facts from the Commands book:

- By default SMP/E refuses to reject SYSMODs that are applied or accepted. `BYPASS(APPLYCHECK)` and `BYPASS(ACCEPTCHECK)` allow it.
- `PURGE` removes SYSMODs and their related entries for a function with no installed SYSMOD (mass mode).
- `HOLDDATA` rejects hold data. `SOURCEID` selects by source.

State in the lab: `UA00031` is received and never applied, so it can be rejected. `UA00032` is applied, so `REJECT CHECK` is expected to refuse it. Record the message IDs; the refusal of applied SYSMODs is inferred, not confirmed.

The `REJECT` of a SYSMOD that has a hold also removes the hold data for it from the global zone (verify in your output).

An applied SYSMOD is backed out by `RESTORE` first and then rejected, if you want to discard it.

---

## The REJECT command

Operands used in this module:

| Operand | Effect | Lab |
|---|---|---|
| `SELECT(id,...)` | The SYSMODs to reject | M05-L11 |
| `CHECK` | Dry run | M05-L11 |
| `BYPASS(APPLYCHECK)`, `BYPASS(ACCEPTCHECK)` | Allows rejection of applied or accepted SYSMODs. Not used. | none |
| `PURGE`, `HOLDDATA`, `SOURCEID`, `EXCLUDE`, `EXCLUDEZONE`, `FORFMID`, `COMPRESS` | Other operands. Not used. | none |

`M05L11-REJ31` has three steps: `REJECT SELECT(UA00032) CHECK` (applied, refused), then `REJECT SELECT(UA00031) CHECK`, then `REJECT SELECT(UA00031)`. It runs the real reject only if the checks ended with return code 4 or lower:

`labs/m05/jcl/M05L11-REJ31.jcl` - member `REJ31` - verified: no

```jcl
//M05L11J  JOB (ACCT),'SMPE M05 L11J',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RJ1: UA00032 IS APPLIED, SO REJECT IS EXPECTED TO REFUSE IT.
//* RJ2: CHECK FOR UA00031, RECEIVED ONLY. RJ3: THE REAL REJECT.
//RJ1      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00032) CHECK .
/*
//RJ2      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00031) CHECK .
/*
//RJ3      EXEC SMPPROC,COND=(4,LT,RJ2.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00031) .
  LIST SYSMODS .
/*
```

Never run `REJECT` without `SELECT` in this environment. Mass mode would select every received SYSMOD that matches its defaults, and the labs keep `UA00004`, `UA00011` and `UA00012` on purpose.

`SMPPTS` space is reclaimed by `COMPRESS` or by the `SMPPTS` compress job from Module 2, if you used one.

---

## Hands-on labs

### M05-L01: Back up the environment and confirm the entry state

Goal: back up the Module 5 environment, confirm the entry state with `LIST`, and accept `UA00001` if it is not accepted.

Prerequisites: M04-L06 and M02-L03 complete. `SMPE.LAB.JCL` holds the Module 5 jobs; upload every `.jcl` file of `labs/m05/jcl` as a member with the name after the hyphen.

Steps:

1. Run `M05L01-BACKUP5`. It copies the CSI, `SMPPTS`, `SMPSCDS`, the four target libraries (`SXYZMAC`, `SXYZSRC`, `SXYZLOAD`, `SXYZDATA`) and the distribution libraries to `SMPE.LAB.*.BKUP5`.
2. Run `M05L01-STATE5`. It only lists.
3. Compare the lists with the entry-state table in Module goals. Record any difference before you go on.
4. If `UA00001` is applied in `TGT1` and not accepted in `DLB1`, run `M05L01-ACCUA1`. It checks first and accepts only if the check ends with return code 4 or lower. Then run `M05L01-BACKUP5` again, because ACCEPT cannot be undone.

`M05L01-BACKUP5`:

`labs/m05/jcl/M05L01-BACKUP5.jcl` - member `BACKUP5` - verified: no

```jcl
//M05L01B  JOB (ACCT),'SMPE M05 BKUP',CLASS=A,MSGCLASS=H
//* BACK UP THE CSI AND EVERY LIBRARY THAT MODULE 5 CHANGES: SMPPTS,
//* SMPSCDS, THE FOUR TARGET LIBRARIES AND THE FOUR DISTRIBUTION
//* LIBRARIES. THIS IS THE ROLLBACK FOR EVERY MODULE 5 LAB THAT RUNS A
//* REAL APPLY, ACCEPT, RESTORE OR REJECT. EACH RUN REPLACES THE
//* PREVIOUS BACKUP (SUFFIX .BKUP5). DO NOT USE THE MODULE 3 OR 4
//* BACKUPS FOR MODULE 5: THEY ARE OLDER THAN THE CURRENT STATE.
//* REPLACE &VOL, OR REMOVE VOL=SER IF STORAGE IS SMS-MANAGED.
//DELOLD   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI.BKUP5
  DELETE SMPE.LAB.SMPPTS.BKUP5
  DELETE SMPE.LAB.SMPSCDS.BKUP5
  DELETE SMPE.LAB.SXYZMAC.BKUP5
  DELETE SMPE.LAB.SXYZSRC.BKUP5
  DELETE SMPE.LAB.SXYZLOAD.BKUP5
  DELETE SMPE.LAB.SXYZDATA.BKUP5
  DELETE SMPE.LAB.AXYZMAC.BKUP5
  DELETE SMPE.LAB.AXYZSRC.BKUP5
  DELETE SMPE.LAB.AXYZMOD.BKUP5
  DELETE SMPE.LAB.AXYZDATA.BKUP5
  SET MAXCC = 0
/*
//BKCSI    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI
//OUT      DD DSN=SMPE.LAB.CSI.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5)),
//            RECFM=VB,LRECL=256,BLKSIZE=0
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//BKPTS    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS
//OUT      DD DSN=SMPE.LAB.SMPPTS.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(10,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKSCDS   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS
//OUT      DD DSN=SMPE.LAB.SMPSCDS.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKTMAC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC
//OUT      DD DSN=SMPE.LAB.SXYZMAC.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKTSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC
//OUT      DD DSN=SMPE.LAB.SXYZSRC.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKTLOAD  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD
//OUT      DD DSN=SMPE.LAB.SXYZLOAD.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKTDATA  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA
//OUT      DD DSN=SMPE.LAB.SXYZDATA.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKDMAC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC
//OUT      DD DSN=SMPE.LAB.AXYZMAC.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKDSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC
//OUT      DD DSN=SMPE.LAB.AXYZSRC.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKDMOD   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//OUT      DD DSN=SMPE.LAB.AXYZMOD.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKDDATA  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA
//OUT      DD DSN=SMPE.LAB.AXYZDATA.BKUP5,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

`M05L01-STATE5`:

`labs/m05/jcl/M05L01-STATE5.jcl` - member `STATE5` - verified: no

```jcl
//M05L01S  JOB (ACCT),'SMPE M05 L01',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. NO UPDATE IS MADE. CONFIRM THE ENTRY STATE FROM THE LISTS.
//GLB      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST SYSMODS .
  LIST HOLDDATA .
/*
//TGT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LIST SYSMODS .
  LIST MAC(XYZMAC1) .
  LIST SRC(XYZSRC1) .
/*
//DLB      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  LIST SYSMODS .
  LIST MAC(XYZMAC1) .
  LIST SRC(XYZSRC1) .
/*
```

`M05L01-ACCUA1`:

`labs/m05/jcl/M05L01-ACCUA1.jcl` - member `ACCUA1` - verified: no

```jcl
//M05L01A  JOB (ACCT),'SMPE M05 L01A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RUN ONLY IF M05L01-STATE5 SHOWS UA00001 APPLIED BUT NOT ACCEPTED.
//* RUN M05L01-BACKUP5 FIRST AND AGAIN AFTERWARD: ACCEPT IS FINAL.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00001) CHECK .
/*
//ACC      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00001) .
  LIST MAC(XYZMAC1) .
/*
```

`M05L01-RESTOR5`:

`labs/m05/jcl/M05L01-RESTOR5.jcl` - member `RESTOR5` - verified: no

```jcl
//M05L01R  JOB (ACCT),'SMPE M05 RSTR',CLASS=A,MSGCLASS=H
//* RESTORE THE STATE SAVED BY M05L01-BACKUP5: DELETE THE CSI AND THE
//* LIBRARIES, RECREATE THEM, AND LOAD THE BACKUP COPIES.
//* THIS IS THE ROLLBACK FOR MODULE 5. IT RETURNS THE GLOBAL, TARGET
//* AND DISTRIBUTION ZONES, SMPPTS, SMPSCDS AND ALL EIGHT LIBRARIES TO
//* THE MOMENT OF THE BACKUP. DO NOT USE M03L01-RESTORE OR
//* M04L01-RESTOR4: THEY WOULD LOAD AN OLD CSI AGAINST NEWER LIBRARIES.
//* NO SMP/E JOB MAY BE RUNNING. REPLACE &VOL.
//DELALL   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI CLUSTER
  DELETE SMPE.LAB.SMPPTS
  DELETE SMPE.LAB.SMPSCDS
  DELETE SMPE.LAB.SXYZMAC
  DELETE SMPE.LAB.SXYZSRC
  DELETE SMPE.LAB.SXYZLOAD
  DELETE SMPE.LAB.SXYZDATA
  DELETE SMPE.LAB.AXYZMAC
  DELETE SMPE.LAB.AXYZSRC
  DELETE SMPE.LAB.AXYZMOD
  DELETE SMPE.LAB.AXYZDATA
  SET MAXCC = 0
/*
//DEFCSI   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DEFINE CLUSTER (NAME(SMPE.LAB.CSI) -
         FREESPACE(10 5) -
         KEYS(24 0) -
         RECORDSIZE(24 143) -
         SHAREOPTIONS(2 3) -
         UNIQUE -
         VOLUMES(&VOL)) -
         DATA (NAME(SMPE.LAB.CSI.DATA) -
         CONTROLINTERVALSIZE(4096) -
         CYLINDERS(10 5)) -
         INDEX (NAME(SMPE.LAB.CSI.INDEX) -
         CONTROLINTERVALSIZE(4096))
/*
//LDCSI    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI.BKUP5
//OUT      DD DISP=SHR,DSN=SMPE.LAB.CSI
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//RSPTS    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS.BKUP5
//OUT      DD DSN=SMPE.LAB.SMPPTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSSCDS   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS.BKUP5
//OUT      DD DSN=SMPE.LAB.SMPSCDS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSTMAC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC.BKUP5
//OUT      DD DSN=SMPE.LAB.SXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZMAC.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSTSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC.BKUP5
//OUT      DD DSN=SMPE.LAB.SXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZSRC.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSTLOAD  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD.BKUP5
//OUT      DD DSN=SMPE.LAB.SXYZLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZLOAD.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSTDATA  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA.BKUP5
//OUT      DD DSN=SMPE.LAB.SXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATA.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSDMAC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC.BKUP5
//OUT      DD DSN=SMPE.LAB.AXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSDSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC.BKUP5
//OUT      DD DSN=SMPE.LAB.AXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSDMOD   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD.BKUP5
//OUT      DD DSN=SMPE.LAB.AXYZMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSDDATA  EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA.BKUP5
//OUT      DD DSN=SMPE.LAB.AXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA.BKUP5,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

Expected result: The backup ends with return code 0. `STATE5` ends with return code 0 and shows the entry state. `RESTOR5` is not run in this lab; it is shown because it is the rollback of every later lab. Its header says not to use the Module 3 and Module 4 restore jobs.

Verification: Save the `STATE5` output to `labs/expected/M05L01-STATE5.txt`. Check that `UA00002`, `UA00003` and `UA00004` are received or applied as the table says, and that `UA00011` and `UA00012` are received.

Troubleshooting: If a data set in the backup job is missing, a Module 3 or Module 4 allocation was not completed. If `UA00002` is already applied, M01-L03 went further than the table assumes; read the lists and adjust the later labs. If `ACCUA1` is refused, read the message and do not bypass.

Rollback: Not applicable except for `ACCUA1`: its rollback is `RESTOR5` from the backup taken before it.

### M05-L02: Receive the Module 5 SYSMODs and holds

Goal: receive the Module 5 SYSMODs and holds, and read what SMP/E recorded.

Prerequisites: M05-L01 complete.

Steps:

1. Run `M05L01-BACKUP5` again.
2. Upload the nine `UA000xx.mcs` files `UA00030` to `UA00038` to `SMPE.LAB.SMPPTFIN` with the same member names, and `HOLDM05.mcs` to `SMPE.LAB.HOLDDATA(HOLDM05)`. Keep the `HOLDM05E` and `HOLDM05R` files for later labs.
3. Run `M05L02-RCVM05`. Every RECEIVE has `SELECT`.
4. Run `M05L02-LISTM05` and read the relationships and the hold of each SYSMOD.

`M05L02-RCVM05`:

`labs/m05/jcl/M05L02-RCVM05.jcl` - member `RCVM05` - verified: no

```jcl
//M05L02R  JOB (ACCT),'SMPE M05 L02',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UPLOAD THE NINE PACKAGES TO SMPE.LAB.SMPPTFIN AND HOLDM05 TO
//* SMPE.LAB.HOLDDATA FIRST. EVERY RECEIVE USES SELECT.
//RCV      EXEC SMPPROC
//SMP.SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00030)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00031)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00032)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00033)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00034)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00035)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00036)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00037)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00038)
//SMP.SMPHOLD  DD DUMMY
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SYSMODS SELECT(UA00030,UA00031,UA00032,UA00033,UA00034,
          UA00035,UA00036,UA00037,UA00038) SOURCEID(LABM05) .
/*
//HLD      EXEC SMPPROC
//SMP.SMPPTFIN DD DUMMY
//SMP.SMPHOLD  DD DISP=SHR,DSN=SMPE.LAB.HOLDDATA(HOLDM05)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE HOLDDATA .
/*
```

`M05L02-LISTM05`:

`labs/m05/jcl/M05L02-LISTM05.jcl` - member `LISTM05` - verified: no

```jcl
//M05L02L  JOB (ACCT),'SMPE M05 L02L',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. RECEIVED SYSMODS ARE LISTED WITH THEIR RELATIONSHIPS.
//LST      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST SYSMODS .
  LIST HOLDDATA .
/*
```

Expected result: Nine SYSMODs received with source ID `LABM05`. `UA00038` shows a USER hold with reason `CHGCTL2`. The relationships on `LIST SYSMODS` agree with the table under Product maintenance sysmods. RECEIVE does not check `PRE`, `REQ` or `NPRE`, so no relationship error is expected.

Verification: Save the receive and list output to `labs/expected/M05L02-RCVM05.txt` and `labs/expected/M05L02-LISTM05.txt`. Run `SMPEHOLD` on the list output.

Troubleshooting: If a SYSMOD is not found, check the member name in `SMPPTFIN` and the `++PTF` ID in the first record. If RECEIVE selects more than nine, a `SELECT` was lost: stop and use the rollback.

Rollback: `M05L01-RESTOR5`.

### M05-L03: Resolve the USER and SYSTEM holds

Goal: resolve a USER hold and a SYSTEM hold with `BYPASS`, after checking them.

Prerequisites: M05-L02 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L03-HLDCHK`. All three steps are checks.
3. Read each step. `CHK1` reports the USER hold on `UA00002`. `CHK2` reports that `UA00003` needs `UA00002` and has the SYSTEM hold. `CHK3` bypasses the user hold.
4. Run `M05L03-APPUA2`. Decide for the lab what the change-control reason `CHGCTL1` means and record that you did.
5. Do the action for the SYSTEM hold `ACTION` (the lab text needs no action; record that) and run `M05L03-APPUA3`.

`M05L03-HLDCHK`:

`labs/m05/jcl/M05L03-HLDCHK.jcl` - member `HLDCHK` - verified: no

```jcl
//M05L03C  JOB (ACCT),'SMPE M05 L03C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* ALL THREE STEPS ARE CHECK RUNS. NOTHING IS UPDATED.
//* CHK1: USER HOLD. CHK2: REQUISITE AND SYSTEM HOLD. CHK3: BYPASS.
//CHK1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002) CHECK .
/*
//CHK2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00003) CHECK .
/*
//CHK3     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002) CHECK
    BYPASS(HOLDUSER(CHGCTL1)) .
/*
```

`M05L03-APPUA2`:

`labs/m05/jcl/M05L03-APPUA2.jcl` - member `APPUA2` - verified: no

```jcl
//M05L03A  JOB (ACCT),'SMPE M05 L03A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* THE REAL APPLY RUNS ONLY IF THE CHECK ENDED WITH RC 4 OR LOWER.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002) CHECK
    BYPASS(HOLDUSER(CHGCTL1)) .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00002)
    BYPASS(HOLDUSER(CHGCTL1)) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
```

`M05L03-APPUA3`:

`labs/m05/jcl/M05L03-APPUA3.jcl` - member `APPUA3` - verified: no

```jcl
//M05L03B  JOB (ACCT),'SMPE M05 L03B',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RUN AFTER THE SYSTEM HOLD ACTION IS DONE (SEE M05-L03).
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00003) CHECK
    BYPASS(HOLDSYSTEM(ACTION)) .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00003)
    BYPASS(HOLDSYSTEM(ACTION)) .
  LIST SRC(XYZSRC1) .
  LIST SYSMODS .
/*
```

Expected result: Checks end with the holds reported and the third check with no hold error. `APPUA2` and `APPUA3` end with return code 0 or a return code the hold bypass turns into a warning. `UA00002` and `UA00003` are applied in `TGT1`. The bypassed holds remain in the output as warnings.

Verification: Run `M05L01-STATE5`. Save the outputs to `labs/expected/M05L03-HLDCHK.txt`, `M05L03-APPUA2.txt`, `M05L03-APPUA3.txt`.

Troubleshooting: If `APPUA3` is refused for the requisite, `APPUA2` did not complete. If a hold is not bypassed, the reason ID in `BYPASS` does not match the hold: copy it from the check output. Never code `BYPASS` without a reason list.

Rollback: `M05L01-RESTOR5`.

### M05-L04: Resolve the ERROR hold with a fixing PTF

Goal: resolve the ERROR hold on `UA00004` by installing a fix that supersedes it.

Prerequisites: M05-L03 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L04-ERRCHK`. It checks `UA00004`, and then checks it with `BYPASS(HOLDERROR(AXYZ001))`. The bypassed form is for reading only; do not run it for real.
3. Run `M05L04-APPFIX`. It applies `UA00030` after a check, then checks `UA00004`.
4. Read the second check: `UA00004` is expected to be reported as superseded.

`M05L04-ERRCHK`:

`labs/m05/jcl/M05L04-ERRCHK.jcl` - member `ERRCHK` - verified: no

```jcl
//M05L04C  JOB (ACCT),'SMPE M05 L04C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. CHK2 SHOWS THE BYPASS METHOD AND IS NEVER RUN
//* FOR REAL IN THIS MODULE: THE FIXING PTF IS THE METHOD USED.
//CHK1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK .
/*
//CHK2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK
    BYPASS(HOLDERROR(AXYZ001)) .
/*
```

`M05L04-APPFIX`:

`labs/m05/jcl/M05L04-APPFIX.jcl` - member `APPFIX` - verified: no

```jcl
//M05L04A  JOB (ACCT),'SMPE M05 L04A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REC IS A CHECK RUN: UA00004 IS NOW SUPERSEDED BY UA00030.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00030) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00030) .
  LIST MAC(XYZMAC3) .
  LIST SYSMODS .
/*
//REC      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00004) CHECK .
/*
```

Expected result: `ERRCHK`: the first check reports the ERROR hold; the second reports it as a warning. `UA00030` is applied and `XYZMAC3` is installed in `TGT1`. `UA00004` stays received and is not installed. Whether SMP/E treats `AXYZ001` as resolved because of `SUP(AXYZ001)` is shown by the first check of `UA00004` after the fix.

Verification: Save the outputs to `labs/expected/M05L04-ERRCHK.txt` and `labs/expected/M05L04-APPFIX.txt`. Run `M05L01-STATE5`.

Troubleshooting: If `UA00030` is refused for `PRE(UA00002)`, M05-L03 did not complete. If the hold on `UA00004` is still reported as unresolved after the fix, record it: the `SUP(UA00004,AXYZ001)` form is unverified (see Unverified details).

Rollback: `M05L01-RESTOR5`.

### M05-L05: Release a USER hold with ++RELEASE

Goal: remove a USER hold with `++RELEASE` and apply the released SYSMOD.

Prerequisites: M05-L02 complete (M05-L04 is not required; the order here follows the lab list).

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L05-CHK38`. Expect the refusal for the USER hold `CHGCTL2`.
3. Upload `HOLDM05R.mcs` to `SMPE.LAB.HOLDDATA(HOLDM05R)` and run `M05L05-RCVHREL`.
4. Run `M05L05-APP38`. It checks without a bypass and applies.

`M05L05-CHK38`:

`labs/m05/jcl/M05L05-CHK38.jcl` - member `CHK38` - verified: no

```jcl
//M05L05C  JOB (ACCT),'SMPE M05 L05C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK ONLY. EXPECT A USER HOLD (CHGCTL2) TO REFUSE UA00038.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00038) CHECK .
/*
```

`M05L05-RCVHREL`:

`labs/m05/jcl/M05L05-RCVHREL.jcl` - member `RCVHREL` - verified: no

```jcl
//M05L05R  JOB (ACCT),'SMPE M05 L05R',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RECEIVE THE ++RELEASE FOR THE USER HOLD ON UA00038.
//REL      EXEC SMPPROC
//SMP.SMPPTFIN DD DUMMY
//SMP.SMPHOLD  DD DISP=SHR,DSN=SMPE.LAB.HOLDDATA(HOLDM05R)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE HOLDDATA .
  LIST HOLDDATA .
/*
```

`M05L05-APP38`:

`labs/m05/jcl/M05L05-APP38.jcl` - member `APP38` - verified: no

```jcl
//M05L05A  JOB (ACCT),'SMPE M05 L05A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* NO BYPASS: THE ++RELEASE HAS REMOVED THE HOLD.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00038) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00038) .
  LIST SYSMODS .
/*
```

Expected result: `CHK38` is refused for the hold. After the release the check has no hold, and `UA00038` is applied with `XYZMAC8` installed in `TGT1`. The hold entry for `UA00038` is gone from the global zone.

Verification: Run `LIST HOLDDATA` in the global zone (`M05L01-STATE5`) and confirm. Save the outputs to `labs/expected/M05L05-<job>.txt`.

Troubleshooting: If the hold remains, the `FMID`, category or reason in `HOLDM05R` does not match `HOLDM05`. If `RCVHREL` rejects a statement, check the operands against the Commands book.

Rollback: `M05L01-RESTOR5`.

### M05-L06: Check prerequisite and requisite conditions

Goal: see how `PRE` and `REQ` refuse a SYSMOD and how `GROUP` repairs the selection.

Prerequisites: M05-L04 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L06-RELCHK`. Every step is a check.
3. For each step, record the SYSMODs SMP/E names as missing or as added, and the message IDs.
4. Run `SMPEPREQ` over the output.

`M05L06-RELCHK`:

`labs/m05/jcl/M05L06-RELCHK.jcl` - member `RELCHK` - verified: no

```jcl
//M05L06C  JOB (ACCT),'SMPE M05 L06C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* EVERY STEP IS A CHECK RUN. NOTHING IS UPDATED.
//* PRE1/REQ1 ARE EXPECTED TO REPORT MISSING CONDITIONS.
//PRE1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00033) CHECK .
/*
//PRE2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00033) GROUP CHECK .
/*
//REQ1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00034) CHECK .
/*
//REQ2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00034) GROUP CHECK .
/*
//REQ3     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00034,UA00035) CHECK .
/*
```

Expected result: `PRE1` (`UA00033` alone): refused, prerequisite `UA00032` not installed. `PRE2` (with `GROUP`): `UA00032` added. `REQ1` (`UA00034` alone): refused, requisite `UA00035` not installed. `REQ2`: `UA00035` added. `REQ3`: both selected, no `GROUP`, accepted. Nothing is updated.

Verification: Run `M05L01-STATE5` and confirm nothing changed. Save the output to `labs/expected/M05L06-RELCHK.txt`.

Troubleshooting: If `PRE1` is accepted, `UA00032` is already applied; check the order of the labs. If `GROUP` has no effect, it was coded without `SELECT`.

Rollback: None: no update was made. `RESTOR5` if anything unexpected changed.

### M05-L07: Run REPORT ERRSYSMODS

Goal: run `REPORT ERRSYSMODS` after an error hold arrives for an installed SYSMOD.

Prerequisites: M05-L03 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Upload `HOLDM05E.mcs` to `SMPE.LAB.HOLDDATA(HOLDM05E)` and run `M05L07-RCVHLDE`.
3. Run `M05L07-ERRRPT`.
4. Read `SMPRPT` and `SMPPUNCH`.

`M05L07-RCVHLDE`:

`labs/m05/jcl/M05L07-RCVHLDE.jcl` - member `RCVHLDE` - verified: no

```jcl
//M05L07R  JOB (ACCT),'SMPE M05 L07R',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* ADD AN ERROR HOLD (AXYZ002) AGAINST UA00002, ALREADY APPLIED.
//HLD      EXEC SMPPROC
//SMP.SMPPTFIN DD DUMMY
//SMP.SMPHOLD  DD DISP=SHR,DSN=SMPE.LAB.HOLDDATA(HOLDM05E)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE HOLDDATA .
  LIST HOLDDATA .
/*
```

`M05L07-ERRRPT`:

`labs/m05/jcl/M05L07-ERRRPT.jcl` - member `ERRRPT` - verified: no

```jcl
//M05L07E  JOB (ACCT),'SMPE M05 L07E',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. RUN BEFORE AND AFTER UA00032 IS APPLIED (M05-L08).
//* SAVE SMPRPT AND SMPOUT OF BOTH RUNS FOR SMPEHOLD.
//RPT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REPORT ERRSYSMODS ZONES(TGT1) .
/*
```

Expected result: `UA00002` (applied) is reported with reason `AXYZ002`. If `UA00032` is received (it is, from M05-L02), the report lists it as the resolver and `SMPPUNCH` holds an `APPLY` command for it. Do not run the punched command: M05-L08 checks first.

Verification: Save the report and the punched commands to `labs/expected/M05L07-ERRRPT.txt`. Compare the punched `APPLY` with `M05L08-APP32`.

Troubleshooting: If the report is empty, the hold was not received (read `LIST HOLDDATA`) or the `ZONES` operand is wrong. If `UA00002` is not listed, check that it is applied.

Rollback: `M05L01-RESTOR5`.

### M05-L08: Detect a regression and apply the fix

Goal: detect a regression with `APPLY CHECK` and apply the PTF that fixes it.

Prerequisites: M05-L07 and M05-L06 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L08-REGCHK`. Read the first check carefully: `UA00031` would remove the `PTF2` line that `UA00002` added.
3. Run `M05L08-APP32`. It checks `UA00032` and applies it.
4. Run `M05L07-ERRRPT` again.

`M05L08-REGCHK`:

`labs/m05/jcl/M05L08-REGCHK.jcl` - member `REGCHK` - verified: no

```jcl
//M05L08C  JOB (ACCT),'SMPE M05 L08C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. REG1 IS EXPECTED TO REPORT A REGRESSION.
//REG1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00031) CHECK .
/*
//REG2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) CHECK .
/*
```

`M05L08-APP32`:

`labs/m05/jcl/M05L08-APP32.jcl` - member `APP32` - verified: no

```jcl
//M05L08A  JOB (ACCT),'SMPE M05 L08A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00032 IS APPLIED, NEVER UA00031.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00032) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
```

Expected result: The first check reports a regression for `UA00031`; the second does not. `UA00032` is applied. `XYZMAC1` has `RMID` `UA00032` in `TGT1`. `UA00031` is not applied. The second run of the report no longer lists `UA00002`.

Verification: Save the outputs to `labs/expected/M05L08-REGCHK.txt` and `labs/expected/M05L08-APP32.txt`. `LIST MAC(XYZMAC1)`: the element contains lines `PTF1`, `PTF2`, `PTF32`.

Troubleshooting: If the check for `UA00031` is clean, SMP/E did not detect the regression or `UA00002` is not applied: record it, it is an unverified behavior. Do not apply `UA00031` to find out.

Rollback: `M05L01-RESTOR5`.

### M05-L09: Track the service level of XYZMAC1 and apply a ++MACUPD

Goal: track the service level of `XYZMAC1` and apply an update with `++MACUPD`.

Prerequisites: M05-L08 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L09-TRKMAC` and record `RMID` and `UMID`.
3. Run `M05L09-APP33`.
4. Run `M05L09-TRKMAC` again.

`M05L09-TRKMAC`:

`labs/m05/jcl/M05L09-TRKMAC.jcl` - member `TRKMAC` - verified: no

```jcl
//M05L09T  JOB (ACCT),'SMPE M05 L09T',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ-ONLY. RECORD FMID, RMID AND UMID OF XYZMAC1 IN BOTH ZONES.
//TGT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
//DLB      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  LIST MAC(XYZMAC1) .
/*
```

`M05L09-APP33`:

`labs/m05/jcl/M05L09-APP33.jcl` - member `APP33` - verified: no

```jcl
//M05L09A  JOB (ACCT),'SMPE M05 L09A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00033 UPDATES XYZMAC1 WITH ++MACUPD.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00033) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00033) .
  LIST MAC(XYZMAC1) .
/*
```

Expected result: Before: `RMID` `UA00032`, `UMID` empty. After: `RMID` `UA00032`, `UMID` contains `UA00033`. The element has the `PTF33` and `PTF33B` lines in the right place. `DLB1` is unchanged.

Verification: Save both listings to `labs/expected/M05L09-TRKMAC-before.txt` and `-after.txt`. Compare with the table under Tracking the service level of an element.

Troubleshooting: If the update fails with a sequence error, the sequence numbers in columns 73 to 80 of `UA00032` do not match the `./ CHANGE` statements of `UA00033`; this is unverified behavior, so record the message and fix by rebuilding the replacement. If `APPLY` refuses the update, `UA00032` is not applied.

Rollback: `M05L01-RESTOR5`.

### M05-L10: Apply a requisite pair and test a negative prerequisite

Goal: apply a requisite pair and test a negative prerequisite.

Prerequisites: M05-L09 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L10-APP3435`. `GROUP` adds `UA00035`.
3. Run `M05L10-APPN36`. It applies the function `UA00036`.
4. Run `M05L10-NPRE37`. It is a check only.

`M05L10-APP3435`:

`labs/m05/jcl/M05L10-APP3435.jcl` - member `APP3435` - verified: no

```jcl
//M05L10A  JOB (ACCT),'SMPE M05 L10A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* GROUP ADDS THE REQUISITE UA00035.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00034) GROUP CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00034) GROUP .
  LIST SYSMODS .
/*
```

`M05L10-APPN36`:

`labs/m05/jcl/M05L10-APPN36.jcl` - member `APPN36` - verified: no

```jcl
//M05L10B  JOB (ACCT),'SMPE M05 L10B',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00036 IS A FUNCTION. NPRE IS VALID ONLY IN FUNCTIONS.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00036) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00036) .
  LIST SYSMODS .
/*
```

`M05L10-NPRE37`:

`labs/m05/jcl/M05L10-NPRE37.jcl` - member `NPRE37` - verified: no

```jcl
//M05L10C  JOB (ACCT),'SMPE M05 L10C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK ONLY. EXPECT THE NPRE ON UA00036 TO REFUSE UA00037.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00037) CHECK .
/*
```

Expected result: `UA00034` and `UA00035` applied. `UA00036` applied with `XYZMAC5`. The check of `UA00037` is refused because of the negative prerequisite `UA00036`; `XYZMAC6` is not installed.

Verification: Save the outputs to `labs/expected/M05L10-<job>.txt` and run `LIST SYSMODS`.

Troubleshooting: If `UA00037` is not refused, check that `UA00036` is applied and that both functions name each other. If `UA00034` is refused alone, `GROUP` was lost.

Rollback: `M05L01-RESTOR5`.

### M05-L11: RESTORE applied SYSMODs and REJECT received ones

Goal: back out an applied SYSMOD with `RESTORE`, see the refusal for an accepted one, and reject a received one.

Prerequisites: M05-L10 complete.

Steps:

1. Run `M05L01-BACKUP5`.
2. Run `M05L11-RSTCK33`. All steps are checks.
3. Run `M05L11-RSTAPP`. It restores `UA00033` and lists `XYZMAC1`.
4. Run `M05L11-RSTACC`. It is expected to be refused (`UA00020` is accepted; see M04-L04).
5. Run `M05L11-REJ31`. It checks `UA00032` (refused) and `UA00031`, and rejects `UA00031` if the checks end with return code 4 or lower.

`M05L11-RSTCK33`:

`labs/m05/jcl/M05L11-RSTCK33.jcl` - member `RSTCK33` - verified: no

```jcl
//M05L11C  JOB (ACCT),'SMPE M05 L11C',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUNS ONLY. RST1 IS EXPECTED TO REPORT THE DEPENDENT UA00033.
//RST1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00032) CHECK .
/*
//RST2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00033) CHECK .
/*
//RST3     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00032) GROUP CHECK .
/*
```

`M05L11-RSTAPP`:

`labs/m05/jcl/M05L11-RSTAPP.jcl` - member `RSTAPP` - verified: no

```jcl
//M05L11R  JOB (ACCT),'SMPE M05 L11R',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00033 IS APPLIED AND NOT ACCEPTED, SO RESTORE CAN REMOVE IT.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00033) CHECK .
/*
//RST      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00033) .
  LIST MAC(XYZMAC1) .
  LIST SYSMODS .
/*
```

`M05L11-RSTACC`:

`labs/m05/jcl/M05L11-RSTACC.jcl` - member `RSTACC` - verified: no

```jcl
//M05L11A  JOB (ACCT),'SMPE M05 L11A',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* UA00020 WAS ACCEPTED IN M04-L06. EXPECT RESTORE TO BE REFUSED.
//* COMPARE WITH M04L04-RSTCHK (M04-L04).
//RST      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00020) CHECK .
/*
```

`M05L11-REJ31`:

`labs/m05/jcl/M05L11-REJ31.jcl` - member `REJ31` - verified: no

```jcl
//M05L11J  JOB (ACCT),'SMPE M05 L11J',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RJ1: UA00032 IS APPLIED, SO REJECT IS EXPECTED TO REFUSE IT.
//* RJ2: CHECK FOR UA00031, RECEIVED ONLY. RJ3: THE REAL REJECT.
//RJ1      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00032) CHECK .
/*
//RJ2      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00031) CHECK .
/*
//RJ3      EXEC SMPPROC,COND=(4,LT,RJ2.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REJECT SELECT(UA00031) .
  LIST SYSMODS .
/*
```

Expected result: `RST1` names `UA00033`; `RST2` is clean; `RST3` adds `UA00033`. After `RSTAPP`, `UA00033` is received again and `XYZMAC1` has `RMID` `UA00032`, `UMID` empty, as before M05-L09. `RSTACC` is refused because the SYSMOD is accepted. `UA00031` is rejected and no longer listed in the global zone. Exit state for Module 5: `UA00002`, `UA00003`, `UA00030`, `UA00032`, `UA00034`, `UA00035`, `UA00036`, `UA00038` applied; `UA00033` received; `UA00004` and `UA00037` received; `UA00031` rejected; nothing new accepted.

Verification: Run `M05L01-STATE5`. Save the outputs to `labs/expected/M05L11-<job>.txt`.

Troubleshooting: If `RST2` is refused, something applied needs `UA00033`; read the message. If `RSTAPP` fails to rebuild `XYZMAC1`, the distribution copy is not at the level `UA00032` replaced; run `LIST MAC(XYZMAC1)` in `DLB1`. If `REJ31` rejects `UA00032`, stop: the check did not work as expected.

Rollback: `M05L01-RESTOR5`. Restore also deletes nothing from `SMPPTS`.

---

## Review questions

1. What does `RECEIVE` check about `PRE`, `REQ` and `NPRE`, and which commands enforce them?
2. Why is `NPRE` coded in functions in this module and not in PTFs?
3. `UA00033` names `PRE(UA00032)`. Why not `PRE(UA00002)`?
4. Name three ways to resolve an ERROR hold. Which one leaves a record in the zone?
5. When is `++RELEASE` the right choice and when is `BYPASS`?
6. What does `GROUP` add, and what does `GROUPEXTEND` add on top?
7. `REPORT ERRSYSMODS` lists `UA00002`. What does that tell you, and what do you do next?
8. What happens to `RMID` and `UMID` of `XYZMAC1` when a replacement follows an update?
9. Why must `UA00001` be accepted before the `RESTORE` labs?
10. Why can `UA00032` not be restored while `UA00033` is applied?
11. Why can `UA00020` not be restored, and which Module 4 lab shows it?
12. Why do the Module 3 and Module 4 restore jobs not work as the Module 5 rollback?
13. What does `REJECT` do that `RESTORE` does not?
14. Why is `REJECT` without `SELECT` dangerous in this environment?

---

## Sources

- [SMP/E for z/OS Reference (SA23-2276), MCS statements: ++VER, ++MAC, ++MACUPD, ++SRC, ++SRCUPD, ++HOLD, ++RELEASE](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3rf01.pdf) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E for z/OS Reference, ++VER statement operands](https://www.ibm.com/support/knowledgecenter/en/SSLTBW_2.2.0/com.ibm.zos.v2r2.gim2000/mcsver.htm) - z/OS 2.2 (archived; recheck against current release)
- [SMP/E for z/OS Commands (SA23-2275), The APPLY command: GROUP, GROUPEXTEND, CHECK, BYPASS, REDO, error holds](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3cm01.pdf) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E for z/OS Commands, The REPORT ERRSYSMODS command and The RESTORE command](https://publibfi.dhe.ibm.com/epubs/pdf/gimcmd70.pdf) - z/OS 3.x PDF (edition not confirmed; recheck against current release)
- [SMP/E for z/OS Commands, The REJECT command (CHECK, BYPASS APPLYCHECK and ACCEPTCHECK)](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim1000/gim1145.htm) - z/OS 2.1 (archived; recheck against current release)
- [z/OS SMP/E User’s Guide (SA23-2277), maintenance chapters (read in part; see unverified topics)](https://www.ibm.com/docs/SSLTBW_3.2.0/pdf/gim3000_v3r2.pdf) - z/OS 3.2
