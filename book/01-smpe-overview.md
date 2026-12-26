
# Module 1: SMP/E Overview

## Module goals

After this module you can:

- Explain what SMP/E is and the problem it solves.
- Describe how a product, a SYSMOD, and an element relate.
- Identify the SMP/E database data sets and what each holds.
- Trace a SYSMOD through RECEIVE, APPLY, ACCEPT, RESTORE, and REJECT.
- Choose between a single-CSI and multiple-CSI structure.
- Invoke SMP/E from JCL and interpret the basic output.

Course objectives covered: what SMP/E is and how it works, the installation process, configuration and control options (introduction), interpreting output (introduction).

Conventions used in all examples: high-level qualifier `SMPE.LAB`, zones `GLOBAL`, `TGT1`, `DLB1`, SREL `Z038`, fictional product FMID `HXYZ110`. Replace `&VOL` and the job card with site values. Every code file used by this module is listed in `labs/manifest.json` with its verification status; the status is printed under each file below. A file marked `verified: no` has not been run on a z/OS system and must be validated against the current SMP/E User's Guide and Commands book before use.

---

## What is System Modification Program Extended?

SMP/E (System Modification Program Extended) is the z/OS tool for installing software and maintenance and tracking what was installed. The program is `GIMSMP`. It does three jobs:

1. Installs: it puts product code and service into the correct libraries using the correct utilities.
2. Controls: it checks that a change is compatible with what is already installed (prerequisites, requisites, supersedes, holds).
3. Tracks: it records every change in a database so that any element's level and origin can be determined and, within limits, backed out.

Without SMP/E, a system programmer would have to know which library holds each module, which fix supersedes which, and which fix was installed on which date. SMP/E stores that knowledge.

```mermaid
flowchart LR
    V[Vendor or IBM package] -->|SYSMODs and HOLDDATA| S[SMP/E]
    S -->|installs| T[Target libraries - running system]
    S -->|installs| D[Distribution libraries - backup copy]
    S -->|records| C[(CSI and other SMP/E data sets)]
    C -->|reports and queries| P[System programmer]
```

Analogy used by IBM: the CSI is a library card catalog, the target and distribution libraries are the shelves, and zones are the drawers of the catalog.

SMP/E-managed software is installed in two copies on purpose:

| Library type | Purpose | Tracked in |
|---|---|---|
| Target libraries | Used at run time by the system | Target zone |
| Distribution libraries (DLIBs) | Pristine, tested copy used as the source for rebuilding and restoring | Distribution zone |

---

## What makes a product?

SMP/E has no single "product" object that is mandatory. A product is a set of elements that SMP/E installs through one or more function SYSMODs, identified by their FMIDs (function modification identifiers).

```mermaid
flowchart TD
    P[Product - for example XYZ] --> F1[Base function FMID HXYZ110]
    P --> F2[Dependent function FMID JXYZ111 - requires HXYZ110]
    F1 --> E1[MOD elements]
    F1 --> E2[MAC elements]
    F1 --> E3[SRC elements]
    F1 --> E4[DATA / HFS / other elements]
    F2 --> E5[Elements for the optional feature]
```

Key terms:

| Term | Meaning |
|---|---|
| FMID | The function SYSMOD ID that introduced an element. Service SYSMODs name the FMID they apply to (`++VER ... FMID(...)`). |
| Base function | A function SYSMOD that stands alone (for example a product's base code). |
| Dependent function | A function SYSMOD that requires a base function and adds to or extends it. |
| Product / feature entries | Optional descriptive entries (`++PRODUCT`, `++FEATURE`) that group FMIDs for reporting and ordering. Covered in Module 6. |
| SREL | System release the code is built for (for example `Z038` for z/OS). Zones are tied to an SREL so SMP/E can reject mismatched software. |

Practical consequences:

- A fix is not installed against "the product" but against an FMID.
- There is no single "uninstall" command. A function is removed when another function that names it on `++VER DELETE` is installed (Module 3); `RESTORE` can back out a function only while it is not accepted.

---

## SMP/E elements

An element is the smallest unit SMP/E tracks and installs. SMP/E assigns each installed element a type.

| Element type | MCS | Typical content | Typical library |
|---|---|---|---|
| MOD | `++MOD` | Object module | Distribution library (e.g. `AXYZMOD`), then link-edited into an LMOD in a target library |
| LMOD | built from JCLIN | Load module produced by linking MODs | Target library (e.g. `SYS1.LINKLIB`) |
| MAC | `++MAC` | Assembler macro | Macro library |
| SRC | `++SRC` | Source (e.g. sample code) | Source library |
| DATA | `++DATA` | Non-program data | Data library |
| PROGRAM | `++PROGRAM` | Executable that is not link-edited by SMP/E | Program library |
| HFS / zFS path elements | `++HFS`, `++JAR`, etc. | Files in the z/OS UNIX file system | UNIX path |
| Updates | `++MACUPD`, `++SRCUPD`, `++ZAP` | Changes to existing MAC, SRC, MOD elements | Same as base element |

A key relationship: MODs live in the distribution library as object code; LMODs exist only in the target. JCLIN (Module 3) tells SMP/E which MODs are link-edited into which LMOD and into which target library.

```mermaid
flowchart LR
    M1[MOD XYZA] --> L[LMOD XYZLOAD]
    M2[MOD XYZB] --> L
    L --> TL[(Target library - e.g. SYS1.LINKLIB)]
    M1 --> DL[(DLIB - AXYZMOD)]
    M2 --> DL
```

---

## How products are packaged

Products and service arrive as SYSMODs, written as modification control statements (MCS) plus modification text. IBM packaging forms:

| Form | Description |
|---|---|
| Inline | MCS statements followed immediately by the element text (typical for small PTFs and the labs here). |
| RELFILE packaging | MCS in one file, element data in separate relative files (`RELFILE(n)`), typical for products and ServerPac. |
| TXLIB / SMPTLIB | Text kept in a library; SMP/E copies it into the temporary library `SMPTLIB` at RECEIVE. |
| Hold data | `++HOLD` statements shipped separately (HOLDDATA) with service. |

How IBM delivers (details in Module 7):

| Delivery | Content | Install method |
|---|---|---|
| ServerPac | z/OS or a subsystem as a z/OSMF portable software instance, with service integrated | z/OSMF |
| CBPDO | Products and service, not integrated | RECEIVE-APPLY-ACCEPT |
| RSU | Recommended Service Upgrade, a tested service level | RECEIVE-APPLY-ACCEPT |
| Individual PTFs and APARs | The fixes you name | RECEIVE-APPLY-ACCEPT |
| `RECEIVE ORDER` | PTFs and HOLDDATA retrieved from IBM servers | RECEIVE-APPLY-ACCEPT |
| ESO | Older term (Expanded Service Option), service only; see Module 7 | RECEIVE-APPLY-ACCEPT |

```mermaid
flowchart TD
    A[SYSMOD package] --> B{Element text location}
    B -->|inline in MCS| C[SMPPTFIN]
    B -->|RELFILEs| D[SMPPTFIN + RELFILE data sets or tape files]
    B -->|library| E[TXLIB data sets]
    C --> R[RECEIVE]
    D --> R
    E --> R
    H[HOLDDATA] --> R
```

Example of the shape of a small packaged function (inline text):

```
++FUNCTION(HXYZ110) .
++VER(Z038) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC1 &P1
&NAME    DC    CL8'&P1'
         MEND
```

---

## System modifications

A system modification is a SYSMOD. Each SYSMOD has a seven-character ID, which SMP/E also records as the RMID (replacement modification ID) on every element it installs or replaces.

There are four SYSMOD types:

| Type | MCS header | Purpose |
|---|---|---|
| FUNCTION | `++FUNCTION(fmid)` | Introduces a new product or feature (new elements) |
| PTF | `++PTF(id)` | Preventive service; fixes a problem and is distributed to everyone |
| APAR | `++APAR(id)` | Corrective service; a fix for one customer's problem, pending a PTF |
| USERMOD | `++USERMOD(id)` | Site-specific customization of an element |

```mermaid
flowchart TD
    FN[FUNCTION - introduces elements] --> PTF[PTF - preventive fix]
    FN --> APAR[APAR - corrective fix]
    FN --> UM[USERMOD - local customization]
    PTF -. may supersede .-> PTF2[Later PTF]
    UM -. may need re-work after .-> PTF
```

All non-function SYSMODs depend on the function that introduced the element they change. That dependence is declared in the `++VER` statement:

```
++PTF(UA00001) .
++VER(Z038) FMID(HXYZ110) PRE(UA00000) .
```

Relationships a SYSMOD can declare (full treatment in Module 5):

| Relationship | Statement | Effect |
|---|---|---|
| Prerequisite | `PRE` | The named SYSMOD must be installed first or in the same run |
| Requisite | `REQ` | The named SYSMOD must also be installed (any order) |
| Conditional requisite | `++IF` | Requirement only applies if another FMID is installed |
| Supersede | `SUP` | This SYSMOD replaces the named one |
| Negative prerequisite | `NPRE` | The named function must not be installed (functions only) |
| Hold | `++HOLD` | Special processing, known error or fix category; blocks install until resolved (a fix category hold only when that category is selected) |

---

## SMP/E database

The SMP/E database is a set of data sets, each with a defined role.

| Data set | DD | Format | Contents |
|---|---|---|---|
| CSI | `SMPCSI` | VSAM KSDS | Zones and their entries: global, target, distribution |
| PTS | `SMPPTS` | PDSE or PDS | Primary SYSMOD store: MCS and element text of received SYSMODs |
| SCDS | `SMPSCDS` | PDS/PDSE | Save control data set: backup of target-zone entries made during APPLY, used by RESTORE |
| MTS | `SMPMTS` | PDS/PDSE | Macro temporary store: macros installed by APPLY that have no other target macro library |
| STS | `SMPSTS` | PDS/PDSE | Source temporary store: source installed by APPLY that has no other target source library |
| LTS | `SMPLTS` | PDS/PDSE, load library | Load module temporary store: base versions of load modules that use `CALLLIBS` (Module 6) |
| LOG | `SMPLOG`, `SMPLOGA` | Sequential | Record of commands and updates |
| SMPTLIB | `SMPTLIB` | PDS/PDSE | Temporary libraries holding RELFILE text from RECEIVE |
| Work files | `SMPWRK1`-`SMPWRK6` | Temporary | Scratch space |
| Reports/output | `SMPOUT`, `SMPRPT`, `SMPLIST`, `SMPSNAP`, `SMPDEBUG` | SYSOUT | Messages, reports, listings, dumps |

```mermaid
flowchart TD
    subgraph Database
      CSI[(CSI - zones and entries)]
      PTS[(PTS - SYSMOD text)]
      SCDS[(SCDS - APPLY backup)]
      MTS[(MTS / STS / LTS - temporary stores)]
      LOG[(SMPLOG)]
    end
    RCV[RECEIVE] --> PTS
    RCV --> CSI
    APL[APPLY] --> SCDS
    APL --> MTS
    APL --> CSI
    ACC[ACCEPT] --> CSI
    ACC --> LOG
```

---

## Receiving a SYSMOD

RECEIVE stages a SYSMOD and its HOLDDATA into SMP/E's own data sets. It does not touch the target or distribution libraries.

What RECEIVE does:

1. Reads MCS (and RELFILEs) from `SMPPTFIN`, `SMPHOLD`, or a tape/data set.
2. Stores the MCS and element text in the PTS (or `SMPTLIB` for RELFILE text).
3. Creates a SYSMOD entry in the global zone with status RECEIVED.
4. Creates HOLD entries from HOLDDATA.
5. Optionally assigns a `SOURCEID` so a set of SYSMODs can be selected as a group later.

Command example:

```
SET BDY(GLOBAL) .
RECEIVE SELECT(HXYZ110) .
```

Check what was received:

```
SET BDY(GLOBAL) .
LIST SYSMODS .
```

To remove a SYSMOD that is only RECEIVED: `REJECT`. Detailed RECEIVE operation is Module 2.

---

## Applying, accepting and restoring a SYSMOD

```mermaid
stateDiagram-v2
    [*] --> RECEIVED: RECEIVE
    RECEIVED --> APPLIED: APPLY
    APPLIED --> RECEIVED: RESTORE
    APPLIED --> ACCEPTED: ACCEPT
    RECEIVED --> ACCEPTED: ACCEPT with BYPASS(APPLYCHECK)
    RECEIVED --> [*]: REJECT
    ACCEPTED --> [*]: no SMP/E undo
```

| Command | Zone | Libraries changed | Reversible |
|---|---|---|---|
| `APPLY` | Target | Target libraries | Yes, with `RESTORE` (while not accepted) |
| `ACCEPT` | Distribution | Distribution libraries | No SMP/E command reverses it |
| `RESTORE` | Target | Target libraries | Returns elements to their distribution-zone level |
| `REJECT` | Global | None (removes from PTS and global zone) | n/a |

Standard sequence with check runs:

```
SET BDY(TGT1) .
APPLY SELECT(UA00001) CHECK .
APPLY SELECT(UA00001) .
```

Test the applied change, then:

```
SET BDY(DLB1) .
ACCEPT SELECT(UA00001) CHECK .
ACCEPT SELECT(UA00001) .
```

If the fix proves bad before ACCEPT:

```
SET BDY(TGT1) .
RESTORE SELECT(UA00001) .
```

Why the two-step design: APPLY lets you verify the change in the running system while the distribution libraries and distribution zone still hold the known-good level. ACCEPT makes the new level the known-good baseline.

---

## System Generation

System generation (SYSGEN) is the older MVS process of building a system from stage 1 and stage 2 jobs. SMP/E interacts with it in two ways:

| Case | Handling |
|---|---|
| Products installed by SMP/E | Normal case; no SYSGEN involved |
| Products installed by SYSGEN | Their elements are in target libraries but are not tracked unless defined to SMP/E; the SYSGEN process is replaced for most z/OS elements by SMP/E and installation jobs |

For current z/OS, SYSGEN has been superseded by ServerPac/CBPDO plus SMP/E for the base operating system. The curriculum covers installing SYSGEN products and SMP/E products together in Module 6; at this stage the point to retain is that SMP/E is the single authority for what is in the target libraries, and anything installed outside SMP/E is invisible to its checks.

Verify the specific current SYSGEN statement against the SMP/E User's Guide before teaching beyond this level.

---

## Consolidated Software Inventory

The CSI (consolidated software inventory) is the VSAM key-sequenced data set (`SMPCSI`) that stores the zones. Each zone holds typed entries; each entry describes one object.

| Zone | Contains |
|---|---|
| Global zone | Zone index, SYSMOD entries for received SYSMODs, HOLD entries, global OPTIONS entries, utility entries, DDDEFs for SMP/E's own data sets |
| Target zone | SYSMOD entries for applied SYSMODs, element entries (MOD, LMOD, MAC, SRC, ...), DDDEFs for target libraries |
| Distribution zone | SYSMOD entries for accepted SYSMODs, element entries for distribution libraries, DDDEFs for DLIBs |

Zone limits (IBM): up to 32766 zones can be in one CSI data set.

```mermaid
flowchart TD
    G[Global zone - GLOBAL] -->|ZONEINDEX| T[Target zone - TGT1]
    G -->|ZONEINDEX| D[Distribution zone - DLB1]
    T -->|RELATED| D
    D -->|RELATED| T
    T --> TL[(Target libraries)]
    D --> DL[(Distribution libraries)]
```

Zone definition entries:

| Entry | Role |
|---|---|
| `GLOBALZONE` | Contains global processing options; indexes the other zones |
| `TARGETZONE` | Defines a target zone and names its related distribution zone |
| `DLIBZONE` | Defines a distribution zone |

Bootstrap UCLIN for a single-CSI lab. The CSI is allocated first (see M01-L01).

`labs/m01/uclin/M01L01-ZONES.smpcntl` - member `ZONES` - verified: no

```text
SET BDY(GLOBAL) .
UCLIN .
ADD GLOBALZONE
    SREL(Z038)
    FMID(HXYZ110)
    ZONEINDEX((TGT1,SMPE.LAB.CSI,TARGET),
              (DLB1,SMPE.LAB.CSI,DLIB)) .
ENDUCL .
SET BDY(TGT1) .
UCLIN .
ADD TARGETZONE(TGT1) SREL(Z038) RELATED(DLB1) .
ENDUCL .
SET BDY(DLB1) .
UCLIN .
ADD DLIBZONE(DLB1) SREL(Z038) RELATED(TGT1) .
ENDUCL .
```

Entries are read with `LIST` and updated with `UCLIN`:

```
SET BDY(TGT1) .
LIST MAC .
LIST SYSMODS .
```

---

## CSI configuration option

The CSI structure is a design decision. IBM's User's Guide describes a single-CSI and a multiple-CSI structure with example layouts.

| Structure | Description | When to use |
|---|---|---|
| Single CSI | All zones in one data set | Small installs, labs, or a single system with one target |
| Multiple CSI | Global, target, and distribution zones in separate CSIs, possibly per product or per SREL | Production z/OS, multiple software levels, separate SMP/E ownership, reduced contention |

IBM example structures (names abbreviated):

1. Separate global zone for each subsystem
2. Single CSI for the whole system
3. Master CSI and multiple CSIs
4. Master CSI and a separate CSI for each zone
5. Master CSI and one CSI per SREL

```mermaid
flowchart LR
    subgraph Single_CSI
      A[(CSI)] --- A1[GLOBAL]
      A --- A2[TGT1]
      A --- A3[DLB1]
    end
    subgraph Multi_CSI
      B[(GLOBAL.CSI)] --- B1[GLOBAL]
      C[(TARGET.CSI)] --- C1[TGT1]
      C --- C2[TGT2]
      D[(DLIB.CSI)] --- D1[DLB1]
      B1 -. ZONEINDEX .-> C
      B1 -. ZONEINDEX .-> D
    end
```

Design factors:

- Contention: SMP/E shares CSIs when DDs are coded `DISP=SHR`. Locking is at the data-set level, so work across zones in different CSIs can run in parallel.
- Recovery and size: a zone can be copied with `ZONECOPY` or exported with `ZONEEXPORT`; smaller CSIs are faster to back up and reorganize.
- Catalog: aliases and catalog placement are part of the design; consider a user catalog for SMP/E data sets.
- Reorganization: CSIs need periodic reorganization to reclaim space.

Allocation of a CSI (IDCAMS). The values follow the pattern in the User's Guide section on allocating a CSI; confirm the control interval sizes and space against the current guide. A new CSI must also be primed with the ZPOOL record, `GIMZPOOL` in `SYS1.MACLIB`; the second step of the job does this.

`labs/m01/jcl/M01L01-ALLOCCSI.jcl` - member `ALLOCCSI` - verified: no

```jcl
//ALLOCCSI JOB (ACCT),'ALLOC CSI',CLASS=A,MSGCLASS=H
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
//* PRIME THE NEW CSI WITH THE ZPOOL RECORD.
//PRIME    EXEC PGM=IDCAMS,COND=(0,NE,DEFCSI)
//SYSPRINT DD SYSOUT=*
//GIMZPOOL DD DSN=SYS1.MACLIB(GIMZPOOL),DISP=SHR
//SYSIN    DD *
  REPRO INFILE(GIMZPOOL) OUTDATASET(SMPE.LAB.CSI)
/*
```

The other SMP/E and product data sets are allocated by a second job. It is used in M01-L01.

`labs/m01/jcl/M01L01-ALLOCLIB.jcl` - member `ALLOCLIB` - verified: no

```jcl
//ALLOCLIB JOB (ACCT),'ALLOC LIBS',CLASS=A,MSGCLASS=H
//* ALLOCATE SMP/E LIBRARIES, PRODUCT LIBRARIES, SMPPTFIN, PROCLIB.
//* REPLACE &VOL, OR REMOVE VOL=SER IF STORAGE IS SMS-MANAGED.
//* SMPLOG AND SMPLOGA ARE NOT ALLOCATED HERE; USE SITE STANDARDS.
//ALLOC    EXEC PGM=IEFBR14
//SMPPTS   DD DSN=SMPE.LAB.SMPPTS,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(10,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SMPSCDS  DD DSN=SMPE.LAB.SMPSCDS,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SMPMTS   DD DSN=SMPE.LAB.SMPMTS,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SMPSTS   DD DSN=SMPE.LAB.SMPSTS,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SMPLTS   DD DSN=SMPE.LAB.SMPLTS,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5,50)),
//            DSNTYPE=LIBRARY,RECFM=U,BLKSIZE=32760
//SXYZMAC  DD DSN=SMPE.LAB.SXYZMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SXYZSRC  DD DSN=SMPE.LAB.SXYZSRC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//AXYZMAC  DD DSN=SMPE.LAB.AXYZMAC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//AXYZSRC  DD DSN=SMPE.LAB.AXYZSRC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=LIBRARY,RECFM=FB,LRECL=80,BLKSIZE=0
//SMPPTFIN DD DSN=SMPE.LAB.SMPPTFIN,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,10)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
//JCLLIB   DD DSN=SMPE.LAB.JCL,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,20)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
//EXECLIB  DD DSN=SMPE.LAB.EXEC,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(5,5,20)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
//PROCLIB  DD DSN=SMPE.LAB.PROCLIB,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(TRK,(2,2,10)),
//            DSNTYPE=PDS,RECFM=FB,LRECL=80,BLKSIZE=0
```

---

## Invoking SMP/E

SMP/E runs as a batch program, from the SMP/E dialogs under ISPF, or through a cataloged procedure. All three end up running `GIMSMP`.

Minimum DDs:

| DD | Use |
|---|---|
| `SMPCSI` | The CSI holding the global zone (`DISP=SHR`) |
| `SMPCNTL` | SMP/E commands |
| `SMPOUT`, `SMPRPT`, `SMPLIST`, `SMPSNAP`, `SMPDEBUG` | Output |
| `SMPPTFIN`, `SMPHOLD` | Input for RECEIVE; both DDs are required for RECEIVE, and `SMPHOLD` may be `DUMMY` |
| `SMPPUNCH` | Output for GENERATE, REPORT and UNLOAD |
| `SMPWRK1`-`SMPWRK6`, `SYSUT1`-`SYSUT4` | Work files, usually supplied by DDDEF entries |

Other DDs (PTS, SCDS, LOG, library DDs) are normally supplied through DDDEF entries in the zones, not in the JCL.

Sample cataloged procedure:

`labs/env/proc/SMPPROC.jcl` - member `SMPPROC` - verified: no

```jcl
//SMPPROC  PROC
//SMP      EXEC PGM=GIMSMP,REGION=0M,PARM='DATE=U'
//SMPOUT   DD SYSOUT=*
//SMPRPT   DD SYSOUT=*
//SMPLIST  DD SYSOUT=*
//SMPSNAP  DD SYSOUT=*
//SMPDEBUG DD SYSOUT=*
//SMPPUNCH DD SYSOUT=*
//SMPCSI   DD DSN=SMPE.LAB.CSI,DISP=SHR
//SMPCNTL  DD DUMMY
//         PEND
```

Run a command through the procedure:

`labs/m01/jcl/M01-RUNPROC.jcl` - member `RUNPROC` - verified: no

```jcl
//SMPEJOB  JOB (ACCT),'SMPE',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//RUN      EXEC SMPPROC
//SMP.SMPCNTL DD *
  SET BDY(GLOBAL) .
  LIST SYSMODS .
/*
```

Three ways to invoke:

```mermaid
flowchart TD
    A[Need to run SMP/E] --> B{How?}
    B -->|Batch JCL| C[EXEC PGM=GIMSMP or cataloged procedure]
    B -->|Interactive| D[ISPF SMP/E dialogs]
    B -->|Program or script| E[Generate JCL and submit - REXX]
    C --> F[Read SMPOUT, SMPRPT]
    D --> F
    E --> F
```

Return codes follow SMP/E conventions: 0 successful, 4 warnings, 8 errors in at least one SYSMOD or entry, 12 more serious errors, 16 or higher severe errors (not all SYSMODs processed). Message IDs have the form `GIMnnnnnX`, where the last letter is the severity (I information, W warning, E error, S severe).

### REXX: build and submit a GIMSMP job

`rexx/SMPEJOB.rexx` - member `SMPEJOB` - verified: no

```rexx
/* REXX SMPEJOB - build and submit a one-step GIMSMP job            */
/* Usage: SMPEJOB zone command                                     */
/* Example: SMPEJOB TGT1 APPLY SELECT(UA00001) CHECK .             */
parse arg zone cmd
if zone = '' | cmd = '' then do
  say 'Usage: SMPEJOB zone command'
  exit 8
end
hlq = 'SMPE.LAB'
uid = userid()
tmp = uid'.SMPEJOB.JCL'
jcl.1  = '//'left(uid'S',8)" JOB (ACCT),'SMPE',CLASS=A,MSGCLASS=H"
jcl.2  = '//SMP      EXEC PGM=GIMSMP,REGION=0M,PARM='||"'DATE=U'"
jcl.3  = '//SMPOUT   DD SYSOUT=*'
jcl.4  = '//SMPRPT   DD SYSOUT=*'
jcl.5  = '//SMPLIST  DD SYSOUT=*'
jcl.6  = '//SMPSNAP  DD SYSOUT=*'
jcl.7  = '//SMPDEBUG DD SYSOUT=*'
jcl.8  = '//SMPCSI   DD DISP=SHR,DSN='hlq'.CSI'
jcl.9  = '//SMPCNTL  DD *'
jcl.10 = '  SET BDY('zone') .'
jcl.11 = '  'cmd
jcl.12 = '/*'
jcl.0  = 12
"DELETE '"tmp"'"
"ALLOC F(SMPJCL) DA('"tmp"') NEW CATALOG REUSE",
      "RECFM(F B) LRECL(80) BLKSIZE(3120) SPACE(1 1) TRACKS"
"EXECIO" jcl.0 "DISKW SMPJCL (STEM jcl. FINIS)"
"FREE F(SMPJCL)"
"SUBMIT '"tmp"'"
exit rc
```

### REXX: summarize SMP/E output

`rexx/SMPESCAN.rexx` - member `SMPESCAN` - verified: no

```rexx
/* REXX SMPESCAN - count GIM messages by severity in SMPOUT         */
/* Usage: SMPESCAN 'your.smpout.dataset'                            */
parse arg dsn
if dsn = '' then do
  say 'Usage: SMPESCAN dataset'
  exit 8
end
"ALLOC F(SMPIN) DA("dsn") SHR REUSE"
"EXECIO * DISKR SMPIN (STEM ln. FINIS)"
"FREE F(SMPIN)"
sev. = 0
highrc = ''
do i = 1 to ln.0
  w = word(ln.i,1)
  if left(w,3) = 'GIM' & length(w) = 9 then do
    s = right(w,1)
    sev.s = sev.s + 1
    if s = 'E' | s = 'S' then say strip(ln.i)
  end
  p = pos('HIGHEST RETURN CODE WAS',ln.i)
  if p > 0 then highrc = word(substr(ln.i,p+23),1)
end
say 'Information :' sev.I
say 'Warnings    :' sev.W
say 'Errors      :' sev.E
say 'Severe      :' sev.S
say 'Highest RC  :' highrc
if sev.S > 0 then exit 16
if sev.E > 0 then exit 8
if sev.W > 0 then exit 4
exit 0
```

---

## Hands-on labs

### M01-L01: Allocate the lab environment

Goal: create the CSI, the SMP/E data sets, the libraries, and the three zones.

Steps:

1. Run the IDCAMS job `M01L01-ALLOCCSI` (shown in the CSI configuration section).
2. Run `M01L01-ALLOCLIB` to allocate the SMP/E libraries, the product libraries (target `SXYZMAC`, `SXYZSRC`; distribution `AXYZMAC`, `AXYZSRC`), `SMPPTFIN` and the procedure library.
3. Copy `SMPPROC` (`labs/env/proc/SMPPROC.jcl`) into `SMPE.LAB.PROCLIB`.
4. Run the zone-definition input `M01L01-ZONES` (shown in the CSI section).
5. Add the DDDEFs with `M01L01-DDDEFS` (full DDDEF coverage is in Modules 2 to 4):

`labs/m01/jcl/M01L01-DDDEFS.jcl` - member `DDDEFS` - verified: no

```jcl
//DDDEFS   EXEC PGM=GIMSMP,REGION=0M
//SMPOUT   DD SYSOUT=*
//SMPRPT   DD SYSOUT=*
//SMPLIST  DD SYSOUT=*
//SMPCSI   DD DISP=SHR,DSN=SMPE.LAB.CSI
//SMPCNTL  DD *
  SET BDY(GLOBAL) .
  UCLIN .
  ADD DDDEF(SMPPTS)  DA(SMPE.LAB.SMPPTS)  SHR .
  ADD DDDEF(SMPLOG)  DA(SMPE.LAB.SMPLOG)  MOD .
  ADD DDDEF(SMPLOGA) DA(SMPE.LAB.SMPLOGA) MOD .
  ENDUCL .
  SET BDY(TGT1) .
  UCLIN .
  ADD DDDEF(SMPSCDS) DA(SMPE.LAB.SMPSCDS) SHR .
  ADD DDDEF(SMPMTS)  DA(SMPE.LAB.SMPMTS)  SHR .
  ADD DDDEF(SMPSTS)  DA(SMPE.LAB.SMPSTS)  SHR .
  ADD DDDEF(SXYZMAC) DA(SMPE.LAB.SXYZMAC) SHR .
  ADD DDDEF(SXYZSRC) DA(SMPE.LAB.SXYZSRC) SHR .
  ENDUCL .
  SET BDY(DLB1) .
  UCLIN .
  ADD DDDEF(SMPLTS)  DA(SMPE.LAB.SMPLTS)  SHR .
  ADD DDDEF(AXYZMAC) DA(SMPE.LAB.AXYZMAC) SHR .
  ADD DDDEF(AXYZSRC) DA(SMPE.LAB.AXYZSRC) SHR .
  ENDUCL .
/*
```

The SMPLOG and SMPLOGA data sets must be allocated as sequential data sets beforehand. Work-file DDDEFs (`SMPWRK1`-`SMPWRK6`, `SYSUT1`-`SYSUT4`) are also required with `UNIT(SYSDA) SPACE(...)` operands; add them as shown in the User's Guide cataloged-procedure section.

Expected result: return code 0; `LIST` of each zone shows the entries.

Verification:

`labs/m01/uclin/M01L01-VERIFY.smpcntl` - member `VERIFY` - verified: no

```text
  SET BDY(GLOBAL) .
  LIST GLOBALZONE .
  SET BDY(TGT1) .
  LIST DDDEF .
```

Troubleshooting: RC 8 with a message about an unavailable zone usually means the `ZONEINDEX` data set name does not match the CSI name.

### M01-L02: Install the function

Goal: take function `HXYZ110` through RECEIVE, APPLY, ACCEPT.

Package: upload `HXYZ110.mcs` to member `SMPE.LAB.SMPPTFIN(HXYZ110)` (record format FB, LRECL 80).

`labs/m01/mcs/HXYZ110.mcs` - member `HXYZ110` - verified: no

```text
++FUNCTION(HXYZ110) .
++VER(Z038) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC1 &P1
&NAME    DC    CL8'&P1'
         MEND
++SRC(XYZSRC1) DISTLIB(AXYZSRC) SYSLIB(SXYZSRC) .
* XYZ SAMPLE SOURCE, LEVEL 1.1.0
XYZSAMP  CSECT
         END
```

Job (add a job card; adjust data set names to your site):

`labs/m01/jcl/M01L02-INSTALL.jcl` - member `INSTALL` - verified: no

```jcl
//LAB2     EXEC PGM=GIMSMP,REGION=0M
//SMPOUT   DD SYSOUT=*
//SMPRPT   DD SYSOUT=*
//SMPLIST  DD SYSOUT=*
//SMPCSI   DD DISP=SHR,DSN=SMPE.LAB.CSI
//SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(HXYZ110)
//SMPHOLD  DD DUMMY
//SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SELECT(HXYZ110) .
  SET BDY(TGT1) .
  APPLY SELECT(HXYZ110) CHECK .
  APPLY SELECT(HXYZ110) .
  SET BDY(DLB1) .
  ACCEPT SELECT(HXYZ110) .
/*
```

Expected result: RECEIVE, APPLY CHECK, APPLY, ACCEPT all complete with RC 0; members `XYZMAC1` and `XYZSRC1` appear in `SMPE.LAB.SXYZMAC` / `SXYZSRC` and in the `A` libraries.

Verification: run `SMPESCAN` on the SMPOUT, then `LIST SYSMODS` and `LIST MAC` in each zone. Note the status in each zone.

### M01-L03: Install a PTF and restore it

Goal: observe APPLY, RESTORE, and the role of ACCEPT.

Package: upload `UA00001.mcs` to member `SMPE.LAB.SMPPTFIN(UA00001)` and point `SMPPTFIN` at it in the job you build for this lab (`SMPEJOB` generates the job body; add the DD by hand or extend the REXX).

`labs/m01/mcs/UA00001.mcs` - member `UA00001` - verified: no

```text
++PTF(UA00001) .
++VER(Z038) FMID(HXYZ110) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC1 &P1
&NAME    DC    CL8'&P1'
&NAME.2  DC    CL8'PTF1'
         MEND
```

Steps:

1. RECEIVE `UA00001`, then `APPLY SELECT(UA00001)`. Browse `SMPE.LAB.SXYZMAC(XYZMAC1)`: contains the PTF text. `SMPE.LAB.AXYZMAC(XYZMAC1)` still has the function-level text.
2. Run `RESTORE SELECT(UA00001)` in `TGT1`. Browse the target macro: it is back to the function level, taken from the distribution library.
3. Re-APPLY, then `ACCEPT SELECT(UA00001)` in `DLB1`. Browse the distribution macro: now PTF level.
4. Attempt `RESTORE SELECT(UA00001)` again and record the message.

Expected result for step 4: RESTORE fails because the SYSMOD is already accepted. This demonstrates why ACCEPT is the point of no return.

### M01-L04: Reject a received SYSMOD

Goal: show RECEIVE and REJECT touch only SMP/E's data sets.

Package: upload `UM00001.mcs` to member `SMPE.LAB.SMPPTFIN(UM00001)`.

`labs/m01/mcs/UM00001.mcs` - member `UM00001` - verified: no

```text
++USERMOD(UM00001) .
++VER(Z038) FMID(HXYZ110) .
++MAC(XYZMAC1) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZMAC1 &P1
&NAME    DC    CL8'LOCAL'
         MEND
```

Commands:

`labs/m01/uclin/M01L04-REJECT.smpcntl` - member `REJECT` - verified: no

```text
  SET BDY(GLOBAL) .
  RECEIVE SELECT(UM00001) .
  LIST SYSMODS .
  REJECT SELECT(UM00001) .
  LIST SYSMODS .
```

Expected result: after `REJECT` the SYSMOD entry and PTS text are gone; no library changed.

### M01-L05: Output interpretation

Goal: use `SMPESCAN` on three jobs: a clean run, a run with a deliberate error (APPLY a SYSMOD whose `++VER` names a missing FMID), and a run with a warning.

Record for each: highest return code, message IDs of severity E, W, and the first corrective action the message text suggests. Look up each message in the SMP/E Messages, Codes, and Diagnosis book.

---

## Review questions

1. State two reasons SMP/E keeps both target and distribution copies of each element.
2. Which zone is updated by RECEIVE? By APPLY? By ACCEPT?
3. A PTF has `++VER(Z038) FMID(HXYZ110)` and the FMID is not installed. At which command does SMP/E detect this?
4. Why can `RESTORE` not back out an accepted SYSMOD?
5. Name the data set that RESTORE relies on for target-zone entries that APPLY changed.
6. List two factors favoring multiple CSIs over one.
7. What is the difference between an APAR SYSMOD and a USERMOD?
8. Which DDs must always appear in the SMP/E job JCL and which are usually supplied by DDDEF?

---

## Sources

- [IBM z/OS SMP/E User's Guide (SA23-2277)](https://www.ibm.com/docs/SSLTBW_3.2.0/pdf/gim3000_v3r2.pdf) - z/OS 3.2
- [SMP/E User's Guide, Defining the information needed to invoke SMP/E](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim3000/useinv.htm) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E User's Guide, Sample cataloged procedure for SMP/E](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim3000/sampcat.htm) - z/OS 2.1 (archived; recheck against current release)
- [SMP/E User's Guide, Defining zones for your system](https://www.ibm.com/support/knowledgecenter/SSLTBW_2.1.0/com.ibm.zos.v2r1.gim3000/defzone.htm) - z/OS 2.1 (archived; recheck against current release)
- [z/OS Basic Skills, What is a SYSMOD](https://www.ibm.com/docs/en/zosbasics/com.ibm.zos.zsysprog/zsysprogc_whatisasysmod.htm) - z/OS Basic Skills
- [z/OS Basic Skills, SMP/E data sets](https://www.ibm.com/docs/en/zosbasics/com.ibm.zos.zsysprog/zsysprogc_smpedatasets.htm) - z/OS Basic Skills
- [z/OS Basic Skills, SMP/E libraries](https://www.ibm.com/docs/en/zosbasics/com.ibm.zos.zsysprog/zsysprogc_smpelibraries.htm) - z/OS Basic Skills
- [SMP/E Reference, table of contents](https://www.ibm.com/docs/en/SSLTBW_2.2.0/com.ibm.zos.v2r2.gim2000/toc.htm) - z/OS 2.2 (archived; recheck against current release)
