
# Module 4: ACCEPT Processing

## Module goals

After this module you can:

- Prepare the distribution zone `DLB1` and its DDDEF entries for an ACCEPT.
- Explain what ACCEPT updates, what it removes, and why it cannot be undone with RESTORE.
- Explain how the `SYSLIB` concatenation for ACCEPT differs from the one for APPLY.
- Accept a function and a PTF with ACCEPT CHECK followed by ACCEPT, and read the result in the distribution zone and the distribution libraries.
- Read an ACCEPT CHECK report that refuses a SYSMOD, and correct the cause.
- Accept a PTF together with its unaccepted prerequisite.
- Take and use the backup that is the only rollback for a lab ACCEPT.
- Find the same actions in the SMP/E dialogs.

Course objectives covered: the installation process, installing products and service, identifying and correcting installation problems, configuration and control options, interpreting output, and handling missing prerequisites.

Prerequisites: the environment from Modules 1 to 3. Conventions are unchanged: high-level qualifier `SMPE.LAB`, zones `GLOBAL`, `TGT1`, `DLB1`, SREL `Z038`, fictional product XYZ, FMID `HXYZ110`. Every code file is listed in `labs/manifest.json` with its verification status, printed under each file below. A file marked `verified: no` has not been run on z/OS.

State this module expects on entry:

| Item | State |
|---|---|
| `HXYZ110` | Installed in `TGT1` and `DLB1` (M01-L02). `DLB1` holds `XYZMAC1` and `XYZSRC1`. |
| `UA00001` | As left by M01-L03: accepted in `DLB1` if you completed step 3 there. Not needed here. |
| `JXYZ112` | Received with SOURCEID `LABM03` and applied in `TGT1` (M03-L03, M03-L04). Not in `DLB1`. |
| `UA00010` | Received and applied in `TGT1` (M03-L05). Not in `DLB1`. |
| `SMPE.LAB.XYZOBJ` | Holds member `XYZMOD1` (M03-L03). `JXYZ112` needs it through `TXLIB`. |
| `UA00002` to `UA00004` | Received (M02-L02, M02-L03). Reserved for the Module 5 holds exercises. |
| `UA00011`, `UA00012` | Received, never applied (M03-L07). |
| `HXYZ120`, `HXYZ121` | Depends on M03-L06: either rolled back, or `HXYZ121` is applied in `TGT1` and `HXYZ120` is deleted. This module neither accepts nor uses them. |
| `DLB1` DLIBZONE entry | `SREL` `Z038`, `RELATED` `TGT1`, `OPTIONS` `GLOBOPT` (M01-L01, M02-L01). |
| `DLB1` DDDEFs | `SMPLTS`, `AXYZMAC`, `AXYZSRC` (M01-L01) and the ten work-file DDDEFs (M02-L01): 13 in all. |

Rules for every lab in this module:

- Every ACCEPT uses `SELECT`. Never run a mass-mode ACCEPT (one without `SELECT`) here: it would select every eligible received PTF, including `UA00002` to `UA00004`, `UA00011` and `UA00012`.
- Never run a real ACCEPT with `BYPASS(APPLYCHECK)`. It is shown only on a `CHECK` run.
- `UA00002` to `UA00004` are reserved for Module 5. No lab here receives, applies, accepts or rejects them, and every lab leaves their global zone entries and holds as they were.
- New SYSMODs use the IDs `UA00020` and `UA00021` and the SOURCEID `LABM04`.
- Run `M04L01-BACKUP4` before every lab that runs a real ACCEPT. The backup is the only rollback.

Sections listed under `unverified_topics` in this article's front matter describe entry layouts, library orders and dialog behavior that were not confirmed against the SMP/E Reference or User's Guide. Treat them as a starting point and confirm with `LIST` output and the books. The ACCEPT command chapter was read in the z/OS 2.1 edition and the User's Guide in the z/OS 3.2 edition (see Sources); recheck the 2.1 and 2.2 pages against the current release.

Carry-overs from earlier modules:

- The `GLOBALZONE` entry created in M01-L01 carries `FMID(HXYZ110)`. Its effect is unconfirmed. ACCEPT does not depend on it in these labs, but the M03-L03 workaround (`BYPASS(FMID)` on RECEIVE) may have been used.
- `SMPEDDCK` and the other REXX utilities have not been run on z/OS.
- Several cited IBM pages are the z/OS 2.1 and 2.2 versions.

---

## Function installation methods

ACCEPT is the last step of the RECEIVE, APPLY, ACCEPT method. It installs the selected SYSMODs into the distribution libraries and records them in the distribution zone. The User's Guide describes the sequence for a function as: receive, run APPLY CHECK, run APPLY, test the result in the target libraries, run ACCEPT CHECK, run ACCEPT. The distribution libraries are what RESTORE later uses to rebuild target elements, so accept only SYSMODs you have tested.

| Method | Covered in |
|---|---|
| RECEIVE, APPLY, ACCEPT run by you with SMP/E commands | Modules 2 to 4; this module is the ACCEPT step |
| Apply and accept in one job, as in M01-L02 | This module explains why that removes your chance to test |
| Products delivered already installed or with generated jobs (ServerPac, CustomPac, CBPDO) | Module 7 |

```mermaid
flowchart LR
    R["RECEIVE: global zone, SMPPTS"] --> C["APPLY CHECK"]
    C --> A["APPLY: target libraries and TGT1"]
    A --> T{"Tested and stable?"}
    T -->|No| RS["RESTORE: rebuilds target from distribution"]
    T -->|Yes| AC["ACCEPT CHECK, then ACCEPT"]
    AC --> D["Distribution libraries and DLB1"]
    AC -.-> G["Global zone entries and SMPPTS text removed"]
    D -.-> N["No RESTORE for accepted SYSMODs"]
```

Why ACCEPT is the point of no return, as the User's Guide and the Basic Skills page state it:

- Once a SYSMOD is accepted you cannot RESTORE its elements to a previous level. The distribution libraries hold the level RESTORE would return to, and ACCEPT has just replaced it.
- When ACCEPT processing has completed there is no way it can be undone.
- ACCEPT deletes the global zone SYSMOD entries, the SMPPTS text and any SMPTLIB data sets of the accepted SYSMODs. The Basic Skills page says this cleanup can be skipped; the operand that does so was not confirmed for this article and no lab uses it.

The lab rollback is therefore not an SMP/E command. It is a copy of the CSI, `SMPPTS`, `SMPSCDS` and the four distribution libraries taken before the ACCEPT. Each run replaces the previous backup, so run it again before each lab that accepts something:

`labs/m04/jcl/M04L01-BACKUP4.jcl` - member `BACKUP4` - verified: no

```jcl
//M04L01B  JOB (ACCT),'SMPE M04 BKUP',CLASS=A,MSGCLASS=H
//* BACK UP THE CSI AND THE LIBRARIES THAT ACCEPT CHANGES.
//* RESTORE CANNOT BACK OUT AN ACCEPTED SYSMOD. THIS BACKUP IS THE
//* LAB ROLLBACK FOR EVERY MODULE 4 LAB THAT RUNS A REAL ACCEPT.
//* EACH RUN REPLACES THE PREVIOUS BACKUP (SUFFIX .BKUP4).
//* REPLACE &VOL, OR REMOVE VOL=SER IF STORAGE IS SMS-MANAGED.
//DELOLD   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI.BKUP4
  DELETE SMPE.LAB.SMPPTS.BKUP4
  DELETE SMPE.LAB.SMPSCDS.BKUP4
  DELETE SMPE.LAB.AXYZMAC.BKUP4
  DELETE SMPE.LAB.AXYZSRC.BKUP4
  DELETE SMPE.LAB.AXYZMOD.BKUP4
  DELETE SMPE.LAB.AXYZDATA.BKUP4
  SET MAXCC = 0
/*
//BKCSI    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI
//OUT      DD DSN=SMPE.LAB.CSI.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5)),
//            RECFM=VB,LRECL=256,BLKSIZE=0
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//BKPTS    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS
//OUT      DD DSN=SMPE.LAB.SMPPTS.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(10,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKSCDS   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS
//OUT      DD DSN=SMPE.LAB.SMPSCDS.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKMAC    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC
//OUT      DD DSN=SMPE.LAB.AXYZMAC.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKSRC    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC
//OUT      DD DSN=SMPE.LAB.AXYZSRC.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKMOD    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//OUT      DD DSN=SMPE.LAB.AXYZMOD.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//BKDATA   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA
//OUT      DD DSN=SMPE.LAB.AXYZDATA.BKUP4,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

The matching restore job deletes and recreates the CSI and the six libraries from that backup. It also returns the global zone, so a SYSMOD you accepted is back in RECEIVED status:

`labs/m04/jcl/M04L01-RESTOR4.jcl` - member `RESTOR4` - verified: no

```jcl
//M04L01R  JOB (ACCT),'SMPE M04 RSTR',CLASS=A,MSGCLASS=H
//* RESTORE THE STATE SAVED BY M04L01-BACKUP4: DELETE THE CSI AND THE
//* LIBRARIES, RECREATE THEM, AND LOAD THE BACKUP COPIES.
//* THIS IS THE ONLY WAY TO UNDO AN ACCEPT IN THE LABS.
//* NO SMP/E JOB MAY BE RUNNING. REPLACE &VOL.
//DELALL   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI CLUSTER
  DELETE SMPE.LAB.SMPPTS
  DELETE SMPE.LAB.SMPSCDS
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
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI.BKUP4
//OUT      DD DISP=SHR,DSN=SMPE.LAB.CSI
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//RSPTS    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS.BKUP4
//OUT      DD DSN=SMPE.LAB.SMPPTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSSCDS   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS.BKUP4
//OUT      DD DSN=SMPE.LAB.SMPSCDS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSMAC    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC.BKUP4
//OUT      DD DSN=SMPE.LAB.AXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSSRC    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC.BKUP4
//OUT      DD DSN=SMPE.LAB.AXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSMOD    EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD.BKUP4
//OUT      DD DSN=SMPE.LAB.AXYZMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//RSDATA   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA.BKUP4
//OUT      DD DSN=SMPE.LAB.AXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA.BKUP4,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

The target libraries are not in this backup because ACCEPT does not update them. `M03L01-BACKUP` and `M03L01-RESTORE` remain the Module 3 pair; they use the suffix `.BKUP`, and the Module 4 pair uses `.BKUP4`, so one does not overwrite the other.

---

## Distribution Zone definition entry

The distribution zone has one definition entry, `DLIBZONE`. It is the first entry SMP/E reads after `SET BDY(DLB1)`. The labs have used these subentries so far:

| Subentry | Meaning | Set in |
|---|---|---|
| `SREL` | System release the zone is for | M01-L01 |
| `RELATED` | The target zone built from the distribution libraries | M01-L01 |
| `OPTIONS` | The OPTIONS entry (in the global zone) that governs processing | M02-L01 |
| `ACCJCLIN` | Save inline JCLIN in the distribution zone when a SYSMOD is accepted | this module |

`ACCJCLIN` is the ACCEPT-specific subentry. The Commands book says that setting it tells SMP/E to save inline JCLIN in the distribution zone, and that ACCEPT processes inline JCLIN only if it is set. If it was not set when the distribution libraries were first built, it should not be set until the next build. Once a product is installed with it set, it should stay set so later service updates its JCLIN. Inline JCLIN is not processed for superseded or deleted SYSMODs, and the `NOJCLIN` operand on ACCEPT skips it for all selected SYSMODs or for a list.

`HXYZ110` carries no JCLIN, so `DLB1` did not need `ACCJCLIN` in M01-L02. `JXYZ112` carries a `++JCLIN` section, so this module sets it before the function is accepted.

```mermaid
flowchart TD
    D["DLIBZONE entry DLB1"] -->|RELATED| T["TARGETZONE TGT1"]
    D -->|OPTIONS| O["OPTIONS entry GLOBOPT"]
    D -->|ACCJCLIN| J["Inline JCLIN processed at ACCEPT"]
    D --- SM["SYSMOD entries"]
    D --- EL["MAC SRC MOD DATA entries"]
    D --- AS["ASSEM and DLIB entries from JCLIN"]
    D --- DD["DDDEF entries"]
    G["GLOBALZONE ZONEINDEX"] -->|"CSI and type DLIB"| D
```

The global zone locates the distribution zone through `ZONEINDEX`, as for the target zone. The Reference lists further `DLIBZONE` subentries. They were not confirmed for this article; read the Reference and your own `LIST DLIBZONE` output.

---

## DZONE entry example

Add `ACCJCLIN` to the existing entry. `ADD` on an entry that exists adds the subentry, the same way M02-L01 added `OPTIONS` to the three zone entries:

`labs/m04/uclin/M04L01-DZONE.smpcntl` - member `DZONE` - verified: no

```text
  SET BDY(DLB1) .
  UCLIN .
  ADD DLIBZONE(DLB1) ACCJCLIN .
  ENDUCL .
```

The command is part of M04-L01 and runs together with the DDDEFs in the next section. Display the entry afterwards:

`labs/m04/jcl/M04L01-LISTDZ.jcl` - member `LISTDZ` - verified: no

```jcl
//M04L01L  JOB (ACCT),'SMPE M04 L01',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//LIST     EXEC SMPPROC
//SMP.SMPCNTL DD *
  SET BDY(DLB1) .
  LIST DLIBZONE .
  LIST DDDEF .
  LIST DDDEF(SYSLIB) .
/*
```

Read `SREL` (`Z038`), `RELATED` (`TGT1`), `OPTIONS` (`GLOBOPT`) and `ACCJCLIN`. Record any other subentry you see. Save the output to `labs/expected/M04L01-LISTDZ.txt`; this article does not reproduce it because the layout was not captured on a live system.

---

## Distribution Zone DDDEF entries

ACCEPT runs against the distribution zone. As in APPLY, SMP/E looks for a DD statement in the job first and for a DDDEF in the zone only if there is none. The Commands book lists the data sets ACCEPT can need:

- The distribution library, the link library and the text library for the elements being installed.
- `SMPCNTL`, `SMPCSI`, `SMPLOG`, `SMPOUT`, `SMPPTS`, `SMPSCDS`, `SMPSTS` and `SYSPRINT`.
- `SMPWRK1` to `SMPWRK4`, `SMPWRK6` and `SYSUT1` to `SYSUT4`.
- Optional: `SMPHRPT` (HOLD reports), `SMPJHOME` (Java home, needed for JARUPD elements), `SMPWKDIR` (work directory, `/tmp` if absent) and `SMPPARM` (needed only when exit routines are defined in `GIMEXITS`).

For the zone itself, if there is no DD statement SMP/E allocates it from the `ZONEINDEX` data in the `GLOBALZONE` entry. A zone index is always required.

For the lab, the distribution zone needs:

| DDDEF | Data set | Why ACCEPT needs it | Defined in |
|---|---|---|---|
| `AXYZMAC`, `AXYZSRC` | Distribution macro and source libraries | ACCEPT writes macros and source there | M01-L01 |
| `AXYZMOD` | Distribution module library | `DISTLIB` of `XYZMOD1` | this module |
| `AXYZDATA` | Distribution data library | `DISTLIB` of `XYZPARM` | this module |
| `SMPSCDS`, `SMPSTS` | SMP/E data sets | Listed for ACCEPT in the Commands book | this module |
| `SMPLTS` | SMP/E data set | Already in `DLB1`; not in the ACCEPT list | M01-L01 |
| `MACLIB`, `MODGEN` | System macro libraries | Named by the `SYSLIB` concatenation for assemblies | this module |
| `SYSLIB` | Concatenation | Assembler macro library (next sections) | this module |
| `SMPWRK1` to `SMPWRK4`, `SMPWRK6`, `SYSUT1` to `SYSUT4` | Work data sets | All commands | M02-L01 |

`SMPPTS` and `SMPLOG` have their DDDEFs in the global zone (M01-L01). The lab relies on that, as M01-L02 and the RECEIVE and APPLY jobs did. If ACCEPT reports `SMPPTS` unallocated, add a DDDEF to `DLB1` and record that you did.

The text library for `JXYZ112` arrives through a DD statement, not a DDDEF: `//SMP.XYZOBJ DD` for `TXLIB(XYZOBJ)`, as in Module 3. A missing DDDEF names the ddname in the message. M04-L02 provokes a missing DD.

`SMPEDDCK` reads a saved `LIST DDDEF` listing and reports which of the names ACCEPT needs are present:

`rexx/SMPEDDCK.rexx` - member `SMPEDDCK` - verified: no

```rexx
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
```

It matches names as whole words anywhere in the listing, so a name seen only inside the `SYSLIB` `CONCAT` list counts as present. It is untested on z/OS; the `LIST` output and the check in M04-L01 are the authority.

---

## Distribution Zone DDDEF entry example

The DDDEFs added to `DLB1`:

`labs/m04/uclin/M04L01-DZDDDEF.smpcntl` - member `DZDDDEF` - verified: no

```text
  SET BDY(DLB1) .
  UCLIN .
  ADD DDDEF(AXYZMOD)  DA(SMPE.LAB.AXYZMOD)  SHR .
  ADD DDDEF(AXYZDATA) DA(SMPE.LAB.AXYZDATA) SHR .
  ADD DDDEF(SMPSCDS)  DA(SMPE.LAB.SMPSCDS)  SHR .
  ADD DDDEF(SMPSTS)   DA(SMPE.LAB.SMPSTS)   SHR .
  ADD DDDEF(MACLIB)   DA(SYS1.MACLIB)       SHR .
  ADD DDDEF(MODGEN)   DA(SYS1.MODGEN)       SHR .
  ADD DDDEF(SYSLIB)   CONCAT(MACLIB,MODGEN,AXYZMAC) .
  ENDUCL .
```

Run both UCLIN members in one job, with the same pattern as M03-L01:

`labs/m04/jcl/M04L01-DZRUN.jcl` - member `DZRUN` - verified: no

```jcl
//M04L01Z  JOB (ACCT),'SMPE M04 L01',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//DZDDDEF  EXEC SMPPROC
//SMP.SMPCNTL DD DISP=SHR,DSN=SMPE.LAB.SMPCNTL(DZONE)
//            DD DISP=SHR,DSN=SMPE.LAB.SMPCNTL(DZDDDEF)
```

`MACLIB` and `MODGEN` use the standard system data set names. Change them if your site names them differently. If a DDDEF already exists SMP/E rejects the `ADD`; use `REP` for that entry. The `SYSLIB` entry is a concatenation: every name in its `CONCAT` list must already be a DDDEF in `DLB1`, so `MACLIB`, `MODGEN` and `AXYZMAC` come first in the member. The rules for `CONCAT` are in Module 3 (SYSLIB DDDEF example) and are not repeated here.

Seven DDDEFs are added. With the three from M01 and the ten work-file DDDEFs from M02 the zone then holds 20.

---

## ACCEPT processing

ACCEPT selects received SYSMODs that are applied and installs them into the distribution libraries. Element text comes from `SMPTLIB` (relative files), `SMPPTS` (inline text) or an indirect library (`TXLIB`, `LKLIB`), depending on the packaging, as for APPLY.

The Commands book lists the SYSMOD installation steps, in order:

| Step | What SMP/E does |
|---|---|
| 1 | Determines the order in which the SYSMODs are processed |
| 2 | Performs delete processing for SYSMODs whose `++VER` carries `DELETE` |
| 3 | Moves the specified elements, and deletes or renames LMOD entries if appropriate |
| 4 | Processes inline JCLIN, but only if `ACCJCLIN` is set in the `DLIBZONE` entry |
| 5 | Calls the system utilities to install the selected elements |
| 6 | Updates the applicable distribution zone entries |
| 7 | Produces the summary reports |

The Basic Skills page describes the same work as: update the distribution zone entries, rebuild or create the distribution library elements, verify the target zone entries against the library contents, and remove obsolete or expired information. Before step 1, SMP/E selects only SYSMODs that are applied unless you bypass that check, and it checks that each element is at the correct level.

The reports ACCEPT writes are the SYSMOD Status Report, the Element Summary Report, the Causer SYSMOD Summary Report and the File Allocation Report. Read them in `SMPOUT` and `SMPRPT`; the return code alone does not show which SYSMODs were skipped.

How ACCEPT differs from APPLY:

| Point | APPLY | ACCEPT |
|---|---|---|
| Zone updated | `TGT1` | `DLB1` |
| Libraries updated | Target libraries | Distribution libraries |
| Inline JCLIN | Always processed (unless `NOJCLIN`) | Only with `ACCJCLIN` in the `DLIBZONE` entry |
| Save control data set | BACKUP entries written to `SMPSCDS` | None needed: nothing can be restored |
| Global zone | SYSMOD entry marked applied | SYSMOD entry, `SMPPTS` text and SMPTLIBs removed |
| Undo | `RESTORE` | Restore from your own backup only |

```mermaid
flowchart TD
    S["SYSMODs selected"] --> C{"Applied, requisites met, no holds?"}
    C -->|No| X["Not accepted, message in SMPOUT"]
    C -->|Yes| D["Delete processing for ++VER DELETE"]
    D --> M["MOVE, delete or rename LMOD"]
    M --> Q{"ACCJCLIN set?"}
    Q -->|Yes| J["Inline JCLIN into DLB1"]
    Q -->|No| E
    J --> E["Install elements with the system utilities"]
    E --> Z[("Update DLB1 entries")]
    Z --> R["Reports"]
    Z -.-> G[("Remove global zone entries and SMPPTS text")]
```

`CHECK` runs the same selection and tests for errors without updating the distribution libraries or the distribution zone. ACCEPT CHECK is the only safe preview; use it every time.

---

## Concatenating macro libraries for assemblies

When SMP/E assembles a module during ACCEPT, `SYSLIB` is a concatenation of macro libraries, as in APPLY. Module 3 gives the APPLY and RESTORE order (`SMPMTS`, `MACLIB`, `MODGEN`, target macro libraries, distribution macro libraries) and the data set rules: partitioned, `RECFM=FB`, `LRECL=80`, a block size that is a multiple of 80, on direct access storage. Those rules apply here too and are not repeated.

The ACCEPT-specific points:

- The Reference page for the `SYSLIB` data set gives an order for APPLY and RESTORE only and refers to the User's Guide for ACCEPT. The User's Guide shows the APPLY and ACCEPT concatenations as different figures in its sample cataloged procedure, and its text says they should point to different libraries. This article could not read that ACCEPT figure.
- Module 3 states that the ACCEPT concatenation omits `SMPMTS` and the target macro libraries. The lab therefore builds `MACLIB`, `MODGEN` and the distribution macro library `AXYZMAC`, in that order.
- The distribution zone has its own `SYSLIB` DDDEF. Defining `SYSLIB` only in `TGT1` does not provide one for `DLB1`.

```mermaid
flowchart LR
    subgraph AP["APPLY and RESTORE in TGT1"]
    A1["SMPMTS"] --> A2["MACLIB"] --> A3["MODGEN"] --> A4["Target macro libraries"] --> A5["Distribution macro libraries"]
    end
    subgraph AC["ACCEPT in DLB1, as built by this module"]
    C1["MACLIB"] --> C2["MODGEN"] --> C3["AXYZMAC"]
    end
```

The entry is the last line of the UCLIN member shown under Distribution Zone DDDEF entry example:

```
ADD DDDEF(SYSLIB) CONCAT(MACLIB,MODGEN,AXYZMAC) .
```

No lab here reassembles anything at ACCEPT: the module text of `JXYZ112` is object text from `TXLIB`, and `ASM` and `SYSLIB` are only used when SMP/E has to assemble source. The `ASSEM` operand on ACCEPT makes SMP/E assemble the source of a module for which the SYSMOD supplies both source and object. Confirm the order against the User's Guide before you rely on it for a real product.

---

## The ACCEPT command

Operands used in this module and the ones next to them in the Commands book:

```
ACCEPT [SELECT(sysmod,...)] [EXCLUDE(sysmod,...)] [PTFS] [APARS]
       [FUNCTIONS] [USERMODS] [FORFMID(fmid,...)] [SOURCEID(id,...)]
       [GROUP | GROUPEXTEND] [BYPASS(...)] [CHECK] ... .
```

| Operand | Meaning |
|---|---|
| `SELECT` | Accept the named SYSMODs. A function whose `++VER` carries `DELETE` must be named here. `REDO` is needed to name a SYSMOD that is already accepted. |
| `EXCLUDE` | SYSMODs that must not be accepted, even if `GROUP` or `GROUPEXTEND` would include them |
| `PTFS`, `APARS`, `FUNCTIONS`, `USERMODS` | Select all eligible SYSMODs of the type. `PTFS` is the default type in mass mode. `FUNCTIONS` does not include a function that carries `DELETE`. |
| `FORFMID` | Limit selection to SYSMODs for the FMIDs |
| `SOURCEID`, `EXSRCID` | Include or exclude by SOURCEID; `*` and `%` wildcards work and matching ignores case |
| `GROUP` | Include requisite SYSMODs that are not yet accepted. Mutually exclusive with `GROUPEXTEND`. |
| `GROUPEXTEND` | As `GROUP`, and for a requisite that is held, unavailable or accepted in error include a superseding SYSMOD. `NOAPARS` and `NOUSERMODS` exclude those types. |
| `BYPASS` | Skip a check: `APPLYCHECK`, `HOLDCLASS`, `HOLDERROR`, `HOLDFIXCAT`, `HOLDSYSTEM`, `HOLDUSER`, `ID`, `PRE`, `REQ`, `IFREQ`, `XZIFREQ` |
| `CHECK` | Tests for errors and reports without updating the libraries |
| `COMPRESS` | `ALL` or a ddname list; compresses libraries that ACCEPT updates. Ignored with `CHECK`. |
| `ASSEM` | Assemble source in place of object when the SYSMOD has both |
| `REDO` | Reaccept a SYSMOD named on `SELECT` that is already accepted. Requires `SELECT`. |
| `REUSE` | Reuse objects assembled earlier in `SMPWRK3`. New maintenance received in between can leave the wrong objects in use. |
| `RETRY` | `YES` (default) retries after an out-of-space error when the OPTIONS entry has a `RETRYDDN` list |
| `FIXCAT` | Fix categories whose fix-category APARs must be resolved (Module 7) |
| `JCLINREPORT`, `NOJCLINREPORT`, `NOJCLIN` | Control the JCLIN report and inline JCLIN |
| `RC` | Maximum return codes for named commands. Must be the last operand. |

`BYPASS(APPLYCHECK)` is the operand that lets ACCEPT take a SYSMOD that was never applied. It is what makes a one-step accept possible and is why it must not appear on a real run in a course that tests in `TGT1` first. `BYPASS(PRE)`, `REQ` and `IFREQ` behave as they do for APPLY: they hide a condition without resolving it. Keep `CHECK` on until the report is clean.

`SET BDY` must name the distribution zone before the command. Accept `JXYZ112` as the User's Guide advises, with a CHECK run first. Both jobs need the `XYZOBJ` DD:

`labs/m04/jcl/M04L03-ACCFCHK.jcl` - member `ACCFCHK` - verified: no

```jcl
//M04L03C  JOB (ACCT),'SMPE M04 L03',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUN. NOTHING IS UPDATED.
//CHK      EXEC SMPPROC
//SMP.XYZOBJ   DD DISP=SHR,DSN=SMPE.LAB.XYZOBJ
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(JXYZ112) CHECK .
/*
```

Read the CHECK report: it reports a missing DDDEF or DD, an unmet requisite, a hold or an element-level error. Resolve those before the real run, then run the backup and the ACCEPT:

`labs/m04/jcl/M04L03-ACCFUNC.jcl` - member `ACCFUNC` - verified: no

```jcl
//M04L03A  JOB (ACCT),'SMPE M04 L03',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REAL ACCEPT. RUN M04L01-BACKUP4 FIRST AND READ THE CHECK REPORT.
//* ACCEPT CANNOT BE BACKED OUT WITH RESTORE.
//ACCEPT   EXEC SMPPROC
//SMP.XYZOBJ   DD DISP=SHR,DSN=SMPE.LAB.XYZOBJ
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(JXYZ112) .
  LIST SYSMODS .
/*
```

Common forms:

```
ACCEPT SELECT(UA00010) CHECK .
ACCEPT SELECT(UA00021) GROUP CHECK .
ACCEPT SELECT(UA00021) BYPASS(APPLYCHECK) CHECK .
```

The third form is for a CHECK run only. REJECT is related but is a global zone command: `BYPASS(ACCEPTCHECK)` lets REJECT take a SYSMOD that is accepted, and PURGE mode rejects SYSMODs accepted into a distribution zone. Neither puts library contents back.

---

## Distribution Zone SYSMOD entry example

After ACCEPT the distribution zone has a SYSMOD entry for each accepted SYSMOD, and the global zone entry is gone. Display both after M04-L03 and M04-L04:

`labs/m04/jcl/M04L05-LISTACC.jcl` - member `LISTACC` - verified: no

```jcl
//M04L05L  JOB (ACCT),'SMPE M04 L05',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST SYSMODS .
  SET BDY(TGT1) .
  LIST SYSMODS .
  SET BDY(DLB1) .
  LIST SYSMODS .
  LIST MOD .
  LIST MAC .
  LIST SRC .
  LIST DATA .
  LIST ASSEM .
  LIST DLIB .
/*
```

Read, for `JXYZ112` and `UA00010`:

- In the global zone: no SYSMOD entry. ACCEPT removed it. `UA00002` to `UA00004`, `UA00011` and `UA00012` are still listed.
- In `TGT1`: the entry from APPLY, unchanged in status.
- In `DLB1`: an entry with the SYSMOD ID and type and the elements it installed. The Reference documents an accept date and time subentry for the target and distribution zone SYSMOD entry; the subentry names were not confirmed for this article. Record the names you see in your own output.

Save the `LISTACC` output to `labs/expected/M04L05-LISTACC.txt`.

---

## Distribution Zone MAC and SRC element entries

After M04-L03 and M04-L04 the distribution zone holds MAC entries for `XYZMAC1` (from M01-L02) and `XYZMAC9`, and SRC entries for `XYZSRC1` and `XYZSRC2`. The entries are expected to carry the same subentries as in the target zone, with the distribution library as the main one:

| Subentry | Expected value in the lab |
|---|---|
| name | `XYZMAC9`, `XYZSRC2` |
| `DISTLIB` | `AXYZMAC`, `AXYZSRC` |
| `FMID` | `JXYZ112` |
| `RMID` | `XYZMAC9`: `JXYZ112` after M04-L03, `UA00010` after M04-L04. `XYZSRC2`: `JXYZ112`. |
| `LASTUPD` | The SYSMOD that last changed the entry |

The `SYSLIB` subentry of the distribution zone entries and the individual MAC and SRC subentry lists were not confirmed; compare with `LIST MAC` and `LIST SRC`. The library members tell the same story:

- After M04-L03, `SMPE.LAB.AXYZMAC(XYZMAC9)` is at the `JXYZ112` level: no `PTF10` line. `SXYZMAC(XYZMAC9)` still has it.
- After M04-L04, `AXYZMAC(XYZMAC9)` has the `PTF10` line and the two libraries match.
- `AXYZSRC(XYZSRC2)` appears after M04-L03.

This is the same contrast as M01-L03: the distribution copy lags the target copy until ACCEPT.

---

## Distribution Zone MOD and DATA element entries

The same ACCEPT creates the module and data entries in `DLB1`.

| Entry | Expected content |
|---|---|
| MOD `XYZMOD1` | `DISTLIB` `AXYZMOD`, `FMID` `JXYZ112` |
| DATA `XYZPARM` | `DISTLIB` `AXYZDATA`, `FMID` `JXYZ112`; `RMID` `JXYZ112` after M04-L03 and `UA00010` after M04-L04 |
| ASSEM `XYZMOD1` | The assembler input from the JCLIN, present only because `ACCJCLIN` was set |
| DLIB `AXYZDATA` | Present only because `ACCJCLIN` was set |

The DATA entry layout matches the Reference as summarized in Module 3 (`DISTLIB` is required; `FMID`, `RMID`). Which entries inline JCLIN creates in a distribution zone, and whether a distribution zone holds an LMOD entry for the link-edit step, were not confirmed for this article. Compare the `LIST ASSEM`, `LIST DLIB` and `LIST MOD` output and record the difference from `TGT1`.

`AXYZMOD` is expected to contain member `XYZMOD1`, copied from the `XYZOBJ` text library. `AXYZDATA` is expected to contain `XYZPARM`: `LEVEL=1.1.2` and `OPTION=BASE` after M04-L03, with `PTF=UA00010` after M04-L04, and `PTF=UA00021` after M04-L06.

If the entries show `LASTUPD` `JCLIN` for the ASSEM and DLIB entries and a SYSMOD ID for the elements, the inline JCLIN was processed. If there are no ASSEM or DLIB entries, check `ACCJCLIN` with `LIST DLIBZONE`.

---

## Sysmod installation via the SMP/E dialogs

Module 3 describes the dialog sequence for APPLY. ACCEPT uses the same path with the distribution zone selected: select the CSI and the zone `DLB1`, choose the SYSMOD management option for ACCEPT, name the SYSMODs, set the CHECK option, review the generated job and submit it. The panel names and option numbers vary by SMP/E level; verify them on your system.

```mermaid
flowchart TD
    Z["Select CSI and distribution zone DLB1"] --> M["SYSMOD management: ACCEPT"]
    M --> S["Name the SYSMODs, set CHECK"]
    S --> G["Generate the job"]
    G --> V["Review the ACCEPT command"]
    V --> J["Submit"]
    J --> R["Read the output"]
```

ACCEPT-specific points:

- The job the dialog generates does not include the `SMP.XYZOBJ` DD that `JXYZ112` needs. Add it to the generated job before you submit.
- Set the CHECK option first, view the generated job and compare it with `M04L03-ACCFCHK` or `M04L04-ACCPCHK`. Clear CHECK only after the report is clean.
- The dialog does not make ACCEPT reversible. Take the backup first.

How the dialog presents the ACCEPT options was not confirmed for this article. Record the menu path on your system in M04-L07.

---

## SMP/E dialogs - sysmod management options

The SYSMOD management options cover the commands from Modules 2 to 5. Module 3 has the full table; the rows that matter at this point:

| Task in the dialog | Batch command | Notes for this module |
|---|---|---|
| Apply | `APPLY` | Test in `TGT1` first |
| Accept | `ACCEPT` | Zone `DLB1`; use the CHECK option first |
| Restore | `RESTORE` | Works for applied SYSMODs only; refused after ACCEPT |
| Reject | `REJECT` | Global zone; does not put back library contents |
| Query SYSMODs, elements, DDDEFs | `LIST` | Use after ACCEPT to read `DLB1` |

Two things carry across levels:

- The dialog must know the CSI and the zone first, as `SET BDY` does in batch. An ACCEPT started with the target zone selected runs against the wrong zone.
- The dialog generates the job from your choices and shows it before it runs, so you can save it and rerun it as a batch member.

Dialog options for the operands that matter here (`GROUP`, `GROUPEXTEND`, `BYPASS`, `REDO`) were not confirmed. Compare the generated command with the table under The ACCEPT command.

---

## Hands-on labs

### M04-L01: Define the DLB1 zone entry and its DDDEFs

Goal: take the backup that is the rollback for this module, add `ACCJCLIN` to the `DLB1` zone entry, define the DDDEFs ACCEPT needs including the `SYSLIB` concatenation, and read the results.

Prerequisites: M03-L01, M02-L01 and M01-L02 complete.

Steps:

1. Run `M04L01-BACKUP4` (shown under Function installation methods). Replace `&VOL`.
2. Upload `M04L01-DZONE.smpcntl` to `SMPE.LAB.SMPCNTL` as member `DZONE` and `M04L01-DZDDDEF.smpcntl` as member `DZDDDEF`. Upload the `.jcl` files of this lab to `SMPE.LAB.JCL` and `SMPEDDCK.rexx` to `SMPE.LAB.EXEC(SMPEDDCK)`.
3. Run `M04L01-DZRUN` (shown under Distribution Zone DDDEF entry example).
4. Run `M04L01-LISTDZ` (shown under DZONE entry example).
5. Run `SMPEDDCK` against the saved `LIST DDDEF` output of step 4: `SMPEDDCK 'your.listdz.output' ACCEPT`.

Expected result: the backup and `DZRUN` end with return code 0. `LIST DLIBZONE` shows `SREL` `Z038`, `RELATED` `TGT1`, `OPTIONS` `GLOBOPT` and `ACCJCLIN`. The `DLB1` DDDEF listing holds 20 DDDEFs: the 3 from M01, the 10 work-file DDDEFs from M02 and the 7 added here, with `SYSLIB` as `MACLIB MODGEN AXYZMAC` in that order. `SMPEDDCK` should report every name found.

Verification: run `SMPESCAN` on the SMPOUT of `DZRUN` and `LISTDZ`. Save the `LISTDZ` output to `labs/expected/M04L01-LISTDZ.txt`.

Troubleshooting: a message that a DDDEF exists means use `REP` for that entry. A message that a name in `CONCAT` is not a DDDEF means a DDDEF listed before `SYSLIB` in the member is missing in `DLB1`. A backup step that fails because a data set exists means the first step of the job did not delete the old copy: check that step.

Rollback: nothing here touches the libraries, so run `M04L01-RESTOR4` (replace `&VOL`; no SMP/E job may be running). It restores the CSI from the backup of step 1, which removes `ACCJCLIN` and the DDDEFs.

### M04-L02: Read ACCEPT CHECK refusals

Goal: see two ways an ACCEPT CHECK refuses a SYSMOD, before any real ACCEPT.

Prerequisites: M04-L01 complete; `UA00010` and `JXYZ112` applied (M03-L05).

Steps:

1. Upload `M04L02-ACCCHK.jcl` to `SMPE.LAB.JCL(ACCCHK)`.
2. Run `M04L02-ACCCHK` (shown below).
3. Run `SMPESCAN` on the SMPOUT of each step. Record the highest return code, the message IDs and what each message says is wrong. Look each ID up in the SMP/E Messages, Codes, and Diagnosis book.

`M04L02-ACCCHK`:

`labs/m04/jcl/M04L02-ACCCHK.jcl` - member `ACCCHK` - verified: no

```jcl
//M04L02C  JOB (ACCT),'SMPE M04 L02',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* BOTH STEPS ARE CHECK RUNS THAT ARE EXPECTED TO BE REFUSED.
//* NOTHING IS UPDATED. DO NOT REMOVE CHECK.
//* CHK1: UA00010 NEEDS FUNCTION JXYZ112, NOT YET ACCEPTED INTO DLB1.
//CHK1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00010) CHECK .
/*
//* CHK2: JXYZ112 CARRIES A ++MOD WITH TXLIB(XYZOBJ). THE STEP HAS NO
//* SMP.XYZOBJ DD, SO THE TEXT LIBRARY IS NOT ALLOCATED.
//CHK2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(JXYZ112) CHECK .
/*
```

Expected result: both steps are CHECK runs and change nothing. `CHK1`: SMP/E refuses `UA00010` because the function it belongs to, `JXYZ112`, is not accepted in `DLB1` and is not in the same run. `CHK2`: `JXYZ112` needs the `XYZOBJ` text library and the step has no `SMP.XYZOBJ` DD, so a refusal that names the text library is expected. Whether ACCEPT CHECK catches the missing DD, or only the real run would, was not confirmed: record which you see. If `CHK2` ends clean, do not run a real ACCEPT without the DD.

Verification: after the job, `LIST SYSMODS` in `DLB1` shows neither `JXYZ112` nor `UA00010`. Capture the output in `labs/expected/M04L02-ACCCHK.txt`.

Troubleshooting: if `CHK1` reports a different problem, check that `UA00010` is applied in `TGT1` (M03-L05) and still received in the global zone.

Rollback: none needed, nothing was updated. Run `M04L01-RESTOR4` only if `LIST` shows a change.

### M04-L03: ACCEPT CHECK and ACCEPT a function

Goal: accept `JXYZ112` into `DLB1` and the distribution libraries, and see what ACCEPT changes and removes.

Prerequisites: M04-L02 complete; `SMPE.LAB.XYZOBJ(XYZMOD1)` exists (M03-L03).

Steps:

1. Run `M04L01-BACKUP4` again. This is the rollback point for this lab.
2. Upload the `.jcl` files of this lab to `SMPE.LAB.JCL`.
3. Run `M04L03-ACCFCHK` (shown under The ACCEPT command). Read the report; confirm no missing DDDEF, DD or requisite and no hold.
4. Browse `SMPE.LAB.AXYZMAC`, `AXYZSRC`, `AXYZMOD` and `AXYZDATA`: `XYZMAC9`, `XYZSRC2`, `XYZMOD1` and `XYZPARM` are not there.
5. Run `M04L03-ACCFUNC` (shown under The ACCEPT command).

Expected result: the CHECK run ends with return code 0 and changes nothing. After ACCEPT: `AXYZMAC` has `XYZMAC9` at the function level (no `PTF10` line), `AXYZSRC` has `XYZSRC2`, `AXYZMOD` has `XYZMOD1` and `AXYZDATA` has `XYZPARM` with `LEVEL=1.1.2` and `OPTION=BASE`. `LIST SYSMODS` in `DLB1` shows `JXYZ112`. `SXYZMAC(XYZMAC9)` still has the `PTF10` line, so target and distribution differ until M04-L04.

Verification: run `SMPESCAN` on both jobs. Save the CHECK output to `labs/expected/M04L03-ACCFCHK.txt`. Run `M01-RUNPROC` (`LIST SYSMODS` in the global zone) and confirm `JXYZ112` is no longer listed there.

Troubleshooting: a missing DDDEF names the ddname; compare with the table under Distribution Zone DDDEF entries. A message that the `XYZOBJ` member is not found means `SMP.XYZOBJ` points elsewhere. A utility return code over its limit means the `RC` on the matching UTILITY entry (M02-L01) is lower than the utility ended with. If ACCEPT's JCLIN processing complains about a target library ddname such as `SXYZLOAD` having no DDDEF in `DLB1`, whether the distribution zone needs one was not confirmed: record the message, add the DDDEF to `DLB1` with `UCLIN`, and rerun from the restored backup.

Rollback: ACCEPT cannot be undone with RESTORE. Run `M04L01-RESTOR4`. It returns the CSI, `SMPPTS`, `SMPSCDS` and the four distribution libraries to the state at step 1, which puts `JXYZ112` back to received and applied. Anything you did in other labs after step 1 is lost with it.

### M04-L04: ACCEPT a PTF and test what RESTORE can still do

Goal: accept `UA00010`, see the element service level reach the distribution libraries, and prove that RESTORE no longer applies.

Prerequisites: M04-L03 complete.

Steps:

1. Run `M04L01-BACKUP4` again.
2. Upload the `.jcl` files of this lab to `SMPE.LAB.JCL`.
3. Run `M04L04-ACCPCHK` and read the report.
4. Run `M04L04-ACCPTF`.
5. Run `M04L04-RSTCHK`. It is a CHECK run, so it changes nothing.

`M04L04-ACCPCHK`:

`labs/m04/jcl/M04L04-ACCPCHK.jcl` - member `ACCPCHK` - verified: no

```jcl
//M04L04C  JOB (ACCT),'SMPE M04 L04',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK RUN. NOTHING IS UPDATED.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00010) CHECK .
/*
```

`M04L04-ACCPTF`:

`labs/m04/jcl/M04L04-ACCPTF.jcl` - member `ACCPTF` - verified: no

```jcl
//M04L04A  JOB (ACCT),'SMPE M04 L04',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REAL ACCEPT. RUN M04L01-BACKUP4 FIRST AND READ THE CHECK REPORT.
//* ACCEPT CANNOT BE BACKED OUT WITH RESTORE.
//ACCEPT   EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00010) .
  LIST MAC(XYZMAC9) .
  LIST DATA(XYZPARM) .
  LIST SYSMODS .
/*
```

`M04L04-RSTCHK`:

`labs/m04/jcl/M04L04-RSTCHK.jcl` - member `RSTCHK` - verified: no

```jcl
//M04L04R  JOB (ACCT),'SMPE M04 L04',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RESTORE WITH CHECK AGAINST A SYSMOD THAT HAS BEEN ACCEPTED.
//* CHECK MAKES NO UPDATE. EXPECT RESTORE TO BE REFUSED.
//RSTCHK   EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  RESTORE SELECT(UA00010) CHECK .
/*
```

Expected result: the CHECK run and ACCEPT end with return code 0. After ACCEPT: `XYZMAC9` and `XYZPARM` have `FMID` `JXYZ112` and `RMID` `UA00010` in `DLB1`; `AXYZMAC(XYZMAC9)` has the `PTF10` line; `AXYZDATA(XYZPARM)` contains `PTF=UA00010`; the target and distribution copies now match. `RSTCHK` is expected to be refused because `UA00010` is accepted. Record the message ID and text, and compare it with the message you recorded in M01-L03, step 4.

Verification: run `SMPESCAN` on each job. Save the ACCEPT output and the `RSTCHK` output to `labs/expected/M04L04-ACCPTF.txt` and `labs/expected/M04L04-RSTCHK.txt`.

Troubleshooting: if `ACCPCHK` refuses `UA00010` for its function, M04-L03 did not complete. If `RSTCHK` is not refused, stop: run `LIST SYSMODS` in `DLB1` and confirm `UA00010` is listed.

Rollback: `M04L01-RESTOR4`, as in M04-L03. `RESTORE` is not a rollback for this lab: that is the point of `RSTCHK`.

### M04-L05: Inspect the DLB1 SYSMOD and element entries

Goal: read the distribution zone entries and the global zone after ACCEPT, and compare them with `TGT1`.

Prerequisites: M04-L04 complete.

Steps:

1. Upload `M04L05-LISTACC.jcl` to `SMPE.LAB.JCL(LISTACC)`.
2. Run `M04L05-LISTACC` (shown under Distribution Zone SYSMOD entry example).
3. In the output, compare the three `LIST SYSMODS` results: global zone, `TGT1`, `DLB1`.
4. Compare the `DLB1` MAC, SRC, MOD, DATA, ASSEM and DLIB entries with the tables under Distribution Zone MAC and SRC element entries and Distribution Zone MOD and DATA element entries.
5. Record the subentry names you see in the `DLB1` SYSMOD entry and the extra entries `ACCJCLIN` created.

Expected result: the global zone no longer lists `JXYZ112` or `UA00010`, and still lists `UA00002` to `UA00004`, `UA00011` and `UA00012`. `TGT1` lists `JXYZ112` and `UA00010`. `DLB1` lists `HXYZ110`, `JXYZ112` and `UA00010`, and `UA00001` if M01-L03 reached step 3. The MAC, SRC, MOD and DATA entries match the tables; the ASSEM and DLIB entries are present.

Verification: run `SMPESCAN` on the SMPOUT. Save the full output to `labs/expected/M04L05-LISTACC.txt` and the observed subentry names to `labs/expected/M04L05-subentries.txt`.

Troubleshooting: no ASSEM or DLIB entries in `DLB1` means `ACCJCLIN` was not set when `JXYZ112` was accepted. Setting it later does not process the JCLIN of an accepted SYSMOD; restore the M04-L03 backup, check `LIST DLIBZONE`, and repeat M04-L03.

Rollback: none needed, the lab only lists. The backup from M04-L04 step 1 is the earlier state.

### M04-L06: Accept a PTF with its prerequisite using GROUP

Goal: receive and apply two PTFs, see ACCEPT refuse the dependent one, then accept both with `GROUP`.

Prerequisites: M04-L04 complete. `UA00021` has `PRE(UA00010,UA00020)`: `UA00010` is accepted, `UA00020` will be applied but not accepted.

The two PTFs:

`labs/m04/mcs/UA00020.mcs` - member `UA00020` - verified: no

```text
++PTF(UA00020) .
++VER(Z038) FMID(JXYZ112) .
++SRC(XYZSRC2) DISTLIB(AXYZSRC) SYSLIB(SXYZSRC) .
* XYZ SAMPLE SOURCE 2, LEVEL 1.1.2 PLUS UA00020
XYZSAMP2 CSECT
         END
```

`labs/m04/mcs/UA00021.mcs` - member `UA00021` - verified: no

```text
++PTF(UA00021) .
++VER(Z038) FMID(JXYZ112) PRE(UA00010,UA00020) .
++DATA(XYZPARM) DISTLIB(AXYZDATA) SYSLIB(SXYZDATA) .
LEVEL=1.1.2
OPTION=BASE
PTF=UA00021
```

Steps:

1. Run `M04L01-BACKUP4` again.
2. Upload `UA00020.mcs` and `UA00021.mcs` to `SMPE.LAB.SMPPTFIN` under those member names. Upload the `.jcl` files of this lab to `SMPE.LAB.JCL`.
3. Run `SMPEMCS` on each package. Expected: no errors.
4. Run `M04L06-RCVAPP4`, which receives both PTFs and applies them to `TGT1` with a CHECK first.
5. Run `M04L06-ACCGRP`, two CHECK runs.
6. Run `M04L06-ACCGO`, the real ACCEPT with `GROUP`.

`M04L06-RCVAPP4`:

`labs/m04/jcl/M04L06-RCVAPP4.jcl` - member `RCVAPP4` - verified: no

```jcl
//M04L06R  JOB (ACCT),'SMPE M04 L06',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//RCV      EXEC SMPPROC
//SMP.SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00020)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00021)
//SMP.SMPHOLD  DD DUMMY
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SYSMODS SELECT(UA00020,UA00021) SOURCEID(LABM04) .
/*
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00020,UA00021) CHECK .
/*
//APPLY    EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00020,UA00021) .
  LIST SYSMODS .
/*
```

`M04L06-ACCGRP`:

`labs/m04/jcl/M04L06-ACCGRP.jcl` - member `ACCGRP` - verified: no

```jcl
//M04L06C  JOB (ACCT),'SMPE M04 L06',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* BOTH STEPS ARE CHECK RUNS. NOTHING IS UPDATED.
//* CHK1: UA00021 WITHOUT GROUP. UA00020 IS APPLIED, NOT ACCEPTED.
//CHK1     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00021) CHECK .
/*
//* CHK2: THE SAME SELECTION WITH GROUP.
//CHK2     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00021) GROUP CHECK .
/*
```

`M04L06-ACCGO`:

`labs/m04/jcl/M04L06-ACCGO.jcl` - member `ACCGO` - verified: no

```jcl
//M04L06A  JOB (ACCT),'SMPE M04 L06',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REAL ACCEPT. RUN M04L01-BACKUP4 FIRST AND READ THE CHECK REPORTS.
//* ACCEPT CANNOT BE BACKED OUT WITH RESTORE.
//ACCEPT   EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00021) GROUP .
  LIST SYSMODS .
  LIST SRC(XYZSRC2) .
  LIST DATA(XYZPARM) .
/*
```

Expected result: `RCVAPP4` ends with return code 0 and `LIST SYSMODS` in `TGT1` shows both PTFs applied. In `ACCGRP`, `CHK1` is refused: `UA00021` has a prerequisite, `UA00020`, that is neither accepted nor in the run. `CHK2` with `GROUP` selects `UA00020` as well and ends clean. After `ACCGO`: `DLB1` lists `UA00020` and `UA00021`; `XYZSRC2` has `RMID` `UA00020` and `XYZPARM` has `RMID` `UA00021`; `AXYZDATA(XYZPARM)` contains `PTF=UA00021`.

Verification: run `SMPESCAN` on each job. Save the `ACCGRP` output to `labs/expected/M04L06-ACCGRP.txt`.

Troubleshooting: if `RCVAPP4` skips a PTF at RECEIVE, read the RECEIVE `SMPOUT`; a return code of 4 does not show which SYSMOD was skipped. If `CHK1` is refused for a reason other than `UA00020`, record the message and compare. If `CHK1` is clean, `UA00020` was already accepted: check the earlier jobs.

Rollback: `M04L01-RESTOR4`. It returns the lab to the state before the PTFs were received, so repeat step 4 onwards to rerun.

### M04-L07: Run an ACCEPT CHECK from the SMP/E dialogs

Goal: repeat an ACCEPT CHECK from the dialogs and compare the generated job with `M04L04-ACCPCHK`.

Prerequisites: M04-L04 complete; the dialogs are installed on your system.

Steps:

1. Start the SMP/E dialogs as your site documents.
2. Identify the CSI `SMPE.LAB.CSI` and select the distribution zone `DLB1`.
3. Choose the ACCEPT action under SYSMOD management and select `UA00010`. Set the CHECK option.
4. View the generated job without submitting it.
5. Compare it with `M04L04-ACCPCHK`: the `SET BDY`, the `ACCEPT SELECT(UA00010) CHECK` and the DDs.

Expected result: the generated job holds the same `SET BDY(DLB1)` and `ACCEPT` command as the batch version. `UA00010` is already accepted and its global zone entry is gone, so a submitted CHECK reports that the SYSMOD cannot be selected. Do not submit a real ACCEPT.

Record: the menu path you used for each step. Add it to `labs/expected/M04L07-dialog-path.txt`.

Rollback: none needed, the lab only generates a job.

---

## Review questions

1. Which zone does ACCEPT update, and which libraries does it change? Which libraries does it not touch?
2. What does `ACCJCLIN` do, and what happens to the inline JCLIN of a function accepted while it is not set?
3. Why can RESTORE not back out an accepted SYSMOD? What is the rollback in these labs, and what does it save?
4. What does ACCEPT remove from the global zone and from `SMPPTS`?
5. Why does `JXYZ112` need a `//SMP.XYZOBJ DD` in the ACCEPT job?
6. What does CHECK do on ACCEPT, and what is updated while it runs?
7. How does the `SYSLIB` concatenation for ACCEPT in these labs differ from the one for APPLY?
8. Without `SELECT`, which SYSMODs does ACCEPT process? Why do the labs always use `SELECT`?
9. What does `BYPASS(APPLYCHECK)` allow, and why is it only shown on a CHECK run?
10. `UA00021` names `PRE(UA00010,UA00020)`. Why is `ACCEPT SELECT(UA00021) CHECK` refused, and what does `GROUP` change?
11. After `UA00010` is accepted, what are the `FMID` and `RMID` of `XYZMAC9` in `TGT1` and in `DLB1`? Which library members show the same level?
12. A function carries `DELETE` on its `++VER`. Does `FUNCTIONS` select it? What must you code?

---

## Sources

- [SMP/E for z/OS Commands (SA23-2275), chapter The ACCEPT command: operands, processing steps, data sets used, NOJCLIN, ACCJCLIN](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3cm01.pdf) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E for z/OS Commands, The REJECT command (BYPASS ACCEPTCHECK, PURGE)](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim1000/gim1145.htm) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E for z/OS Reference (SA23-2276), ++MOD, ++MAC, ++DATA MCS and distribution zone entries](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3rf01.pdf) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E Reference, DDDEF entry (CONCAT subentry)](https://www.ibm.com/support/knowledgecenter/en/SSLTBW_2.2.0/com.ibm.zos.v2r2.gim2000/entddd.htm) - z/OS 2.2 (archived; recheck against current release)
- [SMP/E Reference, SYSLIB data set (APPLY and RESTORE concatenation order)](https://www.ibm.com/docs/en/SSLTBW_2.2.0/com.ibm.zos.v2r2.gim2000/dsslb.htm) - z/OS 2.2 (archived; recheck against current release)
- [z/OS SMP/E User's Guide (SA23-2277): accepting the SYSMOD into the distribution libraries, ACCEPT CHECK, sample cataloged procedure](https://www.ibm.com/docs/SSLTBW_3.2.0/pdf/gim3000_v3r2.pdf) - z/OS 3.2
- [z/OS Basic Skills, SMP/E ACCEPT](https://www.ibm.com/docs/en/zosbasics/com.ibm.zos.zsysprog/zsysprogc_smpeaccept.htm) - z/OS Basic Skills
