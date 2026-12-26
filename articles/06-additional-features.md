---
module: 6
title: Additional SMP/E Features
status: draft
smpe_release: SMP/E V3R7 (z/OS 3.2 documentation, SA23-2277-70)
last_verified: null
unverified_topics:
- The conditional requisite relationship
- The REPORT CROSSZONE command
- "Cross zone 'borrowing' - the problem, the solution"
- Callable services support
- Processing SYS1B in JCLIN
- Installing LMODs that use CALLLIBS
- The zone management commands
- The GENERATE command
- The CLEANUP command
- Descriptive MCS statements
- Product and feature entries
objectives:
- Understand the major configuration and control options available in SMP/E
- Install products and service in a z/OS environment
- Interpreting SMP/E output
- Resolve maintenance conflicts using appropriate SMP/E reports
- Correctly handle missing prerequisite, requisite, and conditional requisite conditions
- Correctly install products and service in a cross-zone environment
subtopics:
- The conditional requisite relationship
- The REPORT CROSSZONE command
- "Cross product 'borrowing' - the problem, the solution"
- "Cross zone 'borrowing' - the problem, the solution"
- Callable services support
- Processing SYS1B in JCLIN
- CALLLIBS in LMOD element entries
- Installing LMODs that use CALLLIBS
- The zone management commands
- Installing SYSGEN and SMP/E products
- The GENERATE command
- The CLEANUP command
- Descriptive MCS statements
- Product and feature entries
labs:
- id: M06-L01
  title: Back up the environment and confirm the entry state
  depends_on:
  - M05-L11
- id: M06-L02
  title: Build the Module 6 environment and receive the SYSMODs
  depends_on:
  - M06-L01
- id: M06-L03
  title: List the product and feature entries
  depends_on:
  - M06-L02
- id: M06-L04
  title: Resolve conditional requisites
  depends_on:
  - M06-L02
- id: M06-L05
  title: Read CALLLIBS and relink with LINK LMODS
  depends_on:
  - M06-L04
- id: M06-L06
  title: Cross-product borrowing
  depends_on:
  - M06-L04
- id: M06-L07
  title: Install a product in TGT2 and run REPORT CROSSZONE
  depends_on:
  - M06-L04
- id: M06-L08
  title: Cross-zone borrowing
  depends_on:
  - M06-L06
  - M06-L07
- id: M06-L09
  title: Export, import, rename and delete a zone
  depends_on:
  - M06-L07
- id: M06-L10
  title: Run GENERATE and CLEANUP
  depends_on:
  - M06-L08
sources:
- title: 'SMP/E for z/OS Reference (SA23-2276): ++IF, ++JCLIN, ++PRODUCT, ++FEATURE, ++ASSIGN'
  url: https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3rf01.pdf
  release: z/OS 2.1 (archived; recheck against current release)
- title: 'SMP/E for z/OS Commands (SA23-2275): APPLY, LINK LMODS, GENERATE, CLEANUP, zone commands'
  url: https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/pdf/gim3cm01.pdf
  release: z/OS 2.1 (archived; read in part)
- title: 'SMP/E for z/OS Commands: APPLY operands, including BYPASS(IFREQ) and BYPASS(XZIFREQ)'
  url: https://www.ibm.com/docs/en/SSLTBW_3.1.0/pdf/gim1000_v3r1.pdf
  release: z/OS 3.1
- title: 'SMP/E for z/OS User’s Guide (SA23-2277): LINK MODULE, cross-zone processing, borrowing, SYSGEN, zones'
  url: https://www.ibm.com/docs/en/SSLTBW_2.4.0/pdf/gim3000_v2r4.pdf
  release: z/OS 2.4 (read in part)
- title: 'SMP/E for z/OS User’s Guide: cross-zone requisite report'
  url: https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim3000/xzrxzr.htm
  release: z/OS 2.1 (archived; recheck against current release)
- title: 'IMS documentation: ACCEPT without APPLY, pregeneration mode (ZONEDELETE and CLEANUP usage)'
  url: https://www.ibm.com/docs/en/ims/15.4.0?topic=system-accept-without-apply-pregeneration-mode
  release: IMS 15.4
---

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

<!-- include: labs/m06/mcs/PRODABC.mcs -->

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

<!-- include: labs/m06/jcl/M06L01-ALLOC6.jcl -->

`M06L01-BACKUP6`:

<!-- include: labs/m06/jcl/M06L01-BACKUP6.jcl -->

`M06L01-STATE6`:

<!-- include: labs/m06/jcl/M06L01-STATE6.jcl -->

`M06L01-RESTOR6`:

<!-- include: labs/m06/jcl/M06L01-RESTOR6.jcl -->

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

<!-- include: labs/m06/uclin/M06L02-ZONES6.smpcntl -->

`M06L02-DDDEF6`:

<!-- include: labs/m06/uclin/M06L02-DDDEF6.smpcntl -->

`M06L02-UCL6`:

<!-- include: labs/m06/jcl/M06L02-UCL6.jcl -->

`M06L02-BLDOBJ6`:

<!-- include: labs/m06/jcl/M06L02-BLDOBJ6.jcl -->

`M06L02-RCVM06`:

<!-- include: labs/m06/jcl/M06L02-RCVM06.jcl -->

`HABC100`:

<!-- include: labs/m06/mcs/HABC100.mcs -->

`HDEF100`:

<!-- include: labs/m06/mcs/HDEF100.mcs -->

`UA00040`:

<!-- include: labs/m06/mcs/UA00040.mcs -->

`UA00041`:

<!-- include: labs/m06/mcs/UA00041.mcs -->

`UA00042`:

<!-- include: labs/m06/mcs/UA00042.mcs -->

`UA00043`:

<!-- include: labs/m06/mcs/UA00043.mcs -->

`UA00044`:

<!-- include: labs/m06/mcs/UA00044.mcs -->

`UA00045`:

<!-- include: labs/m06/mcs/UA00045.mcs -->

`UA00046`:

<!-- include: labs/m06/mcs/UA00046.mcs -->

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

<!-- include: labs/m06/jcl/M06L03-LISTPRD.jcl -->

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

<!-- include: labs/m06/jcl/M06L04-APPIF42.jcl -->

`M06L04-CIFCHK`:

<!-- include: labs/m06/jcl/M06L04-CIFCHK.jcl -->

`M06L04-INSTABC`:

<!-- include: labs/m06/jcl/M06L04-INSTABC.jcl -->

`M06L04-APPIF40`:

<!-- include: labs/m06/jcl/M06L04-APPIF40.jcl -->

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

<!-- include: labs/m06/jcl/M06L05-LISTLMD.jcl -->

`M06L05-LINKLMD`:

<!-- include: labs/m06/jcl/M06L05-LINKLMD.jcl -->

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

<!-- include: labs/m06/jcl/M06L06-HANDLK6.jcl -->

`M06L06-APPUA44`:

<!-- include: labs/m06/jcl/M06L06-APPUA44.jcl -->

`M06L06-DUMPMOD`:

<!-- include: labs/m06/jcl/M06L06-DUMPMOD.jcl -->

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

<!-- include: labs/m06/jcl/M06L07-INSTDEF.jcl -->

`M06L07-XZRPT`:

<!-- include: labs/m06/jcl/M06L07-XZRPT.jcl -->

`M06L07-XZAPP`:

<!-- include: labs/m06/jcl/M06L07-XZAPP.jcl -->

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

<!-- include: labs/m06/jcl/M06L08-HANDLK7.jcl -->

`M06L08-LINKMOD`:

<!-- include: labs/m06/jcl/M06L08-LINKMOD.jcl -->

`M06L08-APPUA46`:

<!-- include: labs/m06/jcl/M06L08-APPUA46.jcl -->

`M06L08-DUMPXZ`:

<!-- include: labs/m06/jcl/M06L08-DUMPXZ.jcl -->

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

<!-- include: labs/m06/jcl/M06L09-ZONEEXP.jcl -->

`M06L09-ZONEIMP`:

<!-- include: labs/m06/jcl/M06L09-ZONEIMP.jcl -->

`M06L09-ZONEREN`:

<!-- include: labs/m06/jcl/M06L09-ZONEREN.jcl -->

`M06L09-ZONEDEL`:

<!-- include: labs/m06/jcl/M06L09-ZONEDEL.jcl -->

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

<!-- include: labs/m06/jcl/M06L10-JOBCARD6.jcl -->

`M06L10-GENER6`:

<!-- include: labs/m06/jcl/M06L10-GENER6.jcl -->

`M06L10-CLEAN6`:

<!-- include: labs/m06/jcl/M06L10-CLEAN6.jcl -->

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

<!-- sources -->
