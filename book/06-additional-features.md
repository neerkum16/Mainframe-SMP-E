
# Module 6: Additional SMP/E Features

## Module goals

After this module you can:

- Read and code `++IF` conditional requisites, and satisfy them with `APPLY CHECK` and `GROUP`.
- Run `REPORT CROSSZONE` and act on the `APPLY` commands it punches.
- Recognize load modules that borrow code across products or zones, and make SMP/E maintain them.
- Define link-edits that use `CALLLIBS`, and relink with `LINK LMODS` after a callable library changes.
- Copy, rename and delete zones with the zone management commands.
- Say what `GENERATE` and `CLEANUP` change.
- Read product and feature entries.

Prerequisites: the environment from Modules 1 to 5. Conventions are unchanged: high-level qualifier `SMPE.LAB`, SREL `Z038`, zones `GLOBAL`, `TGT1`, `DLB1`, product XYZ (FMID `HXYZ110`). Every code file is listed in `labs/manifest.json` with its verification status, printed under each file below. A file marked `verified: no` has not been run on z/OS.

Curriculum notes: this module covers the 14 sub-topics listed for Module 6 in `curriculum.md`, with the headings unchanged. "SYS1B" does not appear in any IBM document found for this module; the section reads it as `SYSLIB`.

Additions in this module:

| Item | Value |
|---|---|
| Second target and distribution zones | `TGT2`, `DLB2`, in the same CSI |
| Zone group | `ZSET6` (`TGT1`, `TGT2`) |
| Product ABC | base function `HABC100`, installed in `TGT1` |
| Product DEF | base function `HDEF100`, installed in `TGT2` |
| New PTFs | `UA00040` to `UA00046`; `UA00047` to `UA00049` are unused |
| Source ID | `LABM06` (`UA00041` also gets `ABCPUT1` from `++ASSIGN`) |

Each job chooses its zone with `SET BDY` in `SMPCNTL`; the shared procedure does not select one.

State expected on entry. Verify it with M06-L01; do not assume it.

| Item | State |
|---|---|
| `UA00002`, `UA00003`, `UA00030`, `UA00032`, `UA00034`, `UA00035`, `UA00036`, `UA00038` | Applied in `TGT1`, not accepted |
| `UA00033`, `UA00004`, `UA00037` | Received, not applied |
| `UA00031` | Rejected |
| `HXYZ110`, `JXYZ112`, `UA00010`, `UA00020`, `UA00021` | As left by Modules 1 to 4 |
| `UA00001` | As left by Module 5 (accepted if `ACCUA1` was run) |
| `UA00011`, `UA00012` | Received, never applied |

Decision: the Module 5 SYSMODs stay applied and are not accepted. `ACCEPT` is final and no Module 6 topic needs it. Module 6 accepts nothing.

Rules for every lab in this module:

- Every APPLY and RECEIVE of a SYSMOD uses `SELECT`. Never run a mass-mode command. The one RECEIVE without `SELECT` reads a file that holds only `++PRODUCT` and `++FEATURE`.
- Run `APPLY CHECK` and read it before every real `APPLY`.
- The rollback for every Module 6 lab is `M06L01-RESTOR6`, from the backup taken by `M06L01-BACKUP6`. Run `BACKUP6` again before each lab that changes state.
- The Module 3, 4 and 5 restore jobs are stale. Do not use them for Module 6 rollback: each restores an older CSI against newer libraries, and none knows the Module 6 data sets or zones.

Carry-overs, not fixed here:

- `FMID(HXYZ110)` on the `GLOBALZONE` entry (M01-L01) is unconfirmed.
- The REXX utilities (`SMPEHOLD`, `SMPEPREQ` and the others) are untested; `SMPEHOLD` and `SMPEPREQ` match words, not report columns. Module 6 adds no utility.
- Several cited IBM pages are z/OS 2.1 or 2.2 versions.
- Module 4: the `SYSLIB` order on ACCEPT, the entries JCLIN creates in `DLB1`, whether `DLB1` needs `SXYZ*` DDDEFs, and whether `ACCEPT CHECK` catches a missing `TXLIB` DD.
- Module 5: whether `SUP(AXYZ001)` alone resolves the ERROR hold; `./ ENDUP` and sequence numbers in `++MACUPD`; `RESTORE` over an applied, not accepted predecessor; whether `REJECT` refuses applied SYSMODs by default; one-sided enforcement of `NPRE`; the `COND=(4,LT,CHK.SMP)` form; and the sections "Maintenance exposure", "Sysmod regression", "Sysmod construction rules", "Managing regression", "Updating MOD (and LMOD) elements" and "TZONE sysmod entries", which rest on unconfirmed text.
- `labs/expected/` is empty and no manifest entry is verified.
- Found while building Module 6: M01-L01 allocates `SMPE.LAB.SMPLTS` as FB 80, but `SMPLTS` holds load modules. Module 6 allocates `SMPLTS6` with RECFM U and repoints the `TGT1` DDDEF.
- Found while building Module 6: `M01L01-ALLOCCSI` does not load `SYS1.MACLIB(GIMZPOOL)` into the new CSI, which IBM requires when a CSI is initialized.
- Found while building Module 6: M03-L01 allocates `AXYZMOD` as FB 80, although distribution libraries for modules normally hold load modules. Check what M04 `ACCEPT` put there.

### Unverified details

Not confirmed against the IBM books; open for the first run on z/OS:

- The exact messages and return codes for an unsatisfied `++IF` requisite, and the content of `LIST` output for the saved condition.
- The `REPORT CROSSZONE` output layout and the exact commands punched.
- Whether `LINK MODULE` can include `XYZMOD1` from an applied-only zone as assumed, and the subentries it records.
- "SYS1B": read as `SYSLIB`.
- The syntax of the zone commands, `GENERATE` and `CLEANUP`: taken from search excerpts and examples, not from the full Commands chapters.
- Whether `LINK LMODS CALLLIBS(XYZCSL)` selects `ABCLMOD1` only or also other LMODs.
- `ZONEDELETE` syntax; whether `ZONERENAME` and `ZONEDELETE` maintain the global `ZONEINDEX` themselves.
- That `CLEANUP` has no `CHECK` operand and which entries it removes in this environment; that `GENERATE` has none either.
- Whether `RECEIVE` accepts a `SMPPTFIN` file that holds only `++PRODUCT` and `++FEATURE`.

---

## The conditional requisite relationship

A requisite named on `++VER REQ` always applies. A conditional requisite applies only if a given function is installed. It is coded with `++IF` after the `++VER` it belongs to:

```text
++IF FMID(HABC100) THEN REQ(UA00041) .
```

Read it as: if `HABC100` is installed or being installed, this SYSMOD also needs `UA00041`. If `HABC100` is absent, nothing is required. SMP/E records the condition: for each FMID named on `++IF` it creates a SYSMOD entry carrying `CIFREQ` subentries. That record is what makes the order of installation irrelevant. When the function is installed later, the requisite saved earlier is found and demanded.

```mermaid
flowchart TD
    P["APPLY a PTF with ++IF FMID(HABC100)"] --> Q{"HABC100 in the zone?"}
    Q -->|No| S["Save the condition, apply the PTF"]
    Q -->|Yes| R["UA00041 is required now"]
    S --> L["Later: APPLY HABC100"]
    L --> R
    R --> G["Name it, or let GROUP select it"]
```

The requisites are "IFREQs". `GROUP` (and `GROUPEXTEND`) pulls them in like other requisites, provided they are received. `BYPASS(IFREQ)` overrides them within a zone; `BYPASS(XZIFREQ)` or `BYPASS(XZIFREQ(list))` overrides cross-zone ones. Bypassing leaves a function installed without the fix its interaction needs, so record why. M06-L04 shows both orders: `UA00042` is applied before `HABC100`, and `UA00040` after it.

---

## The REPORT CROSSZONE command

A `++IF` can name a function that lives in another zone, as when a fix in one product matters only if another product is installed elsewhere. `APPLY` in one zone does not install anything in another. `REPORT CROSSZONE` finds the conditions that are unmet across zones. Run it with the global zone as boundary:

```text
SET BDY(GLOBAL) .
REPORT CROSSZONE ZONESET(ZSET6) .
```

`ZONESET` or `ZONES` limits the zones examined; `FORZONE`, `FORFMID`, `TARGETZONE` and `DLIBZONE` narrow it further. The command changes no zone. It produces the Cross-Zone Requisite SYSMOD report and writes `SET BOUNDARY`, `RESETRC` and `APPLY` or `ACCEPT` commands to `SMPPUNCH`. In the report, read for each missing SYSMOD: the zone that needs it, the SYSMOD and zone that caused the need, and whether it is received. Treat the punched commands as a draft: review them and add `CHECK` before running them.

A zone group also acts during installation: a `ZONESET` entry with `XZREQCHK(YES)` makes it the default group checked by APPLY, ACCEPT and RESTORE, and the `XZGROUP` and `XZREQ` operands of `APPLY` control the check for one run. The lab leaves `XZREQCHK` unset so that the report, not APPLY, shows the gap.

---

## Cross product 'borrowing' - the problem, the solution

Borrowing means that a load module of one product contains a module owned by another. Here `ABCLMOD2` (product ABC) includes `XYZMOD1` (product XYZ, function `JXYZ112`).

The problem: a link-edit done outside SMP/E, by hand or by an installation job, leaves SMP/E unaware of the borrowed copy. When service replaces `XYZMOD1`, SMP/E relinks only the load modules recorded in the `MOD` entry. The hand-built copy keeps the old code, with no message.

The solution, when both products are in the same zone: describe the link-edit to SMP/E with JCLIN, as `HABC100` does. SMP/E then records `ABCLMOD2` as an `LMOD` subentry of `MOD XYZMOD1` and relinks it whenever the module changes. No extra command or operand is needed at APPLY time.

```mermaid
flowchart LR
    PTF["UA00044 replaces XYZMOD1"] --> X["XYZLMOD1: relinked"]
    PTF --> A["ABCLMOD2: relinked, known from JCLIN"]
    PTF -.-> H["ABCHAND: not relinked, unknown to SMP/E"]
```

To find borrowers, use `LIST MOD(name) XREF` and compare with the load modules that really contain the CSECT. A load module that SMP/E does not list is a candidate for JCLIN.

---

## Cross zone 'borrowing' - the problem, the solution

Here the borrower is in another zone: `DEFLMOD1` of `HDEF100` in `TGT2` needs `XYZMOD1`, owned in `TGT1`. JCLIN in `TGT2` cannot record it, because the `MOD` entry is not in that zone.

The problem is the same stale copy. The solution is `LINK MODULE`, run with the boundary set to the zone that holds the load module:

```text
SET BDY(TGT2) .
LINK MODULE(XYZMOD1) FROMZONE(TGT1) INTOLMOD(DEFLMOD1) .
```

SMP/E links the module into the load module and records the relationship on both sides: an `XZLMOD` subentry on the `MOD` entry in `TGT1`, an `XZMOD` subentry on the `LMOD` entry in `TGT2`, and `TIEDTO` subentries on both target zone entries. Later APPLY or RESTORE work in `TGT1` relinks `DEFLMOD1` automatically only if the `TARGETZONE` entry of the load module's zone (`TGT2`) has `XZLINK(AUTOMATIC)`. The default is `DEFERRED`, and then the relink is yours to do. The cross-zone phase finds libraries through DDDEFs, not through DD statements in the job. `LINK MODULE` assumes that the load module definition itself does not change.

```mermaid
flowchart LR
    subgraph T1["TGT1"]
        M["MOD XYZMOD1, XZLMOD subentry"]
    end
    subgraph T2["TGT2, XZLINK(AUTOMATIC)"]
        L["LMOD DEFLMOD1, XZMOD subentry"]
    end
    M <-->|TIEDTO| L
    S["APPLY in TGT1"] --> M
    M -->|relink| L
```

---

## Callable services support

Some products call system or middleware services through stubs: small modules in a library such as `SYS1.CSSLIB` (z/OS callable services) or `SCEELKED` (Language Environment) that the binder includes automatically to resolve external references. The stubs belong to another product and can be serviced independently, so a load module that includes one has a dependency SMP/E must be able to repeat at every relink, and to refresh when the library changes.

SMP/E supports this with the `CALLLIBS` subentry: the list of libraries the binder may search for the load module. The lab uses a synthetic stand-in, `SMPE.LAB.XYZCSL` with the stub `XYZSTUB`, built outside SMP/E. It is not a real callable service library.

---

## Processing SYS1B in JCLIN

IBM documentation found for this module has no JCLIN item called "SYS1B". This section reads the curriculum entry as `SYSLIB`: what JCLIN does with `SYSLIB` DD statements. Confirm the intended meaning with the course owner.

In a JCLIN link-edit step, a `SYSLIB` DD is ignored unless `CALLLIBS` processing is on. It is turned on by the `CALLLIBS` operand of `++JCLIN` or of the `JCLIN` command, or by the comment `//*CALLLIBS=YES` after the job card. When on, SMP/E saves the `SYSLIB` allocation in the `LMOD` entry: one `CALLLIBS` subentry per data set, with the ddname taken from the low-level qualifier.

| JCLIN | `LMOD` entry |
|---|---|
| `//SYSLIB DD DSN=SMPE.LAB.XYZCSL` with `CALLLIBS` | `CALLLIBS` = `XYZCSL` |
| The same without `CALLLIBS` | No `CALLLIBS`; the DD has no effect |

Do not confuse this with the `SYSLIB` DDDEF of a zone, which is the macro library concatenation for assemblies (Modules 3 to 5). It plays no part in resolving external references at link-edit.

---

## CALLLIBS in LMOD element entries

`LIST LMOD` shows `CALLLIBS` with the ddnames saved by JCLIN. Each ddname needs a DDDEF (or a DD) in every zone where the load module is linked. In this module `ABCLMOD1` and `ABCLMOD2` are built in JCLIN steps of one `++JCLIN CALLLIBS`; only `ABCLMOD1` has a `SYSLIB` DD, so only it is expected to show `CALLLIBS(XYZCSL)`.

---

## Installing LMODs that use CALLLIBS

Installation of a load module with `CALLLIBS` involves two link-edits:

- Into the target library: with automatic library call, using the `CALLLIBS` libraries as `SYSLIB`.
- Into `SMPLTS`: with `NCAL`, keeping a base version without the called modules. Later relinks start from it, so old stubs are not carried forward.

`SMPLTS` must therefore be a load library (RECFM U), and needs a DDDEF in the target zone. A load module without `CALLLIBS` is linked with `NCAL` in the normal way.

```mermaid
flowchart LR
    M["Modules"] --> N["Link with NCAL"] --> LTS["SMPLTS: base version"]
    M --> C["Link with call libraries"] --> T["Target library"]
    CL["CALLLIBS libraries"] --> C
    CL -.->|serviced| K["LINK LMODS CALLLIBS"]
    K --> T
```

When a callable library is serviced, nothing relinks by itself. `LINK LMODS CALLLIBS` relinks every load module that has `CALLLIBS`, and `LINK LMODS CALLLIBS(ddname)` only those that list that library. `CHECK` is allowed with `LMODS`. `LMODS` cannot be combined with `MODULE`, `FROMZONE` or `INTOLMOD`.

---

## The zone management commands

| Command | What it does | Boundary |
|---|---|---|
| `ZONEEXPORT(zone) OUTFILE(dd)` | Writes a zone to a sequential (VB) data set | that zone |
| `ZONEIMPORT(zone) INFILE(dd) INTO(new) RELATED(z)` | Loads an exported zone as a new zone; the `ZONEINDEX` must exist first | the receiving zone |
| `ZONECOPY(from) INTO(to)` | Copies a zone, typically between CSI data sets; the receiving zone must be empty | the receiving zone |
| `ZONERENAME(old) TO(new) RELATED(z)` | Renames a zone | global |
| `ZONEDELETE(zone)` | Deletes all entries of a zone | that zone |
| `ZONEEDIT`, `ZONEMERGE` | Change DDDEF and similar values in bulk; merge one zone into another | see Commands |

`RELATED` cannot name the global zone. Within one CSI, use export and import to clone a zone. These commands move the CSI records only: libraries are not copied, and a cloned zone's DDDEFs still point to the original libraries. Do not install into such a clone before repointing them. The safe path used in M06-L09 works on a copy of `TGT2`: export, add a `ZONEINDEX`, import as `TGT3`, rename to `TGT4`, delete `TGT4`. Neither `TGT1` nor `TGT2` is modified, and the export data set is the recorded way back.

---

## Installing SYSGEN and SMP/E products

Two kinds of product reach a system:

- SMP/E products are packaged with `++` statements and installed with RECEIVE, APPLY and ACCEPT. Everything is tracked. All lab products are of this kind.
- SYSGEN products are generated by stage 1 and stage 2 assembly jobs. Module 1 covers the background: for current z/OS this process has been superseded by ServerPac and CBPDO with SMP/E for the base system.

For a SYSGEN product the documented sequence is: RECEIVE, ACCEPT into the distribution zone, run stage 1, then feed the stage 1 output to the `JCLIN` command so that SMP/E learns how the target system is built, then either run stage 2 or use `GENERATE`. Without the `JCLIN` step, SMP/E cannot service the generated modules correctly.

The lab cannot demonstrate a stage 1 generation: it needs a product with generation macros, which the lab does not have.

---

## The GENERATE command

`GENERATE` builds, from the entries in a target zone, the JCL that would create the target libraries from the distribution libraries. It can cover products that have no SYSGEN support, and it can be used instead of, or together with, SYSGEN. Do not use it for elements that stage 1 generation already handles.

What it changes: nothing in the zones or libraries. It writes JCL to `SMPPUNCH`, one job per target library. The job card comes from the member named on `JOBCARD`, which is required:

```text
SET BDY(TGT2) .
GENERATE JOBCARD(JOBLIB6,JOBCARD6) FORFMID(HDEF100) .
```

The target zone needs DDDEFs for the distribution and target libraries. The output becomes a change only if someone submits it. In this lab nothing has been accepted, so the distribution libraries of DEF are empty and the generated copies would have nothing to copy. M06-L10 does not submit it; the job card adds `TYPRUN=HOLD` as a guard. No `CHECK` operand was found for `GENERATE`.

---

## The CLEANUP command

`CLEANUP` removes entries from the temporary SMP/E libraries of a target zone: `SMPMTS` (macros), `SMPSTS` (source), `SMPSCDS` (backup entries) and `SMPLTS`. ACCEPT normally deletes the entries related to what it accepts. Leftovers occur when several target zones share a distribution zone, or when ACCEPT ran before APPLY.

```text
SET BDY(TGT1) .
CLEANUP .
```

What it changes: it deletes data. It does not install or remove any product. `CLEANUP COMPRESS(SMPMTS)` also compresses a library. No `CHECK` operand was found, so the lab takes member lists before and after. Removing an `SMPSCDS` backup entry that is still needed would block `RESTORE`; run `BACKUP6` first. In this environment nothing has been accepted for the applied Module 5 and 6 SYSMODs, so the expected result may be that little or nothing is deleted, and the lab cannot show the full behavior.

---

## Descriptive MCS statements

Descriptive statements and operands say what something is; they install no element.

| Statement | Purpose |
|---|---|
| `DESCRIPTION` operand on a header statement | Text describing a SYSMOD |
| `++PRODUCT(prodid,vv.rr.mm)` | Describes a product release. `DESCRIPTION` and `SREL` are required; `URL`, `VENDOR`, `PRODSUP` and `REWORK` are optional |
| `++FEATURE(name)` | Describes an orderable feature. `DESCRIPTION` and `PRODUCT` are required; `FMID` lists its functions |
| `++ASSIGN SOURCEID(id) TO(sysmods)` | Adds a source ID to SYSMODs; placed before or between SYSMODs in `SMPPTFIN` |

`prodid` is 1 to 8 characters and `DESCRIPTION` on `++PRODUCT` is up to 64 bytes. The package in `PRODABC`:

`labs/m06/mcs/PRODABC.mcs` - member `PRODABC` - verified: no

```text
++PRODUCT(9999-ABC,01.01.00)
  DESCRIPTION(ABC SAMPLE PRODUCT)
  SREL(Z038) .
++FEATURE(ABCBASE)
  DESCRIPTION(ABC BASE FEATURE)
  PRODUCT(9999-ABC,01.01.00)
  FMID(HABC100) .
```

---

## Product and feature entries

RECEIVE turns `++PRODUCT` and `++FEATURE` into `PRODUCT` and `FEATURE` entries in the global zone. They answer "what products do I have, and which FMIDs belong to them" for planning and for software management tools. List them with:

```text
SET BDY(GLOBAL) .
LIST PRODUCT FEATURE .
```

Expected: a `PRODUCT` entry `9999-ABC` release `01.01.00` and a `FEATURE` entry `ABCBASE` naming that product and `HABC100`. The entries describe what was received, not what is installed; for installation status use the target zone lists. The product ID and its contents are invented for the lab.

---

## Hands-on labs

### M06-L01: Back up the environment and confirm the entry state

Goal: take the Module 6 backup and confirm the entry state.

Prerequisites: M05-L11. Upload every `.jcl` file of `labs/m06/jcl` to `SMPE.LAB.JCL` with the name after the hyphen. Replace `&VOL` and `ACCT`.

Steps:

1. Run `M06L01-ALLOC6` once. It allocates the Module 6 data sets, so that the backup can include them.
2. Run `M06L01-BACKUP6`.
3. Run `M06L01-STATE6`. It only lists.
4. Compare the lists with the entry-state table and record differences.

`M06L01-ALLOC6`:

`labs/m06/jcl/M06L01-ALLOC6.jcl` - member `ALLOC6` - verified: no

```jcl
//M06L01A  JOB (ACCT),'SMPE M06 ALLOC',CLASS=A,MSGCLASS=H
//* ALLOCATE THE NEW MODULE 6 DATA SETS. RUN ONCE, BEFORE BACKUP6.
//* REPLACE &VOL, OR REMOVE VOL=SER IF STORAGE IS SMS-MANAGED.
//ALLOC    EXEC PGM=IEFBR14
//D01      DD DSN=SMPE.LAB.SMPLTS6,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D02      DD DSN=SMPE.LAB.SMPSCDS2,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D03      DD DSN=SMPE.LAB.SMPMTS2,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D04      DD DSN=SMPE.LAB.SMPSTS2,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D05      DD DSN=SMPE.LAB.SMPLTS2,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D06      DD DSN=SMPE.LAB.SABCMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D07      DD DSN=SMPE.LAB.SABCLOAD,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D08      DD DSN=SMPE.LAB.AABCMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D09      DD DSN=SMPE.LAB.AABCMOD,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D10      DD DSN=SMPE.LAB.SDEFMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D11      DD DSN=SMPE.LAB.SDEFLOAD,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D12      DD DSN=SMPE.LAB.ADEFMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//D13      DD DSN=SMPE.LAB.ADEFMOD,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D14      DD DSN=SMPE.LAB.XYZCSL,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//D15      DD DSN=SMPE.LAB.OBJ6,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
//D16      DD DSN=SMPE.LAB.OBJ6B,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
```

`M06L01-BACKUP6`:

`labs/m06/jcl/M06L01-BACKUP6.jcl` - member `BACKUP6` - verified: no

```jcl
//M06L01B  JOB (ACCT),'SMPE M06 BKUP',CLASS=A,MSGCLASS=H
//* BACK UP THE CSI AND EVERY DATA SET THAT MODULE 6 CAN CHANGE.
//* THIS IS THE ROLLBACK FOR EVERY MODULE 6 LAB. EACH RUN REPLACES THE
//* PREVIOUS BACKUP (SUFFIX .BKUP6). THE MODULE 3, 4 AND 5 RESTORE JOBS
//* ARE STALE: DO NOT USE THEM. REPLACE &VOL.
//DELOLD   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI.BKUP6
  DELETE SMPE.LAB.SMPPTS.BKUP6
  DELETE SMPE.LAB.SMPSCDS.BKUP6
  DELETE SMPE.LAB.SMPMTS.BKUP6
  DELETE SMPE.LAB.SMPSTS.BKUP6
  DELETE SMPE.LAB.SXYZMAC.BKUP6
  DELETE SMPE.LAB.SXYZSRC.BKUP6
  DELETE SMPE.LAB.SXYZLOAD.BKUP6
  DELETE SMPE.LAB.SXYZDATA.BKUP6
  DELETE SMPE.LAB.AXYZMAC.BKUP6
  DELETE SMPE.LAB.AXYZSRC.BKUP6
  DELETE SMPE.LAB.AXYZMOD.BKUP6
  DELETE SMPE.LAB.AXYZDATA.BKUP6
  DELETE SMPE.LAB.SMPLTS6.BKUP6
  DELETE SMPE.LAB.SMPSCDS2.BKUP6
  DELETE SMPE.LAB.SMPMTS2.BKUP6
  DELETE SMPE.LAB.SMPSTS2.BKUP6
  DELETE SMPE.LAB.SMPLTS2.BKUP6
  DELETE SMPE.LAB.SABCMAC.BKUP6
  DELETE SMPE.LAB.SABCLOAD.BKUP6
  DELETE SMPE.LAB.AABCMAC.BKUP6
  DELETE SMPE.LAB.AABCMOD.BKUP6
  DELETE SMPE.LAB.SDEFMAC.BKUP6
  DELETE SMPE.LAB.SDEFLOAD.BKUP6
  DELETE SMPE.LAB.ADEFMAC.BKUP6
  DELETE SMPE.LAB.ADEFMOD.BKUP6
  DELETE SMPE.LAB.XYZCSL.BKUP6
  DELETE SMPE.LAB.OBJ6.BKUP6
  DELETE SMPE.LAB.OBJ6B.BKUP6
  SET MAXCC = 0
/*
//BKCSI    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI
//OUT      DD DSN=SMPE.LAB.CSI.BKUP6,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5)),
//            RECFM=VB,LRECL=256,BLKSIZE=0
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//B01      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS
//OUT      DD DSN=SMPE.LAB.SMPPTS.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B02      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS
//OUT      DD DSN=SMPE.LAB.SMPSCDS.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B03      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS
//OUT      DD DSN=SMPE.LAB.SMPMTS.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B04      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS
//OUT      DD DSN=SMPE.LAB.SMPSTS.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B05      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC
//OUT      DD DSN=SMPE.LAB.SXYZMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B06      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC
//OUT      DD DSN=SMPE.LAB.SXYZSRC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZSRC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B07      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD
//OUT      DD DSN=SMPE.LAB.SXYZLOAD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B08      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA
//OUT      DD DSN=SMPE.LAB.SXYZDATA.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATA,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B09      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC
//OUT      DD DSN=SMPE.LAB.AXYZMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B10      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC
//OUT      DD DSN=SMPE.LAB.AXYZSRC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B11      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//OUT      DD DSN=SMPE.LAB.AXYZMOD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B12      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA
//OUT      DD DSN=SMPE.LAB.AXYZDATA.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B13      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS6
//OUT      DD DSN=SMPE.LAB.SMPLTS6.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B14      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS2
//OUT      DD DSN=SMPE.LAB.SMPSCDS2.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B15      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS2
//OUT      DD DSN=SMPE.LAB.SMPMTS2.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B16      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS2
//OUT      DD DSN=SMPE.LAB.SMPSTS2.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B17      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS2
//OUT      DD DSN=SMPE.LAB.SMPLTS2.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B18      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCMAC
//OUT      DD DSN=SMPE.LAB.SABCMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B19      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD
//OUT      DD DSN=SMPE.LAB.SABCLOAD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B20      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMAC
//OUT      DD DSN=SMPE.LAB.AABCMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B21      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMOD
//OUT      DD DSN=SMPE.LAB.AABCMOD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B22      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFMAC
//OUT      DD DSN=SMPE.LAB.SDEFMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B23      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD
//OUT      DD DSN=SMPE.LAB.SDEFLOAD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B24      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMAC
//OUT      DD DSN=SMPE.LAB.ADEFMAC.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B25      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMOD
//OUT      DD DSN=SMPE.LAB.ADEFMOD.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B26      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.XYZCSL
//OUT      DD DSN=SMPE.LAB.XYZCSL.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.XYZCSL,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B27      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//OUT      DD DSN=SMPE.LAB.OBJ6.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B28      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6B
//OUT      DD DSN=SMPE.LAB.OBJ6B.BKUP6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6B,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

`M06L01-STATE6`:

`labs/m06/jcl/M06L01-STATE6.jcl` - member `STATE6` - verified: no

```jcl
//M06L01S  JOB (ACCT),'SMPE M06 STAT',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LIST ONLY. CONFIRMS THE ENTRY STATE.
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST GLOBALZONE SYSMODS .
  SET BDY(TGT1) .
  LIST SYSMODS .
  LIST MOD(XYZMOD1) XREF .
  LIST LMOD(XYZLMOD1) XREF .
  LIST DDDEF .
  SET BDY(DLB1) .
  LIST SYSMODS .
/*
```

`M06L01-RESTOR6`:

`labs/m06/jcl/M06L01-RESTOR6.jcl` - member `RESTOR6` - verified: no

```jcl
//M06L01R  JOB (ACCT),'SMPE M06 RSTR',CLASS=A,MSGCLASS=H
//* ROLLBACK FOR MODULE 6: RETURNS THE CSI AND ALL MODULE 6 LIBRARIES
//* TO THE MOMENT OF M06L01-BACKUP6. DO NOT USE THE MODULE 3, 4 OR 5
//* RESTORE JOBS. NO SMP/E JOB MAY BE RUNNING. REPLACE &VOL.
//DELALL   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI CLUSTER
  DELETE SMPE.LAB.SMPPTS
  DELETE SMPE.LAB.SMPSCDS
  DELETE SMPE.LAB.SMPMTS
  DELETE SMPE.LAB.SMPSTS
  DELETE SMPE.LAB.SXYZMAC
  DELETE SMPE.LAB.SXYZSRC
  DELETE SMPE.LAB.SXYZLOAD
  DELETE SMPE.LAB.SXYZDATA
  DELETE SMPE.LAB.AXYZMAC
  DELETE SMPE.LAB.AXYZSRC
  DELETE SMPE.LAB.AXYZMOD
  DELETE SMPE.LAB.AXYZDATA
  DELETE SMPE.LAB.SMPLTS6
  DELETE SMPE.LAB.SMPSCDS2
  DELETE SMPE.LAB.SMPMTS2
  DELETE SMPE.LAB.SMPSTS2
  DELETE SMPE.LAB.SMPLTS2
  DELETE SMPE.LAB.SABCMAC
  DELETE SMPE.LAB.SABCLOAD
  DELETE SMPE.LAB.AABCMAC
  DELETE SMPE.LAB.AABCMOD
  DELETE SMPE.LAB.SDEFMAC
  DELETE SMPE.LAB.SDEFLOAD
  DELETE SMPE.LAB.ADEFMAC
  DELETE SMPE.LAB.ADEFMOD
  DELETE SMPE.LAB.XYZCSL
  DELETE SMPE.LAB.OBJ6
  DELETE SMPE.LAB.OBJ6B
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
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI.BKUP6
//OUT      DD DISP=SHR,DSN=SMPE.LAB.CSI
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//R01      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPPTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R02      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPSCDS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R03      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPMTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R04      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPSTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R05      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.SXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R06      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC.BKUP6
//OUT      DD DSN=SMPE.LAB.SXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZSRC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R07      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD.BKUP6
//OUT      DD DSN=SMPE.LAB.SXYZLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZLOAD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R08      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA.BKUP6
//OUT      DD DSN=SMPE.LAB.SXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATA.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R09      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.AXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R10      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC.BKUP6
//OUT      DD DSN=SMPE.LAB.AXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R11      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD.BKUP6
//OUT      DD DSN=SMPE.LAB.AXYZMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R12      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA.BKUP6
//OUT      DD DSN=SMPE.LAB.AXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R13      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS6.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPLTS6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS6.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R14      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS2.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPSCDS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS2.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R15      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS2.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPMTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS2.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R16      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS2.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPSTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS2.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R17      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS2.BKUP6
//OUT      DD DSN=SMPE.LAB.SMPLTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS2.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R18      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.SABCMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R19      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD.BKUP6
//OUT      DD DSN=SMPE.LAB.SABCLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCLOAD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R20      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.AABCMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R21      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMOD.BKUP6
//OUT      DD DSN=SMPE.LAB.AABCMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMOD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R22      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.SDEFMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R23      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD.BKUP6
//OUT      DD DSN=SMPE.LAB.SDEFLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFLOAD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R24      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMAC.BKUP6
//OUT      DD DSN=SMPE.LAB.ADEFMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMAC.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R25      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMOD.BKUP6
//OUT      DD DSN=SMPE.LAB.ADEFMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMOD.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R26      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.XYZCSL.BKUP6
//OUT      DD DSN=SMPE.LAB.XYZCSL,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.XYZCSL.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R27      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6.BKUP6
//OUT      DD DSN=SMPE.LAB.OBJ6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R28      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6B.BKUP6
//OUT      DD DSN=SMPE.LAB.OBJ6B,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6B.BKUP6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

Expected result: All jobs end with return code 0 and the lists match the entry state. `RESTOR6` is not run here.

Verification: Save the `STATE6` output to `labs/expected/M06L01-STATE6.txt`. Check that `XYZMOD1` is listed in `XYZLMOD1`.

Troubleshooting: A missing data set in the backup means an earlier module allocation was skipped. Resolve it before going on; an incomplete backup is not a rollback.

Rollback: `ALLOC6` is undone by deleting the data sets it created.

### M06-L02: Build the Module 6 environment and receive the SYSMODs

Goal: define the second zones and DDDEFs, build the objects and receive the SYSMODs.

Prerequisites: M06-L01.

Steps:

1. Copy `M06L02-ZONES6` and `M06L02-DDDEF6` to `SMPE.LAB.SMPCNTL` as `ZONES6` and `DDDEF6`.
2. Run `M06L02-UCL6`.
3. Run `M06L02-BLDOBJ6`.
4. Upload `HABC100`, `HDEF100`, `PRODABC` and `UA00040` to `UA00046` to `SMPE.LAB.SMPPTFIN` under the same member names.
5. Run `M06L02-RCVM06`.

`M06L02-ZONES6`:

`labs/m06/uclin/M06L02-ZONES6.smpcntl` - member `ZONES6` - verified: no

```text
  SET BDY(GLOBAL) .
  UCLIN .
  ADD GLOBALZONE
      ZONEINDEX((TGT2,SMPE.LAB.CSI,TARGET),
                (DLB2,SMPE.LAB.CSI,DLIB)) .
  ADD ZONESET(ZSET6) ZONE(TGT1,TGT2) .
  ENDUCL .
  SET BDY(TGT2) .
  UCLIN .
  ADD TARGETZONE(TGT2) SREL(Z038) RELATED(DLB2)
      OPTIONS(GLOBOPT) .
  ENDUCL .
  SET BDY(DLB2) .
  UCLIN .
  ADD DLIBZONE(DLB2) SREL(Z038) RELATED(TGT2)
      OPTIONS(GLOBOPT) .
  ENDUCL .
```

`M06L02-DDDEF6`:

`labs/m06/uclin/M06L02-DDDEF6.smpcntl` - member `DDDEF6` - verified: no

```text
  SET BDY(TGT1) .
  UCLIN .
  ADD DDDEF(SABCMAC) DA(SMPE.LAB.SABCMAC) SHR .
  ADD DDDEF(SABCLOAD) DA(SMPE.LAB.SABCLOAD) SHR .
  ADD DDDEF(AABCMAC) DA(SMPE.LAB.AABCMAC) SHR .
  ADD DDDEF(AABCMOD) DA(SMPE.LAB.AABCMOD) SHR .
  ADD DDDEF(XYZCSL) DA(SMPE.LAB.XYZCSL) SHR .
  REP DDDEF(SMPLTS) DA(SMPE.LAB.SMPLTS6) SHR .
  ENDUCL .
  SET BDY(TGT2) .
  UCLIN .
  ADD DDDEF(SMPSCDS) DA(SMPE.LAB.SMPSCDS2) SHR .
  ADD DDDEF(SMPMTS) DA(SMPE.LAB.SMPMTS2) SHR .
  ADD DDDEF(SMPSTS) DA(SMPE.LAB.SMPSTS2) SHR .
  ADD DDDEF(SMPLTS) DA(SMPE.LAB.SMPLTS2) SHR .
  ADD DDDEF(SDEFMAC) DA(SMPE.LAB.SDEFMAC) SHR .
  ADD DDDEF(SDEFLOAD) DA(SMPE.LAB.SDEFLOAD) SHR .
  ADD DDDEF(ADEFMAC) DA(SMPE.LAB.ADEFMAC) SHR .
  ADD DDDEF(ADEFMOD) DA(SMPE.LAB.ADEFMOD) SHR .
  ADD DDDEF(SMPWRK1) CYL SPACE(5,5) DIR(50) UNIT(SYSDA) .
  ADD DDDEF(SMPWRK2) CYL SPACE(5,5) DIR(50) UNIT(SYSDA) .
  ADD DDDEF(SMPWRK3) CYL SPACE(5,5) DIR(50) UNIT(SYSDA) .
  ADD DDDEF(SMPWRK4) CYL SPACE(5,5) DIR(50) UNIT(SYSDA) .
  ADD DDDEF(SMPWRK5) CYL SPACE(5,5) UNIT(SYSDA) .
  ADD DDDEF(SMPWRK6) CYL SPACE(5,5) DIR(50) UNIT(SYSDA) .
  ADD DDDEF(SYSUT1) CYL SPACE(5,5) UNIT(SYSDA) .
  ADD DDDEF(SYSUT2) CYL SPACE(5,5) UNIT(SYSDA) .
  ADD DDDEF(SYSUT3) CYL SPACE(5,5) UNIT(SYSDA) .
  ADD DDDEF(SYSUT4) CYL SPACE(5,5) UNIT(SYSDA) .
  ENDUCL .
  SET BDY(DLB2) .
  UCLIN .
  ADD DDDEF(ADEFMAC) DA(SMPE.LAB.ADEFMAC) SHR .
  ADD DDDEF(ADEFMOD) DA(SMPE.LAB.ADEFMOD) SHR .
  ENDUCL .
```

`M06L02-UCL6`:

`labs/m06/jcl/M06L02-UCL6.jcl` - member `UCL6` - verified: no

```jcl
//M06L02U  JOB (ACCT),'SMPE M06 UCL',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* DEFINE ZONES TGT2 AND DLB2, ZONESET ZSET6 AND THE MODULE 6 DDDEFS.
//* COPY THE TWO .SMPCNTL FILES TO SMPE.LAB.SMPCNTL FIRST.
//ZONES    EXEC SMPPROC
//SMP.SMPCNTL  DD DISP=SHR,DSN=SMPE.LAB.SMPCNTL(ZONES6)
//DDDEFS   EXEC SMPPROC,COND=(4,LT,ZONES.SMP)
//SMP.SMPCNTL  DD DISP=SHR,DSN=SMPE.LAB.SMPCNTL(DDDEF6)
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST GLOBALZONE .
  SET BDY(TGT2) .
  LIST DDDEF .
/*
```

`M06L02-BLDOBJ6`:

`labs/m06/jcl/M06L02-BLDOBJ6.jcl` - member `BLDOBJ6` - verified: no

```jcl
//M06L02B  JOB (ACCT),'SMPE M06 OBJ',CLASS=A,MSGCLASS=H
//* ASSEMBLE THE SYNTHETIC MODULES. OBJ6 AND OBJ6B ARE READ BY SMP/E
//* THROUGH TXLIB. XYZSTUB STANDS FOR A CALLABLE SERVICE STUB AND IS
//* LINKED INTO XYZCSL, A LIBRARY THAT SMP/E DOES NOT MANAGE.
//ASM1     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6(ABCMOD1)
//SYSIN    DD *
ABCMOD1  CSECT
ABCMOD1  AMODE 31
ABCMOD1  RMODE ANY
         SR    15,15
         BR    14
         DC    V(XYZSTUB)
         DC    C'ABCMOD1 LEVEL 1.0'
         END
/*
//ASM2     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6(ABCMOD2)
//SYSIN    DD *
ABCMOD2  CSECT
ABCMOD2  AMODE 31
ABCMOD2  RMODE ANY
         SR    15,15
         BR    14
         DC    V(XYZMOD1)
         DC    C'ABCMOD2 LEVEL 1.0'
         END
/*
//ASM3     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6(DEFMOD1)
//SYSIN    DD *
DEFMOD1  CSECT
DEFMOD1  AMODE 31
DEFMOD1  RMODE ANY
         SR    15,15
         BR    14
         DC    V(XYZMOD1)
         DC    C'DEFMOD1 LEVEL 1.0'
         END
/*
//ASM4     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6(XYZMOD1)
//SYSIN    DD *
XYZMOD1  CSECT
XYZMOD1  AMODE 31
XYZMOD1  RMODE ANY
         SR    15,15
         BR    14
         DC    C'XYZMOD1 LEVEL UA00044'
         END
/*
//ASM5     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6B(XYZMOD1)
//SYSIN    DD *
XYZMOD1  CSECT
XYZMOD1  AMODE 31
XYZMOD1  RMODE ANY
         SR    15,15
         BR    14
         DC    C'XYZMOD1 LEVEL UA00046'
         END
/*
//ASM6     EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DSN=&&STUB,DISP=(NEW,PASS),UNIT=SYSDA,SPACE=(TRK,(1,1)),
//            RECFM=FB,LRECL=80,BLKSIZE=0
//SYSIN    DD *
XYZSTUB  CSECT
XYZSTUB  AMODE 31
XYZSTUB  RMODE ANY
         SR    15,15
         BR    14
         DC    C'XYZSTUB LEVEL 1'
         END
/*
//LKSTUB   EXEC PGM=IEWL,PARM='NCAL,LIST',COND=(4,LT,ASM6)
//SYSPRINT DD SYSOUT=*
//SYSLMOD  DD DISP=SHR,DSN=SMPE.LAB.XYZCSL(XYZSTUB)
//SYSLIN   DD DSN=&&STUB,DISP=(OLD,DELETE)
```

`M06L02-RCVM06`:

`labs/m06/jcl/M06L02-RCVM06.jcl` - member `RCVM06` - verified: no

```jcl
//M06L02R  JOB (ACCT),'SMPE M06 RCV',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RECEIVE THE MODULE 6 SYSMODS, THEN THE PRODUCT AND FEATURE MCS.
//* THE SECOND STEP HAS NO SELECT: ITS INPUT HOLDS NO SYSMOD.
//RCV      EXEC SMPPROC
//SMP.SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(HABC100)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(HDEF100)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00040)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00041)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00042)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00043)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00044)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00045)
//         DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00046)
//SMP.SMPHOLD  DD DUMMY
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SYSMODS SELECT(HABC100,HDEF100,UA00040,UA00041,UA00042,
                         UA00043,UA00044,UA00045,UA00046)
          SOURCEID(LABM06) .
/*
//RCVPRD   EXEC SMPPROC,COND=(4,LT,RCV.SMP)
//SMP.SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(PRODABC)
//SMP.SMPHOLD  DD DUMMY
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SYSMODS SOURCEID(LABM06) .
/*
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST SYSMODS SOURCEID(LABM06) .
/*
```

`HABC100`:

`labs/m06/mcs/HABC100.mcs` - member `HABC100` - verified: no

```text
++FUNCTION(HABC100) DESCRIPTION(ABC SAMPLE BASE FUNCTION) .
++VER(Z038) .
++JCLIN CALLLIBS .
//HABC100  JOB (ACCT),'HABC100',CLASS=A,MSGCLASS=H
//LINK1    EXEC PGM=IEWL,PARM='LIST,XREF,LET'
//SYSLIB   DD DSN=SMPE.LAB.XYZCSL,DISP=SHR
//SYSLMOD  DD DSN=SMPE.LAB.SABCLOAD,DISP=SHR
//AABCMOD  DD DSN=SMPE.LAB.AABCMOD,DISP=SHR
//SYSLIN   DD *
  INCLUDE AABCMOD(ABCMOD1)
  ENTRY ABCMOD1
  NAME ABCLMOD1(R)
/*
//LINK2    EXEC PGM=IEWL,PARM='LIST,XREF,LET'
//SYSLMOD  DD DSN=SMPE.LAB.SABCLOAD,DISP=SHR
//AABCMOD  DD DSN=SMPE.LAB.AABCMOD,DISP=SHR
//AXYZMOD  DD DSN=SMPE.LAB.AXYZMOD,DISP=SHR
//SYSLIN   DD *
  INCLUDE AABCMOD(ABCMOD2)
  INCLUDE AXYZMOD(XYZMOD1)
  ENTRY ABCMOD2
  NAME ABCLMOD2(R)
/*
++MOD(ABCMOD1) DISTLIB(AABCMOD) TXLIB(OBJ6) .
++MOD(ABCMOD2) DISTLIB(AABCMOD) TXLIB(OBJ6) .
++MAC(ABCMAC1) DISTLIB(AABCMAC) SYSLIB(SABCMAC) .
         MACRO
&NAME    ABCMAC1 &P1
&NAME    DC    CL8'BASE'
         MEND
++MAC(ABCMAC2) DISTLIB(AABCMAC) SYSLIB(SABCMAC) .
         MACRO
&NAME    ABCMAC2 &P1
&NAME    DC    CL8'BASE'
         MEND
```

`HDEF100`:

`labs/m06/mcs/HDEF100.mcs` - member `HDEF100` - verified: no

```text
++FUNCTION(HDEF100) DESCRIPTION(DEF SAMPLE BASE FUNCTION) .
++VER(Z038) .
++JCLIN .
//HDEF100  JOB (ACCT),'HDEF100',CLASS=A,MSGCLASS=H
//LINK1    EXEC PGM=IEWL,PARM='LIST,XREF,LET'
//SYSLMOD  DD DSN=SMPE.LAB.SDEFLOAD,DISP=SHR
//ADEFMOD  DD DSN=SMPE.LAB.ADEFMOD,DISP=SHR
//SYSLIN   DD *
  INCLUDE ADEFMOD(DEFMOD1)
  ENTRY DEFMOD1
  NAME DEFLMOD1(R)
/*
++MOD(DEFMOD1) DISTLIB(ADEFMOD) TXLIB(OBJ6) .
++MAC(DEFMAC1) DISTLIB(ADEFMAC) SYSLIB(SDEFMAC) .
         MACRO
&NAME    DEFMAC1 &P1
&NAME    DC    CL8'BASE'
         MEND
```

`UA00040`:

`labs/m06/mcs/UA00040.mcs` - member `UA00040` - verified: no

```text
++PTF(UA00040) .
++VER(Z038) FMID(HXYZ110) .
++IF FMID(HABC100) THEN REQ(UA00041) .
++IF FMID(HDEF100) THEN REQ(UA00045) .
++MAC(XYZMACA) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMACA &P1
&NAME    DC    CL8'PTF40'
         MEND
```

`UA00041`:

`labs/m06/mcs/UA00041.mcs` - member `UA00041` - verified: no

```text
++ASSIGN SOURCEID(ABCPUT1) TO(UA00041) .
++PTF(UA00041) .
++VER(Z038) FMID(HABC100) .
++MAC(ABCMAC1) DISTLIB(AABCMAC) SYSLIB(SABCMAC) .
         MACRO
&NAME    ABCMAC1 &P1
&NAME    DC    CL8'PTF41'
         MEND
```

`UA00042`:

`labs/m06/mcs/UA00042.mcs` - member `UA00042` - verified: no

```text
++PTF(UA00042) .
++VER(Z038) FMID(HXYZ110) .
++IF FMID(HABC100) THEN REQ(UA00043) .
++MAC(XYZMACB) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMACB &P1
&NAME    DC    CL8'PTF42'
         MEND
```

`UA00043`:

`labs/m06/mcs/UA00043.mcs` - member `UA00043` - verified: no

```text
++PTF(UA00043) .
++VER(Z038) FMID(HABC100) .
++MAC(ABCMAC2) DISTLIB(AABCMAC) SYSLIB(SABCMAC) .
         MACRO
&NAME    ABCMAC2 &P1
&NAME    DC    CL8'PTF43'
         MEND
```

`UA00044`:

`labs/m06/mcs/UA00044.mcs` - member `UA00044` - verified: no

```text
++PTF(UA00044) .
++VER(Z038) FMID(JXYZ112) .
++MOD(XYZMOD1) DISTLIB(AXYZMOD) TXLIB(OBJ6) .
```

`UA00045`:

`labs/m06/mcs/UA00045.mcs` - member `UA00045` - verified: no

```text
++PTF(UA00045) .
++VER(Z038) FMID(HDEF100) .
++MAC(DEFMAC1) DISTLIB(ADEFMAC) SYSLIB(SDEFMAC) .
         MACRO
&NAME    DEFMAC1 &P1
&NAME    DC    CL8'PTF45'
         MEND
```

`UA00046`:

`labs/m06/mcs/UA00046.mcs` - member `UA00046` - verified: no

```text
++PTF(UA00046) .
++VER(Z038) FMID(JXYZ112) PRE(UA00044) .
++MOD(XYZMOD1) DISTLIB(AXYZMOD) TXLIB(OBJ6B) .
```

Expected result: Zones `TGT2` and `DLB2` and zone set `ZSET6` exist; nine SYSMODs are received with source ID `LABM06`. Nothing is applied.

Verification: Save the output to `labs/expected/M06L02-RCVM06.txt`.

Troubleshooting: If an `ADD` is rejected, the entry already exists: list it and compare. If `HABC100` fails to be received, check that `Z038` is on the global zone entry.

Rollback: `M06L01-RESTOR6`.

### M06-L03: List the product and feature entries

Goal: read the product and feature entries and the assigned source ID.

Prerequisites: M06-L02.

Steps:

1. Run `M06L03-LISTPRD`.

`M06L03-LISTPRD`:

`labs/m06/jcl/M06L03-LISTPRD.jcl` - member `LISTPRD` - verified: no

```jcl
//M06L03L  JOB (ACCT),'SMPE M06 PROD',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LIST ONLY.
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST PRODUCT FEATURE .
  LIST SYSMODS(HABC100,HDEF100,UA00041) .
  LIST SYSMODS(UA00041) MCS .
/*
```

Expected result: `LIST PRODUCT FEATURE` shows `9999-ABC` and `ABCBASE`; `UA00041` shows source IDs `LABM06` and `ABCPUT1`.

Verification: Save to `labs/expected/M06L03-LISTPRD.txt`.

Troubleshooting: No product entry means the second RECEIVE step did not run or was refused; read its `SMPOUT`.

Rollback: Not applicable; the job only lists.

### M06-L04: Resolve conditional requisites

Goal: see a conditional requisite before and after its function is installed, in both orders.

Prerequisites: M06-L02. Run `M06L01-BACKUP6` again.

Steps:

1. Run `M06L04-APPIF42`. `HABC100` is absent, so `UA00042` applies alone.
2. Run `M06L04-CIFCHK`. It only checks: `UA00040` alone is clean; `HABC100` alone should report `UA00043`; with `GROUP` it should be clean.
3. Run `M06L04-INSTABC`.
4. Run `M06L04-APPIF40`. The first check should now ask for `UA00041`; the `GROUP` check and apply follow.

`M06L04-APPIF42`:

`labs/m06/jcl/M06L04-APPIF42.jcl` - member `APPIF42` - verified: no

```jcl
//M06L04A  JOB (ACCT),'SMPE M06 IF42',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* HABC100 IS NOT INSTALLED: THE ++IF IN UA00042 ASKS FOR NOTHING.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00042) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00042) .
  LIST SYSMODS(UA00042,HABC100) .
/*
```

`M06L04-CIFCHK`:

`labs/m06/jcl/M06L04-CIFCHK.jcl` - member `CIFCHK` - verified: no

```jcl
//M06L04C  JOB (ACCT),'SMPE M06 CIF1',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHECK ONLY. STATE 1: UA00040 NEEDS NOTHING. THEN HABC100 ALONE, WHICH
//* SHOULD REPORT THE REQUISITE THAT UA00042 SAVED, AND WITH GROUP.
//CHK40    EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00040) CHECK .
/*
//CHKABC   EXEC SMPPROC
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(HABC100) CHECK .
/*
//CHKGRP   EXEC SMPPROC
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(HABC100) GROUP CHECK .
/*
```

`M06L04-INSTABC`:

`labs/m06/jcl/M06L04-INSTABC.jcl` - member `INSTABC` - verified: no

```jcl
//M06L04I  JOB (ACCT),'SMPE M06 ABC',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* GROUP ADDS UA00043, THE CONDITIONAL REQUISITE OF UA00042.
//CHK      EXEC SMPPROC
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(HABC100) GROUP CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(HABC100) GROUP .
  LIST SYSMODS(HABC100,UA00042,UA00043) .
/*
```

`M06L04-APPIF40`:

`labs/m06/jcl/M06L04-APPIF40.jcl` - member `APPIF40` - verified: no

```jcl
//M06L04B  JOB (ACCT),'SMPE M06 CIF2',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* STATE 2: HABC100 IS INSTALLED. THE FIRST CHECK SHOULD ASK FOR
//* UA00041. THE REAL APPLY RUNS ONLY IF THE GROUP CHECK IS CLEAN.
//CHKONE   EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00040) CHECK .
/*
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00040) GROUP CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00040) GROUP .
  LIST SYSMODS(UA00040,UA00041,HABC100) .
/*
```

Expected result: State 1: `APPLY CHECK` of `UA00040` needs no requisite. State 2: the same check reports the missing `UA00041`, and the `GROUP` run selects it. `HABC100`, `UA00040` to `UA00043` end applied. The `CHKABC` and `CHKONE` steps are expected to fail; the failures are the lesson.

Verification: Save to `labs/expected/M06L04-CIFCHK.txt` and `M06L04-APPIF40.txt`. Note the message IDs.

Troubleshooting: If `HABC100` fails on a missing module, `BLDOBJ6` did not write `OBJ6`. If a link-edit step reports unresolved `XYZSTUB`, check the `XYZCSL` DDDEF.

Rollback: `M06L01-RESTOR6`, or `RESTORE` of the applied, not accepted PTFs with `GROUP`, run with `CHECK` first. Use `RESTOR6` to remove the base function.

### M06-L05: Read CALLLIBS and relink with LINK LMODS

Goal: read the `CALLLIBS` subentry and relink after the callable library changes.

Prerequisites: M06-L04. Run `BACKUP6` again.

Steps:

1. Run `M06L05-LISTLMD`.
2. Run `M06L05-LINKLMD`. It rebuilds the stub and runs `LINK LMODS` with `CHECK`, then for real.

`M06L05-LISTLMD`:

`labs/m06/jcl/M06L05-LISTLMD.jcl` - member `LISTLMD` - verified: no

```jcl
//M06L05L  JOB (ACCT),'SMPE M06 LMOD',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LIST ONLY. ABCLMOD1 SHOULD SHOW CALLLIBS(XYZCSL).
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LIST LMOD(ABCLMOD1,ABCLMOD2) XREF .
  LIST MOD(ABCMOD1,ABCMOD2) XREF .
  LIST DDDEF(XYZCSL,SMPLTS) .
/*
```

`M06L05-LINKLMD`:

`labs/m06/jcl/M06L05-LINKLMD.jcl` - member `LINKLMD` - verified: no

```jcl
//M06L05K  JOB (ACCT),'SMPE M06 LINK',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CHANGE THE STUB OUTSIDE SMP/E, THEN RELINK EVERY LOAD MODULE
//* THAT LISTS XYZCSL IN ITS CALLLIBS SUBENTRY.
//ASM      EXEC PGM=ASMA90,PARM='OBJECT,NODECK'
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SYS1.MACLIB
//SYSUT1   DD UNIT=SYSDA,SPACE=(CYL,(5,5))
//SYSLIN   DD DISP=SHR,DSN=SMPE.LAB.OBJ6(XYZSTUB)
//SYSIN    DD *
XYZSTUB  CSECT
XYZSTUB  AMODE 31
XYZSTUB  RMODE ANY
         SR    15,15
         BR    14
         DC    C'XYZSTUB LEVEL 2'
         END
/*
//LKSTUB   EXEC PGM=IEWL,PARM='NCAL,LIST',COND=(4,LT,ASM)
//SYSPRINT DD SYSOUT=*
//OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SYSLMOD  DD DISP=SHR,DSN=SMPE.LAB.XYZCSL
//SYSLIN   DD *
  INCLUDE OBJ6(XYZSTUB)
  NAME XYZSTUB(R)
/*
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LINK LMODS CALLLIBS(XYZCSL) CHECK .
/*
//LINK     EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  LINK LMODS CALLLIBS(XYZCSL) .
/*
```

Expected result: `ABCLMOD1` shows `CALLLIBS` with `XYZCSL`; `ABCLMOD2` shows none. `LINK LMODS` reports `ABCLMOD1` relinked.

Verification: Save to `labs/expected/M06L05-LISTLMD.txt` and `M06L05-LINKLMD.txt`.

Troubleshooting: No `CALLLIBS` subentry means `++JCLIN` lacked `CALLLIBS` or the step had no `SYSLIB`.

Rollback: `M06L01-RESTOR6` (it restores `XYZCSL` and the libraries).

### M06-L06: Cross-product borrowing

Goal: show a stale borrowed copy and the maintained one.

Prerequisites: M06-L04. Run `BACKUP6` again.

Steps:

1. Run `M06L06-HANDLK6`: the hand link-edit.
2. Run `M06L06-APPUA44`.
3. Run `M06L06-DUMPMOD` and compare the level text in the three load modules.

`M06L06-HANDLK6`:

`labs/m06/jcl/M06L06-HANDLK6.jcl` - member `HANDLK6` - verified: no

```jcl
//M06L06H  JOB (ACCT),'SMPE M06 HAND',CLASS=A,MSGCLASS=H
//* THE PROBLEM: A LINK-EDIT OUTSIDE SMP/E BORROWS XYZMOD1. SMP/E DOES
//* NOT RECORD ABCHAND, SO SERVICE TO XYZMOD1 DOES NOT REACH IT.
//LINK     EXEC PGM=IEWL,PARM='LIST,XREF,LET'
//SYSPRINT DD SYSOUT=*
//OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//AXYZMOD  DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//SYSLMOD  DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD
//SYSLIN   DD *
  INCLUDE OBJ6(ABCMOD2)
  INCLUDE AXYZMOD(XYZMOD1)
  ENTRY ABCMOD2
  NAME ABCHAND(R)
/*
```

`M06L06-APPUA44`:

`labs/m06/jcl/M06L06-APPUA44.jcl` - member `APPUA44` - verified: no

```jcl
//M06L06A  JOB (ACCT),'SMPE M06 UA44',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* EXPECT XYZLMOD1 AND ABCLMOD2 TO BE RELINKED. ABCHAND IS NOT.
//CHK      EXEC SMPPROC
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00044) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00044) .
  LIST MOD(XYZMOD1) XREF .
  LIST SYSMODS(UA00044) .
/*
```

`M06L06-DUMPMOD`:

`labs/m06/jcl/M06L06-DUMPMOD.jcl` - member `DUMPMOD` - verified: no

```jcl
//M06L06D  JOB (ACCT),'SMPE M06 DUMP',CLASS=A,MSGCLASS=H
//* READ ONLY. DUMP THE XYZMOD1 CSECT AND COMPARE THE LEVEL TEXT.
//D1       EXEC PGM=AMASPZAP
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD
//SYSIN    DD *
  DUMPT XYZLMOD1 XYZMOD1
/*
//D2       EXEC PGM=AMASPZAP
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD
//SYSIN    DD *
  DUMPT ABCLMOD2 XYZMOD1
/*
//D3       EXEC PGM=AMASPZAP
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD
//SYSIN    DD *
  DUMPT ABCHAND XYZMOD1
/*
```

Expected result: `XYZLMOD1` and `ABCLMOD2` contain `XYZMOD1 LEVEL UA00044`; `ABCHAND` still holds the earlier level. `LIST MOD(XYZMOD1) XREF` names the first two only.

Verification: Save the dumps and the list to `labs/expected/M06L06-DUMPMOD.txt`.

Troubleshooting: If `ABCLMOD2` is not listed, `HABC100` JCLIN did not include `XYZMOD1`: check the `INCLUDE AXYZMOD` line.

Rollback: `RESTORE CHECK` then `RESTORE SELECT(UA00044)`, or `RESTOR6`. Delete `ABCHAND` if you keep the rest.

### M06-L07: Install a product in TGT2 and run REPORT CROSSZONE

Goal: install `HDEF100` in `TGT2` and resolve the cross-zone requisite that appears.

Prerequisites: M06-L04 (`UA00040` applied). Run `BACKUP6` again.

Steps:

1. Run `M06L07-INSTDEF`.
2. Run `M06L07-XZRPT` and read the report and `SMPPUNCH`.
3. Confirm that the report names `UA00045` for `TGT2`.
4. Run `M06L07-XZAPP`.
5. Run `M06L07-XZRPT` again.

`M06L07-INSTDEF`:

`labs/m06/jcl/M06L07-INSTDEF.jcl` - member `INSTDEF` - verified: no

```jcl
//M06L07I  JOB (ACCT),'SMPE M06 DEF',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* INSTALL HDEF100 INTO THE SECOND TARGET ZONE, TGT2.
//CHK      EXEC SMPPROC
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  APPLY SELECT(HDEF100) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  APPLY SELECT(HDEF100) .
  LIST SYSMODS .
  LIST LMOD(DEFLMOD1) XREF .
/*
```

`M06L07-XZRPT`:

`labs/m06/jcl/M06L07-XZRPT.jcl` - member `XZRPT` - verified: no

```jcl
//M06L07R  JOB (ACCT),'SMPE M06 XZ',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REPORT ONLY. SMPPUNCH RECEIVES THE SUGGESTED APPLY COMMANDS.
//RPT      EXEC SMPPROC
//SMP.SMPPUNCH DD SYSOUT=*
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REPORT CROSSZONE ZONESET(ZSET6) .
/*
```

`M06L07-XZAPP`:

`labs/m06/jcl/M06L07-XZAPP.jcl` - member `XZAPP` - verified: no

```jcl
//M06L07A  JOB (ACCT),'SMPE M06 XZAP',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* INSTALL THE CROSS-ZONE REQUISITE THAT THE REPORT NAMED IN TGT2.
//* COMPARE THE SYSMOD ID WITH THE SMPPUNCH OUTPUT BEFORE SUBMITTING.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  APPLY SELECT(UA00045) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  APPLY SELECT(UA00045) .
  LIST SYSMODS .
/*
```

Expected result: The first report shows `UA00045` missing in `TGT2` because of `UA00040` in `TGT1`, with a punched `APPLY`. After `XZAPP` the second report no longer lists it.

Verification: Save both reports to `labs/expected/M06L07-XZRPT.txt`.

Troubleshooting: An empty report: check that `UA00040` is applied in `TGT1` and that `ZSET6` names both zones. `DEFLMOD1` may end with an unresolved reference to `XYZMOD1`; M06-L08 resolves it.

Rollback: `M06L01-RESTOR6`.

### M06-L08: Cross-zone borrowing

Goal: make SMP/E maintain a module borrowed across zones.

Prerequisites: M06-L06 and M06-L07. Run `BACKUP6` again.

Steps:

1. Run `M06L08-HANDLK7`: a hand-built copy for comparison.
2. Run `M06L08-LINKMOD`.
3. Run `M06L08-APPUA46`.
4. Run `M06L08-DUMPXZ`.

`M06L08-HANDLK7`:

`labs/m06/jcl/M06L08-HANDLK7.jcl` - member `HANDLK7` - verified: no

```jcl
//M06L08H  JOB (ACCT),'SMPE M06 HND2',CLASS=A,MSGCLASS=H
//* THE PROBLEM: A LINK-EDIT OUTSIDE SMP/E BORROWS XYZMOD1. SMP/E DOES
//* NOT RECORD DEFHAND, SO SERVICE TO XYZMOD1 DOES NOT REACH IT.
//LINK     EXEC PGM=IEWL,PARM='LIST,XREF,LET'
//SYSPRINT DD SYSOUT=*
//OBJ6     DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//AXYZMOD  DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//SYSLMOD  DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD
//SYSLIN   DD *
  INCLUDE OBJ6(DEFMOD1)
  INCLUDE AXYZMOD(XYZMOD1)
  ENTRY DEFMOD1
  NAME DEFHAND(R)
/*
```

`M06L08-LINKMOD`:

`labs/m06/jcl/M06L08-LINKMOD.jcl` - member `LINKMOD` - verified: no

```jcl
//M06L08K  JOB (ACCT),'SMPE M06 XZLK',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* THE SOLUTION: LINK MODULE RECORDS THE BORROWING IN BOTH ZONES.
//* LINK MODULE HAS NO CHECK OPERAND. ROLLBACK IS M06L01-RESTOR6.
//UCL      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  UCLIN .
  REP TARGETZONE(TGT2) XZLINK(AUTOMATIC) .
  ENDUCL .
/*
//LINK     EXEC SMPPROC,COND=(4,LT,UCL.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  LINK MODULE(XYZMOD1) FROMZONE(TGT1) INTOLMOD(DEFLMOD1) .
  LIST TARGETZONE .
  LIST LMOD(DEFLMOD1) XREF .
  SET BDY(TGT1) .
  LIST TARGETZONE .
  LIST MOD(XYZMOD1) XREF .
/*
```

`M06L08-APPUA46`:

`labs/m06/jcl/M06L08-APPUA46.jcl` - member `APPUA46` - verified: no

```jcl
//M06L08A  JOB (ACCT),'SMPE M06 UA46',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* EXPECT XYZLMOD1, ABCLMOD2 AND, ACROSS ZONES, DEFLMOD1 RELINKED.
//CHK      EXEC SMPPROC
//SMP.OBJ6B    DD DISP=SHR,DSN=SMPE.LAB.OBJ6B
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00046) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.OBJ6B    DD DISP=SHR,DSN=SMPE.LAB.OBJ6B
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00046) .
  LIST MOD(XYZMOD1) XREF .
/*
```

`M06L08-DUMPXZ`:

`labs/m06/jcl/M06L08-DUMPXZ.jcl` - member `DUMPXZ` - verified: no

```jcl
//M06L08D  JOB (ACCT),'SMPE M06 DMP2',CLASS=A,MSGCLASS=H
//* READ ONLY. DUMP THE XYZMOD1 CSECT AND COMPARE THE LEVEL TEXT.
//D1       EXEC PGM=AMASPZAP
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD
//SYSIN    DD *
  DUMPT DEFLMOD1 XYZMOD1
/*
//D2       EXEC PGM=AMASPZAP
//SYSPRINT DD SYSOUT=*
//SYSLIB   DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD
//SYSIN    DD *
  DUMPT DEFHAND XYZMOD1
/*
```

Expected result: `DEFLMOD1` contains `XYZMOD1 LEVEL UA00046`; `DEFHAND` does not. The lists show the `XZLMOD`, `XZMOD` and `TIEDTO` subentries.

Verification: Save to `labs/expected/M06L08-LINKMOD.txt` and `M06L08-DUMPXZ.txt`.

Troubleshooting: If `DEFLMOD1` was not relinked, check `XZLINK` on the `TGT2` target zone entry and the `SDEFLOAD` DDDEF.

Rollback: `M06L01-RESTOR6`.

### M06-L09: Export, import, rename and delete a zone

Goal: clone, rename and delete a zone without touching a working zone.

Prerequisites: M06-L07. Run `BACKUP6` again.

Steps:

1. Run `M06L09-ZONEEXP`.
2. Run `M06L09-ZONEIMP`.
3. Run `M06L09-ZONEREN`.
4. Run `M06L09-ZONEDEL`.
5. List the global zone. If `TGT3` or `TGT4` remains in `ZONEINDEX`, remove it with `UCLIN` `DEL GLOBALZONE ZONEINDEX((name)) .`

`M06L09-ZONEEXP`:

`labs/m06/jcl/M06L09-ZONEEXP.jcl` - member `ZONEEXP` - verified: no

```jcl
//M06L09E  JOB (ACCT),'SMPE M06 ZEXP',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* SAVE TGT2 TO A SEQUENTIAL DATA SET. THE SOURCE ZONE IS NOT CHANGED.
//* REPLACE &VOL.
//EXP      EXEC SMPPROC
//SMP.ZEXP     DD DSN=SMPE.LAB.ZEXP6,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(2,2)),
//            RECFM=VB,LRECL=32756,BLKSIZE=32760
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  ZONEEXPORT(TGT2) OUTFILE(ZEXP) .
/*
```

`M06L09-ZONEIMP`:

`labs/m06/jcl/M06L09-ZONEIMP.jcl` - member `ZONEIMP` - verified: no

```jcl
//M06L09I  JOB (ACCT),'SMPE M06 ZIMP',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LOAD THE EXPORT INTO A NEW ZONE, TGT3. TGT2 IS NOT CHANGED.
//IDX      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  UCLIN .
  ADD GLOBALZONE
      ZONEINDEX((TGT3,SMPE.LAB.CSI,TARGET)) .
  ENDUCL .
/*
//IMP      EXEC SMPPROC,COND=(4,LT,IDX.SMP)
//SMP.ZEXP     DD DISP=SHR,DSN=SMPE.LAB.ZEXP6
//SMP.SMPCNTL  DD *
  SET BDY(TGT3) .
  ZONEIMPORT(TGT2) INFILE(ZEXP) INTO(TGT3) RELATED(DLB2) .
  LIST SYSMODS .
/*
```

`M06L09-ZONEREN`:

`labs/m06/jcl/M06L09-ZONEREN.jcl` - member `ZONEREN` - verified: no

```jcl
//M06L09R  JOB (ACCT),'SMPE M06 ZREN',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RENAME THE COPY. ROLLBACK: RENAME IT BACK, OR RUN RESTOR6.
//REN      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  ZONERENAME(TGT3) TO(TGT4) RELATED(DLB2) .
  LIST GLOBALZONE .
  SET BDY(TGT4) .
  LIST SYSMODS .
/*
```

`M06L09-ZONEDEL`:

`labs/m06/jcl/M06L09-ZONEDEL.jcl` - member `ZONEDEL` - verified: no

```jcl
//M06L09D  JOB (ACCT),'SMPE M06 ZDEL',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* DELETE ONLY THE COPY, TGT4. ROLLBACK: IMPORT THE EXPORT AGAIN.
//DEL      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT4) .
  ZONEDELETE(TGT4) .
  SET BDY(GLOBAL) .
  LIST GLOBALZONE .
/*
```

Expected result: `TGT4` holds the entries of `TGT2` after the rename and is gone after the delete. `TGT2` is unchanged.

Verification: Save the lists to `labs/expected/M06L09-ZONE.txt`.

Troubleshooting: If the import is refused, check that the `ZONEINDEX` for `TGT3` was added and that the zone is empty. Do not install into the clone: its DDDEFs point to `TGT2` libraries.

Rollback: Rename: run `ZONERENAME` in the other direction. Delete: import `SMPE.LAB.ZEXP6` again. Fallback `RESTOR6`, then delete `SMPE.LAB.ZEXP6`.

### M06-L10: Run GENERATE and CLEANUP

Goal: see what `GENERATE` writes and what `CLEANUP` deletes.

Prerequisites: M06-L08. Run `BACKUP6` again.

Steps:

1. Copy `M06L10-JOBCARD6` to `SMPE.LAB.SMPCNTL(JOBCARD6)`.
2. Run `M06L10-GENER6`. Read `SMPPUNCH`. Do not submit it.
3. Run `M06L10-CLEAN6` and compare the member lists.

`M06L10-JOBCARD6`:

`labs/m06/jcl/M06L10-JOBCARD6.jcl` - member `JOBCARD6` - verified: no

```jcl
//GEN      JOB (ACCT),'GENERATED',CLASS=A,MSGCLASS=H,TYPRUN=HOLD
```

`M06L10-GENER6`:

`labs/m06/jcl/M06L10-GENER6.jcl` - member `GENER6` - verified: no

```jcl
//M06L10G  JOB (ACCT),'SMPE M06 GEN',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* GENERATE WRITES JCL TO SMPPUNCH. DO NOT SUBMIT THE OUTPUT.
//* COPY THE JOBCARD6 FILE TO SMPE.LAB.SMPCNTL(JOBCARD6) FIRST.
//GEN      EXEC SMPPROC
//SMP.JOBLIB6  DD DISP=SHR,DSN=SMPE.LAB.SMPCNTL
//SMP.SMPPUNCH DD SYSOUT=*
//SMP.SMPCNTL  DD *
  SET BDY(TGT2) .
  GENERATE JOBCARD(JOBLIB6,JOBCARD6) FORFMID(HDEF100) .
/*
```

`M06L10-CLEAN6`:

`labs/m06/jcl/M06L10-CLEAN6.jcl` - member `CLEAN6` - verified: no

```jcl
//M06L10C  JOB (ACCT),'SMPE M06 CLN',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* CLEANUP DELETES ENTRIES FROM SMPMTS, SMPSTS, SMPSCDS AND SMPLTS.
//* IT HAS NO CHECK OPERAND. RUN BACKUP6 FIRST. ROLLBACK IS RESTOR6.
//BEFORE   EXEC PGM=IKJEFT01
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *
  LISTDS 'SMPE.LAB.SMPMTS' MEMBERS
  LISTDS 'SMPE.LAB.SMPSTS' MEMBERS
  LISTDS 'SMPE.LAB.SMPSCDS' MEMBERS
/*
//CLN      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  CLEANUP .
/*
//AFTER    EXEC PGM=IKJEFT01
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *
  LISTDS 'SMPE.LAB.SMPMTS' MEMBERS
  LISTDS 'SMPE.LAB.SMPSTS' MEMBERS
  LISTDS 'SMPE.LAB.SMPSCDS' MEMBERS
/*
```

Expected result: `SMPPUNCH` holds jobs for the `HDEF100` libraries. `CLEANUP` ends without error; it may delete nothing.

Verification: Save to `labs/expected/M06L10-GENER6.txt` and `M06L10-CLEAN6.txt`.

Troubleshooting: If `GENERATE` reports a missing DDDEF, add it for the named library in `TGT2`.

Rollback: `GENERATE` needs none. `CLEANUP`: `M06L01-RESTOR6`.

---

## Review questions

1. When does a `REQ` on `++IF` take effect, and when does it not?
2. Why does the order of installing `UA00042` and `HABC100` not matter for the result?
3. What does `REPORT CROSSZONE` change, and what does it write to `SMPPUNCH`?
4. Why is `ABCHAND` stale after `UA00044` when `ABCLMOD2` is not?
5. Why can JCLIN not solve the borrowing by `DEFLMOD1`?
6. What happens to `DEFLMOD1` after service in `TGT1` if `XZLINK` is `DEFERRED`?
7. When is a `SYSLIB` DD in JCLIN ignored?
8. Why does `SMPLTS` hold a version linked with `NCAL`?
9. After a callable library is serviced, which command relinks the affected load modules?
10. Why must you not install into the zone cloned in M06-L09?
11. What do `GENERATE` and `CLEANUP` each change?
12. What does a `FEATURE` entry tell you, and what does it not?

---

## Sources

- [SMP/E for z/OS Reference (SA23-2276): ++IF, ++JCLIN, ++PRODUCT, ++FEATURE, ++ASSIGN](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3rf01.pdf) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E for z/OS Commands (SA23-2275): APPLY, LINK LMODS, GENERATE, CLEANUP, zone commands](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3cm01.pdf) - z/OS 2.1 (archived; read in part)
- [SMP/E for z/OS Commands: APPLY operands, including BYPASS(IFREQ) and BYPASS(XZIFREQ)](https://www.ibm.com/docs/en/SSLTBW_3.1.0/pdf/gim1000_v3r1.pdf) - z/OS 3.1
- [SMP/E for z/OS User’s Guide (SA23-2277): LINK MODULE, cross-zone processing, borrowing, SYSGEN, zones](https://www.ibm.com/docs/en/SSLTBW_2.4.0/pdf/gim3000_v2r4.pdf) - z/OS 2.4 (read in part)
- [SMP/E for z/OS User’s Guide: cross-zone requisite report](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim3000/xzrxzr.htm) - z/OS 2.1 (archived; recheck against current release)
- [IMS documentation: ACCEPT without APPLY, pregeneration mode (ZONEDELETE and CLEANUP usage)](https://www.ibm.com/docs/en/ims/15.4.0?topic=system-accept-without-apply-pregeneration-mode) - IMS 15.4
