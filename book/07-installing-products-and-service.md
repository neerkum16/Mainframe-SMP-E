
# Module 7: Installing Products and Service

## Module goals

After this module you can report a problem with the right SMP/E evidence, prepare and run a maintenance cycle, choose among IBM's delivery offerings, use HOLDDATA and fix categories, and find missing fixes with `REPORT MISSINGFIX`.

Some curriculum terms are old names or older offerings:

| Curriculum term | Current position |
|---|---|
| ShopzSeries | Old name. The site is IBM Shopz |
| PSP buckets | Being phased out; most are no longer on the web |
| CustomPac service | CustomPac is a family name for IBM's customized offerings. The CustomPac Dialog install method for ServerPac was removed in 2022 |
| ESO | Appears in older ordering instructions; current status for z/OS not confirmed |

## Reporting problems to the vendor

Search before you report. Use the IBM Support site to look for an APAR or technote with the same message ID, abend code or symptom. If a fix exists, order it instead of opening a case.

If nothing matches, open a case from the IBM Support site, or phone IBM Support. IBM asks for severity 1 cases to be opened through the site; severity 1 is handled around the clock. If the problem is a product defect, IBM records it as an APAR; the fix arrives as a PTF (or an `++APAR` corrective fix first, Module 5).

Collect before you open the case:

| Item | How to get it |
|---|---|
| The JCL you submitted | The job stream, unedited |
| The complete job output | `SMPOUT`, `SMPRPT`, `SMPLIST`, `JESMSGLG`, `JESYSMSG` |
| Message IDs and highest return code | `SMPESCAN` (Module 1), then the full message text |
| Zone content | `LIST GLOBALZONE`, `LIST SYSMODS`, `LIST` of the failing element with `XREF` |
| Holds | `LIST HOLDDATA`, `REPORT ERRSYSMODS` |
| Environment | z/OS and SMP/E release, FMIDs, SYSMODs applied around the failure, what changed |

For SMP/E failures, IBM product support pages ask for the submitted JCL and the complete job listing of the failing RECEIVE, APPLY or ACCEPT. Each product has its own MustGather document; read it first. M07-L06 collects the SMP/E part.

```mermaid
flowchart TD
    A[Failure or error message] --> B["Look up GIM message (Messages and Codes)"]
    B --> C{Known APAR or technote}
    C -->|yes| D[Order and install the fix]
    C -->|no| E[Collect SMP/E evidence]
    E --> F[Open a case on IBM Support]
    F --> G["APAR, then PTF, if it is a defect"]
```

### Unverified details

Case channels and severity handling change; confirm them on the support site. The evidence table beyond the JCL and job listing is course practice, not an IBM list.

## Preparing for installation

Do this before any product or service install:

1. Read the Program Directory of each product: FMIDs, SREL, libraries, space, requisites, and any fix categories it names.
2. Check cross-product requisites. For z/OS use z/OS Planning for Installation; for other products IBM points to the Software Product Compatibility Reports.
3. Get current Enhanced HOLDDATA and receive it.
4. Run `REPORT MISSINGFIX` for the fix categories that apply, starting with `IBM.ProductInstall-RequiredService`.
5. Decide where to install: a clone of the target and distribution zones and libraries (Module 6), not the running system.
6. Back up the CSI and libraries, and know how you will restore them.
7. Check zone options, DDDEFs and space. `APPLY CHECK` does not show every space or allocation problem.

`REPORT MISSINGFIX` needs a global zone whose `ZONEINDEX` entries describe the zones you name, and `SET BDY` must specify the global zone.

```mermaid
flowchart LR
    A[Program Directory] --> B[Requisites and fix categories]
    B --> C["RECEIVE product, service and HOLDDATA"]
    C --> D["REPORT MISSINGFIX"]
    D --> E[Clone and back up]
    E --> F["APPLY CHECK"]
```

## Installing maintenance

Two kinds of service run through the same commands:

| Kind | Purpose | Selection |
|---|---|---|
| Preventive | Install a tested level before you hit the problems | RSU source IDs, fix categories |
| Corrective | Fix a problem you have, or that a hold reports | The named PTF or `++APAR` |

One cycle:

| Stage | Command | Decide |
|---|---|---|
| Acquire | `RECEIVE` with SYSMODs and HOLDDATA, or `RECEIVE ORDER` | Is the HOLDDATA current |
| Report | `REPORT ERRSYSMODS`, `REPORT MISSINGFIX` | What is exposed or missing |
| Check | `APPLY CHECK` with `GROUPEXTEND` | Which holds and requisites block |
| Act | Do the work each SYSTEM hold asks for | Bypass only after the action is owned |
| Install | `APPLY` | |
| Verify | `LIST`, `REPORT ERRSYSMODS`, function test | |
| Commit | `ACCEPT CHECK`, then `ACCEPT` | Only after the level has proved itself |

`ACCEPT` is final: an accepted SYSMOD cannot be removed with `RESTORE`. In this module nothing is accepted. M07-L03 runs the cycle up to verification; M07-L05 runs `ACCEPT CHECK` only.

```mermaid
flowchart TD
    A[RECEIVE service and HOLDDATA] --> B[REPORT]
    B --> C["APPLY CHECK"]
    C --> D{Holds or missing requisites}
    D -->|yes| E[Resolve, or take the action and bypass]
    E --> C
    D -->|no| F[APPLY]
    F --> G[Verify and test]
    G --> H{Level proven}
    H -->|yes| I["ACCEPT (final)"]
    H -->|no| J[RESTORE]
```

### Unverified details

None of these job shapes has been run. Capture the results in `labs/expected/`.

## Product delivery mechanisms used by IBM

| Offering | What you get | Service state | How you install | Status |
|---|---|---|---|---|
| ServerPac | z/OS or a subsystem (for example CICS, Db2, IMS) built as a z/OSMF portable software instance | Integrated | z/OSMF | Current; ordered in Shopz |
| CBPDO (Custom Built Product Delivery Option) | Products and service, any mix of SRELs | Not integrated: you receive and apply it | SMP/E `RECEIVE`, `APPLY`, `ACCEPT` | Current |
| Individual PTFs and APARs | The fixes you name | Those fixes | SMP/E | Current |
| RSU | A tested preventive service level | Service only | SMP/E | Current |
| `RECEIVE ORDER` (SMP/E Internet Service Retrieval) | PTFs and HOLDDATA ordered and downloaded by an SMP/E job | Service only | SMP/E | Current |
| ESO (Expanded Service Option) | Service packaged by installed product | Service only | SMP/E | Older term; see below |

Points that correct or extend the Module 1 table:

- ServerPac is delivered only as a z/OSMF portable software instance. The CustomPac Dialog install was removed on 10 July 2022, so Module 1's "dialog-driven install (shipped with its own CSIs)" describes the old method. z/OS 3.2 planning material also makes package signature verification mandatory for these downloads; follow it.
- ServerPac arrives with service integrated. IBM's z/OS planning book says the HIPER and PE fixes added up to the day the order is built are applied but not accepted. CBPDO service is not integrated.
- CBPDO and ServerPac for z/OS are entitled with the licence.
- ESO: an older IBM ordering page lists it as an order type, and z/VM pages still use it. The current z/OS pages read for this module describe individual PTF and APAR orders, RSU and `RECEIVE ORDER`. Do not plan around ESO for z/OS without confirming that Shopz still offers it. Module 1 calls it a single-product tape; that was not confirmed.
- Delivery over the internet or on physical media depends on the offering and country.

### Ordering with RECEIVE ORDER

`RECEIVE ORDER` needs an IBM customer number, a user certificate in a security key ring, and a network path to IBM. It is therefore a procedure here, not a lab.

1. Register and obtain the user certificate, and add it to a key ring (SMP/E User's Guide).
2. Build the order server and client definitions and an `SMPNTS` directory in z/OS UNIX.
3. Make sure the global zone and target zones are accurate: the order is tailored to them.
4. Run a job with `CONTENT` and `FORTGTZONES`.
5. Check the RECEIVE reports, then continue with the normal cycle.

| `CONTENT` | Returns |
|---|---|
| `RECOMMENDED` | PTFs with an RSU source ID, and PTFs that resolve HIPER or PE problems |
| `CRITICAL` | PTFs that resolve HIPER or PE problems |
| `ALL` | All available PTFs that meet the criteria |
| `APARS(...)`, `PTFS(...)` | The named fixes (and what they need) |
| `HOLDDATA` | Enhanced HOLDDATA only, for the last two years |

Since 16 October 2025, orders from users permitted to the IBM Z and LinuxONE Security Portal also carry SECINT HOLDDATA and `++ASSIGN` statements (PTF content orders for the assignments).

A CICS example: name the CICS target zone in `FORTGTZONES` with `CONTENT(RECOMMENDED)`. A Db2 example: order the PTF for one APAR with `CONTENT(APARS(...))` against the Db2 target zone.

Template only, not a runnable lab:

`labs/m07/jcl/M07-RCVORDR.jcl` - member `RCVORDR` - verified: no

```jcl
//M07RCVO  JOB (ACCT),'SMPE M07 ORDER',CLASS=A,MSGCLASS=H,REGION=0M
//* TEMPLATE ONLY. NOT A RUNNABLE LAB AND NOT VERIFIED. IT NEEDS AN
//* IBM CUSTOMER NUMBER, A USER CERTIFICATE, A KEY RING AND NETWORK
//* ACCESS. REPLACE EVERY NAME IN LOWERCASE AND YOUR.
//* ORDSRV AND ORDCLNT: MEMBERS YOU BUILD AS THE SMP/E USER'S GUIDE
//* DESCRIBES. ADD ANY DD THAT YOUR CLIENT DEFINITION REQUIRES.
//ORDER    EXEC PGM=GIMSMP,PARM='DATE=U',DYNAMNBR=120
//SMPCSI   DD DISP=SHR,DSN=YOUR.GLOBAL.CSI
//SMPNTS   DD PATH='/u/yourid/smpnts/'
//SMPOUT   DD SYSOUT=*
//SMPRPT   DD SYSOUT=*
//SMPLIST  DD SYSOUT=*
//ORDSRV   DD DISP=SHR,DSN=YOUR.PARMLIB(ORDSRV)
//ORDCLNT  DD DISP=SHR,DSN=YOUR.PARMLIB(ORDCLNT)
//SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE ORDER(
          ORDERSERVER(ORDSRV)
          CLIENT(ORDCLNT)
          CONTENT(RECOMMENDED)
          FORTGTZONES(cicstgt,db2tgt)) .
/*
```

### Unverified details

The template has not been run. The contents of the order server and client definitions are deliberately not shown. The current ESO status for z/OS and the signature verification steps were not confirmed from a full page.

## CustomPac service

CustomPac is the name IBM used for its family of customized delivery offerings. Older IBM material lists these: SystemPac, ProductPac, FunctionPac, SubSystemPac, RefreshPac, ServerPac and CBPDO. ServerPac and CBPDO are covered above. SystemPac is a fee offering that builds a system to your specification.

In this course, "CustomPac service" means the maintenance position of a system built from one of these packages:

| Question | What to do |
|---|---|
| What level did it arrive with | Read the order documentation; `LIST SYSMODS` and `REPORT SOURCEID` show the RSU levels present |
| What is applied but not accepted | Compare target and distribution zones; late HIPER and PE fixes in ServerPac are like this |
| What is missing now | Receive current HOLDDATA, then `REPORT ERRSYSMODS` and `REPORT MISSINGFIX` |
| Who maintains it | You do, with SMP/E, from the day of installation |

The CustomPac ISPF dialog that older manuals describe is no longer how ServerPac is installed. IBM withdrew its CustomPac for z/OS implementation service in July 2012; that was a services offering, not the packages.

### Unverified details

Which members of the CustomPac family can be ordered today, other than ServerPac and CBPDO, was not confirmed.

## The Recommended Service Upgrade

The Recommended Service Upgrade (RSU) is IBM's tested preventive service level for z/OS and key subsystems. Consolidated Service Test (CST) tests it. Each level is identified by a source ID of the form `RSUyymm`, assigned with `++ASSIGN`. IBM publishes quarterly recommendations and monthly ones that support the latest quarter.

- An RSU level is not cumulative. Order and apply every level you do not yet have.
- Products that CST does not test still get service if you order it.
- After the RSU, check HIPER and PE fixes that are newer than the level with `REPORT ERRSYSMODS`, and judge each one. Adding them gives a level CST did not test as a whole.
- Read the CST quarterly report for PTFs it excluded, and use `EXCLUDE` if you decide to leave one out.

IBM's CST page shows `APPLY CHECK`, then `APPLY`, with `GROUPEXTEND(NOAPARS,NOUSERMODS)`, `SOURCEID(RSU*)` and a `BYPASS` of SYSTEM and USER holds, followed by `REPORT ERRSYSMODS`. A blanket bypass moves the duty to you: review every bypassed hold.

A source ID selection looks like this (not a lab job; the labs use `SELECT`):

```
SET BDY(TGT1) .
APPLY CHECK SOURCEID(RSU*)
      GROUPEXTEND(NOAPARS,NOUSERMODS) .
```

M07-L02 receives an invented assignment, `LABRSU`, so you can see it on a SYSMOD entry without using an RSU name.

## ShopzSeries

ShopzSeries is the earlier name of IBM Shopz, the web site for ordering IBM Z software and service.

| Task | In Shopz |
|---|---|
| Product order | ServerPac or CBPDO |
| Service order | Individual PTFs, PTFs for APARs, RSU or other preventive service |
| Tailoring | Upload an installed-software report from your CSI so that service already installed is left out |
| Delivery | Internet download or, where offered, physical media |
| `RECEIVE ORDER` | Certificate registration; orders placed by the job |

To order PTFs for a product, sign in, create a new order, choose z/OS service, choose individual PTFs by PTF or APAR number, and state whether to use an installed-software report. Screen names change, so follow the site. After download, run the `RECEIVE` job the package documentation supplies, then the normal cycle.

### Unverified details

Current Shopz menus and report types were not checked on a signed-in session.

## PSP buckets

A Preventive Service Planning (PSP) bucket was the file of late information for a product or device, identified by an upgrade name (for example `ZOSV2.5`) and subsets. It held installation information, documentation changes, service recommendations and cross-product dependencies.

IBM's current position: traditional PSP buckets for most IBM Z products are no longer on the web and are being phased out. SoftwareXcel customers can still view buckets through IBMLink/ServiceLink for releases generally available before April 2024. The z/OS 3.2 documentation removed its PSP information in September 2025. z/VM and z/VSE keep their own.

| PSP content | Where to look now |
|---|---|
| Installation information and documentation changes | IBM Documentation for the product; IBM Support search |
| Service recommendations | `IBM.ProductInstall-RequiredService` FIXCAT HOLDDATA and `REPORT MISSINGFIX` |
| Cross-product dependencies | z/OS Planning for Installation; Software Product Compatibility Reports |
| Known severe problems | Enhanced HOLDDATA and `REPORT ERRSYSMODS`; RSUs; product fix lists |

For CICS TS 6.3 the IBM page points to `IBM.TargetSystem-RequiredService.CICS.V6R3` and `IBM.Coexistence.CICS.V6R3`. For an older product whose documentation still names a bucket, ask IBM Support how to get that information.

### Unverified details

No bucket content is shown in this course.

## HOLD FIXCAT

A FIXCAT hold says that an APAR, needed only in some situations, applies to a SYSMOD. It does not mean the SYSMOD is defective.

```
++HOLD(sysmod) FMID(fmid) FIXCAT REASON(apar)
   RESOLVER(sysmod) CATEGORY(category, ...)
   DATE(yyddd) COMMENT(text) .
```

| Operand | Meaning |
|---|---|
| `++HOLD(sysmod)` | The held SYSMOD. It can be the function (FMID), so the APAR applies to the installed product |
| `FIXCAT` | Hold category |
| `REASON` | The APAR number |
| `RESOLVER` | The SYSMOD that fixes the APAR |
| `CATEGORY` | One or more category values, 1 to 64 characters each |

A category value may contain any non-blank character in `X'41'` to `X'FE'` except quotation mark, comma and parentheses. Categories are defined by the holds themselves, so an invented value such as `XYZLAB.Function.Apply` is valid by the syntax rules. Keep the case you were given.

A FIXCAT hold has an effect only when the category matches the list in effect for the command: the `FIXCAT` operand, or else the `FIXCAT` subentry of `OPTIONS`. With no list, the hold is ignored. This is why Module 2 listed FIXCAT holds next to ERROR, SYSTEM and USER holds yet they never blocked an earlier lab.

| Hold | Blocks | Bypass | Normal resolution |
|---|---|---|---|
| ERROR | Always | `BYPASS(HOLDERROR)` | Fixing SYSMOD |
| SYSTEM | Always | `BYPASS(HOLDSYSTEM)` | Do the action |
| USER | Always | `BYPASS(HOLDUSER)` | Owner releases |
| FIXCAT | Only for categories of interest | `BYPASS(HOLDFIXCAT)` | Resolving SYSMOD |

The lab HOLDDATA (two FIXCAT holds and one SYSTEM hold):

`labs/m07/mcs/HOLDM07.mcs` - member `HOLDM07` - verified: no

```text
++HOLD(HXYZ110) FMID(HXYZ110) FIXCAT REASON(AXYZ007)
   RESOLVER(UA00050)
   CATEGORY(XYZLAB.Function.Report,
            XYZLAB.ProductInstall-RequiredService)
   DATE(26360) COMMENT(SYNTHETIC FIXCAT HOLD FOR THE LAB) .
++HOLD(UA00051) FMID(HXYZ110) FIXCAT REASON(AXYZ008)
   RESOLVER(UA00052)
   CATEGORY(XYZLAB.Function.Apply)
   DATE(26360) COMMENT(SYNTHETIC FIXCAT HOLD FOR THE LAB) .
++HOLD(UA00053) FMID(HXYZ110) SYSTEM REASON(ACTION)
   DATE(26360) COMMENT(REASSEMBLE USERS OF XYZM7D AFTER APPLY) .
```

### Unverified details

The invented categories have not been run through SMP/E. Whether `++RELEASE` applies to a FIXCAT hold was not confirmed.

## Fix Categories

A fix category names a group of fixes: those for a device, for coexistence, for migration, for a function, or those required at installation. IBM supplies them as FIXCAT HOLDDATA. At `RECEIVE`, SMP/E also assigns each category as a source ID to the resolving PTFs, so you can select them with `SOURCEID`.

| Family | Use |
|---|---|
| `IBM.ProductInstall-RequiredService` | Required when a product is installed |
| `IBM.DrivingSystem-RequiredService` | Required on the driving system for a new release |
| `IBM.TargetSystem-RequiredService.*` | Required on other products to run with a release |
| `IBM.TargetSystem-Exploitation.*` | Needed to exploit a release's functions |
| `IBM.Coexistence.*` | Coexistence and fallback |
| `IBM.Migrate-Fallback.*` | Db2 migration and fallback |
| `IBM.Function.*`, `IBM.z/OS.*`, `IBM.Db2.*` and other product families | Specific functions |
| `IBM.Device.*` | Hardware; server categories have `.RequiredService`, `.RecommendedService` and `.Exploitation` forms |

The family names are summarised from the IBM list; copy exact values, including case, from that page or from your HOLDDATA. A value can be given in full, or with the wildcards `*` and `%`, for example `IBM.Device.Server.z16*` or `IBM.Coexistence.*`.

To set a standing interest, put the list in `OPTIONS` (fragment only; the labs use the command operand so that other modules are not affected):

```
SET BDY(GLOBAL) .
UCLIN .
  REP OPTIONS(GLOBOPT)
      FIXCAT(IBM.ProductInstall-RequiredService) .
ENDUCL .
```

### Unverified details

The `UCLIN` fragment has not been run. Confirm the `REP` form for a list subentry in the UCLIN reference.

## Receiving FIXCAT HOLDS

FIXCAT holds arrive in the same HOLDDATA as ERROR and SECINT holds. For IBM products they come from:

| Source | Note |
|---|---|
| `RECEIVE ORDER` with `CONTENT(HOLDDATA)` | Simplest to schedule |
| IBM Shopz deliverables | With service and product orders |
| The IBM HOLDDATA download | Use the `full` (730 day) file; Module 2 lists the time spans and says it includes FIXCATs |

Receive them like any external HOLDDATA: point `SMPHOLD` at the file and run `RECEIVE HOLDDATA` with `SET BDY(GLOBAL)`. Then:

- `LIST HOLDDATA` shows the hold entries.
- `LIST SYSMODS` shows category names among the source IDs of resolving PTFs that are received.

Receive the PTFs before, or with, the HOLDDATA, and refresh HOLDDATA often: a category gains APARs over time. If SMP/E issues `GIM58903W`, it could not process a FIXCAT hold because the global zone would need a change it cannot make at its current level; read the message and the `UPGRADE` command.

```mermaid
flowchart LR
    H[HOLDDATA with FIXCAT] --> R["RECEIVE HOLDDATA"]
    R --> E[HOLDDATA entry on the held SYSMOD]
    R --> S[Category becomes source ID on resolving PTF]
    E --> M["REPORT MISSINGFIX / APPLY FIXCAT"]
    S --> M
```

### Unverified details

The behaviour for a resolving PTF that is received after the HOLDDATA was not confirmed.

## APPLY / ACCEPT FIXCAT operand

`FIXCAT(category, ...)` on `APPLY` or `ACCEPT` states the categories of interest for that command. It overrides the `OPTIONS` subentry; `FIXCAT()` with no values ignores every FIXCAT hold. A SYSMOD being processed whose FIXCAT hold matches is held for the APAR until the APAR is resolved.

| You code | Effect |
|---|---|
| No `FIXCAT`, no `OPTIONS` list | FIXCAT holds ignored |
| `FIXCAT(list)` | Matching holds enforced |
| `FIXCAT(list) GROUPEXTEND` | Enforced, and SMP/E looks for resolving SYSMODs to include |
| `BYPASS(HOLDFIXCAT(apar))` | The named APAR does not hold the SYSMOD; SMP/E reports the bypass |

IBM Program Directories use it to install a product with its required service:

```
APPLY S(fmid,...) CHECK
      FORFMID(fmid,...)
      FIXCAT(IBM.ProductInstall-RequiredService)
      GROUPEXTEND .
```

`ACCEPT` takes the same operand and checks against the distribution zone, so a resolver that is applied but not accepted does not satisfy an `ACCEPT`; include it in the same command. The Module 3 and 4 operand tables pointed here for `FIXCAT` and `BYPASS(HOLDFIXCAT)`. Bypass only when you can say why the APAR does not apply to you. M07-L05 shows all four cases.

### Unverified details

Whether `GROUPEXTEND` adds the resolver of a FIXCAT APAR held against a SYSMOD you named on `SELECT` has not been run here. Step `GEXT` of M07-L05 is the test. If it does not, name both on `SELECT`.

## REPORT MISSINGFIX command

`REPORT MISSINGFIX` answers: for these fix categories, which APARs apply to what is installed in these zones and are not resolved, and which SYSMODs would resolve them.

```
SET BDY(GLOBAL) .
REPORT MISSINGFIX ZONES(TGT1)
       FIXCAT(IBM.ProductInstall-RequiredService) .
```

| Part | Meaning |
|---|---|
| `ZONES` | Target or distribution zones to examine |
| `FIXCAT` | Categories; without it the `OPTIONS` list is used |
| `NOPUNCH` | Do not write commands to `SMPPUNCH` |
| Missing FIXCAT SYSMOD report | Columns in IBM's sample: fix category, FMID, hold class, missing APAR, held SYSMOD, then resolving SYSMOD name, status and received |
| `SMPPUNCH` | Commands to order and apply the missing fixes |

In IBM's sample the resolver status reads good; this course takes that to mean the resolver is not itself in error. IBM notes that the punched `APPLY` comments out PTFs in error. Treat punched commands as a draft: add `CHECK`, remove anything you have not ordered, and compare with your standards.

It differs from `REPORT ERRSYSMODS`: that one finds unresolved ERROR reason IDs (PE, HIPER) on installed SYSMODs; `MISSINGFIX` finds unresolved fix category APARs. Run both.

```mermaid
flowchart TD
    A["REPORT MISSINGFIX (FIXCAT)"] --> B{Missing APAR}
    B -->|none| C[Nothing to do for these categories]
    B -->|resolver received| D["APPLY CHECK the punched command"]
    B -->|resolver not received| E["Order it, then RECEIVE"]
    E --> D
    D --> F[APPLY]
    F --> A
```

No REXX utility was added for this report: IBM's sample confirms the column names but not the column positions, and `SMPPUNCH` already gives the commands.

### Unverified details

The report layout for your SMP/E level and the exact punched commands must be captured in `labs/expected/`. Operands other than those shown were not confirmed.

## Hands-on labs

The data is synthetic. Upload each file of `labs/m07/jcl` to `SMPE.LAB.JCL` under the name after the hyphen, each `.mcs` PTF to `SMPE.LAB.SMPPTFIN` under its SYSMOD ID, and `HOLDM07` to `SMPE.LAB.HOLDDATA`. Replace `&VOL` and `ACCT`. Do not upload the `M07-RCVORDR` template for submission. `M07L01-RESTOR7` is the only rollback for this module; the Module 3 to 6 restore jobs are stale and must not be used.

Entry state, the expected exit state of Module 6, which has not been run. Confirm it in M07-L01:

| Item | Expected |
|---|---|
| Applied in `TGT1` | `UA00002`, `UA00003`, `UA00030`, `UA00032`, `UA00034`, `UA00035`, `UA00036`, `UA00038`, `HABC100`, `UA00040` to `UA00044`, `UA00046` |
| Applied in `TGT2` | `HDEF100`, `UA00045`; `DEFLMOD1` tied to `TGT1` |
| Received, not applied | `UA00033`, `UA00004`, `UA00037` |
| Rejected | `UA00031` |
| Accepted | Nothing from Module 6 |
| Zones | `TGT3` and `TGT4` do not exist |

### M07-L01: Back up the environment and confirm the entry state

Goal: take the Module 7 backup and confirm the entry state.

Prerequisites: M06-L10.

Steps:

1. Run `M07L01-BACKUP7`.
2. Run `M07L01-STATE7`. It only lists.
3. Compare the lists with the entry-state table and record differences.

`M07L01-BACKUP7`:

`labs/m07/jcl/M07L01-BACKUP7.jcl` - member `BACKUP7` - verified: no

```jcl
//M07L01B  JOB (ACCT),'SMPE M07 BKUP',CLASS=A,MSGCLASS=H
//* BACK UP THE CSI AND THE SMP/E, TARGET AND DISTRIBUTION LIBRARIES
//* OF ALL MODULES. THIS IS THE ONLY ROLLBACK FOR MODULE 7. EACH RUN
//* REPLACES THE PREVIOUS .BKUP7 COPIES. THE MODULE 3 TO 6 RESTORE
//* JOBS ARE STALE: DO NOT USE THEM. REPLACE &VOL.
//DELOLD   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI.BKUP7
  DELETE SMPE.LAB.SMPPTS.BKUP7
  DELETE SMPE.LAB.SMPSCDS.BKUP7
  DELETE SMPE.LAB.SMPMTS.BKUP7
  DELETE SMPE.LAB.SMPSTS.BKUP7
  DELETE SMPE.LAB.SMPLTS.BKUP7
  DELETE SMPE.LAB.SXYZMAC.BKUP7
  DELETE SMPE.LAB.SXYZSRC.BKUP7
  DELETE SMPE.LAB.SXYZLOAD.BKUP7
  DELETE SMPE.LAB.SXYZDATA.BKUP7
  DELETE SMPE.LAB.SXYZDATX.BKUP7
  DELETE SMPE.LAB.AXYZMAC.BKUP7
  DELETE SMPE.LAB.AXYZSRC.BKUP7
  DELETE SMPE.LAB.AXYZMOD.BKUP7
  DELETE SMPE.LAB.AXYZDATA.BKUP7
  DELETE SMPE.LAB.SMPLTS6.BKUP7
  DELETE SMPE.LAB.SMPSCDS2.BKUP7
  DELETE SMPE.LAB.SMPMTS2.BKUP7
  DELETE SMPE.LAB.SMPSTS2.BKUP7
  DELETE SMPE.LAB.SMPLTS2.BKUP7
  DELETE SMPE.LAB.SABCMAC.BKUP7
  DELETE SMPE.LAB.SABCLOAD.BKUP7
  DELETE SMPE.LAB.AABCMAC.BKUP7
  DELETE SMPE.LAB.AABCMOD.BKUP7
  DELETE SMPE.LAB.SDEFMAC.BKUP7
  DELETE SMPE.LAB.SDEFLOAD.BKUP7
  DELETE SMPE.LAB.ADEFMAC.BKUP7
  DELETE SMPE.LAB.ADEFMOD.BKUP7
  DELETE SMPE.LAB.XYZCSL.BKUP7
  DELETE SMPE.LAB.OBJ6.BKUP7
  DELETE SMPE.LAB.OBJ6B.BKUP7
  SET MAXCC = 0
/*
//BKCSI    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI
//OUT      DD DSN=SMPE.LAB.CSI.BKUP7,DISP=(NEW,CATLG),
//            UNIT=SYSDA,VOL=SER=&VOL,SPACE=(CYL,(5,5)),
//            RECFM=VB,LRECL=256,BLKSIZE=0
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//B01      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS
//OUT      DD DSN=SMPE.LAB.SMPPTS.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B02      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS
//OUT      DD DSN=SMPE.LAB.SMPSCDS.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B03      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS
//OUT      DD DSN=SMPE.LAB.SMPMTS.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B04      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS
//OUT      DD DSN=SMPE.LAB.SMPSTS.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B05      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS
//OUT      DD DSN=SMPE.LAB.SMPLTS.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B06      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC
//OUT      DD DSN=SMPE.LAB.SXYZMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B07      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC
//OUT      DD DSN=SMPE.LAB.SXYZSRC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZSRC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B08      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD
//OUT      DD DSN=SMPE.LAB.SXYZLOAD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B09      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA
//OUT      DD DSN=SMPE.LAB.SXYZDATA.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATA,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B10      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATX
//OUT      DD DSN=SMPE.LAB.SXYZDATX.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATX,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B11      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC
//OUT      DD DSN=SMPE.LAB.AXYZMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B12      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC
//OUT      DD DSN=SMPE.LAB.AXYZSRC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B13      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD
//OUT      DD DSN=SMPE.LAB.AXYZMOD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B14      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA
//OUT      DD DSN=SMPE.LAB.AXYZDATA.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B15      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS6
//OUT      DD DSN=SMPE.LAB.SMPLTS6.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B16      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS2
//OUT      DD DSN=SMPE.LAB.SMPSCDS2.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B17      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS2
//OUT      DD DSN=SMPE.LAB.SMPMTS2.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B18      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS2
//OUT      DD DSN=SMPE.LAB.SMPSTS2.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B19      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS2
//OUT      DD DSN=SMPE.LAB.SMPLTS2.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS2,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B20      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCMAC
//OUT      DD DSN=SMPE.LAB.SABCMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B21      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD
//OUT      DD DSN=SMPE.LAB.SABCLOAD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B22      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMAC
//OUT      DD DSN=SMPE.LAB.AABCMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B23      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMOD
//OUT      DD DSN=SMPE.LAB.AABCMOD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B24      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFMAC
//OUT      DD DSN=SMPE.LAB.SDEFMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B25      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD
//OUT      DD DSN=SMPE.LAB.SDEFLOAD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFLOAD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B26      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMAC
//OUT      DD DSN=SMPE.LAB.ADEFMAC.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMAC,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B27      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMOD
//OUT      DD DSN=SMPE.LAB.ADEFMOD.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMOD,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B28      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.XYZCSL
//OUT      DD DSN=SMPE.LAB.XYZCSL.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.XYZCSL,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B29      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6
//OUT      DD DSN=SMPE.LAB.OBJ6.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//B30      EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6B
//OUT      DD DSN=SMPE.LAB.OBJ6B.BKUP7,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6B,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

`M07L01-STATE7`:

`labs/m07/jcl/M07L01-STATE7.jcl` - member `STATE7` - verified: no

```jcl
//M07L01S  JOB (ACCT),'SMPE M07 STAT',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LIST ONLY. CONFIRMS THE ENTRY STATE.
//LIST     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST GLOBALZONE .
  LIST SYSMODS .
  LIST HOLDDATA .
  SET BDY(TGT1) .
  LIST SYSMODS .
  LIST DDDEF .
  SET BDY(TGT2) .
  LIST SYSMODS .
  SET BDY(DLB1) .
  LIST SYSMODS .
  SET BDY(DLB2) .
  LIST SYSMODS .
/*
```

`M07L01-RESTOR7`:

`labs/m07/jcl/M07L01-RESTOR7.jcl` - member `RESTOR7` - verified: no

```jcl
//M07L01R  JOB (ACCT),'SMPE M07 RSTR',CLASS=A,MSGCLASS=H
//* ROLLBACK FOR MODULE 7: RETURNS THE CSI AND THE LIBRARIES TO THE
//* MOMENT OF M07L01-BACKUP7. FIRST CONFIRM THAT BACKUP7 ENDED WITH
//* RETURN CODE 0: THE FIRST STEP DELETES THE CURRENT DATA SETS.
//* NO SMP/E JOB MAY BE RUNNING. REPLACE &VOL.
//CHKBK    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT ENTRIES(SMPE.LAB.CSI.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPPTS.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPSCDS.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPMTS.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPSTS.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPLTS.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SXYZMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SXYZSRC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SXYZLOAD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SXYZDATA.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SXYZDATX.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AXYZMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AXYZSRC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AXYZMOD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AXYZDATA.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPLTS6.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPSCDS2.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPMTS2.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPSTS2.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SMPLTS2.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SABCMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SABCLOAD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AABCMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.AABCMOD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SDEFMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.SDEFLOAD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.ADEFMAC.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.ADEFMOD.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.XYZCSL.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.OBJ6.BKUP7)
  LISTCAT ENTRIES(SMPE.LAB.OBJ6B.BKUP7)
/*
//DELALL   EXEC PGM=IDCAMS,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE SMPE.LAB.CSI CLUSTER
  DELETE SMPE.LAB.SMPPTS
  DELETE SMPE.LAB.SMPSCDS
  DELETE SMPE.LAB.SMPMTS
  DELETE SMPE.LAB.SMPSTS
  DELETE SMPE.LAB.SMPLTS
  DELETE SMPE.LAB.SXYZMAC
  DELETE SMPE.LAB.SXYZSRC
  DELETE SMPE.LAB.SXYZLOAD
  DELETE SMPE.LAB.SXYZDATA
  DELETE SMPE.LAB.SXYZDATX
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
//DEFCSI   EXEC PGM=IDCAMS,COND=(0,NE,CHKBK)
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
//LDCSI    EXEC PGM=IDCAMS,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.CSI.BKUP7
//OUT      DD DISP=SHR,DSN=SMPE.LAB.CSI
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
/*
//R01      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPPTS.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPPTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPPTS.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R02      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPSCDS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R03      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPMTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R04      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPSTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R05      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPLTS,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R06      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.SXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R07      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZSRC.BKUP7
//OUT      DD DSN=SMPE.LAB.SXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZSRC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R08      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZLOAD.BKUP7
//OUT      DD DSN=SMPE.LAB.SXYZLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZLOAD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R09      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATA.BKUP7
//OUT      DD DSN=SMPE.LAB.SXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATA.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R10      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SXYZDATX.BKUP7
//OUT      DD DSN=SMPE.LAB.SXYZDATX,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SXYZDATX.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R11      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.AXYZMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R12      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZSRC.BKUP7
//OUT      DD DSN=SMPE.LAB.AXYZSRC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZSRC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R13      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZMOD.BKUP7
//OUT      DD DSN=SMPE.LAB.AXYZMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZMOD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R14      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AXYZDATA.BKUP7
//OUT      DD DSN=SMPE.LAB.AXYZDATA,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AXYZDATA.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R15      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS6.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPLTS6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS6.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R16      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSCDS2.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPSCDS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSCDS2.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R17      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPMTS2.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPMTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPMTS2.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R18      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPSTS2.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPSTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPSTS2.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R19      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SMPLTS2.BKUP7
//OUT      DD DSN=SMPE.LAB.SMPLTS2,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SMPLTS2.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R20      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.SABCMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R21      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SABCLOAD.BKUP7
//OUT      DD DSN=SMPE.LAB.SABCLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SABCLOAD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R22      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.AABCMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R23      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.AABCMOD.BKUP7
//OUT      DD DSN=SMPE.LAB.AABCMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.AABCMOD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R24      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.SDEFMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R25      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.SDEFLOAD.BKUP7
//OUT      DD DSN=SMPE.LAB.SDEFLOAD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.SDEFLOAD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R26      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMAC.BKUP7
//OUT      DD DSN=SMPE.LAB.ADEFMAC,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMAC.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R27      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.ADEFMOD.BKUP7
//OUT      DD DSN=SMPE.LAB.ADEFMOD,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.ADEFMOD.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R28      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.XYZCSL.BKUP7
//OUT      DD DSN=SMPE.LAB.XYZCSL,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.XYZCSL.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R29      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6.BKUP7
//OUT      DD DSN=SMPE.LAB.OBJ6,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
//R30      EXEC PGM=IEBCOPY,COND=(0,NE,CHKBK)
//SYSPRINT DD SYSOUT=*
//IN       DD DISP=SHR,DSN=SMPE.LAB.OBJ6B.BKUP7
//OUT      DD DSN=SMPE.LAB.OBJ6B,DISP=(NEW,CATLG),
//            LIKE=SMPE.LAB.OBJ6B.BKUP7,UNIT=SYSDA,VOL=SER=&VOL
//SYSIN    DD *
  COPY INDD=IN,OUTDD=OUT
/*
```

Expected result: both jobs end with return code 0 (the `DELETE` statements of a first run are tolerated). `RESTOR7` is not run here.

Verification: save the `STATE7` output to `labs/expected/M07L01-STATE7.txt`. If a SYSMOD differs from the table, stop and resolve it before M07-L02.

Troubleshooting: a missing data set in the backup means an earlier allocation was skipped. An incomplete backup is not a rollback. The backup covers `SXYZDATX` and the original `SMPLTS`, which the Module 6 backup does not list or no longer uses.

Rollback: none; the lab changes nothing but the backup copies.

### M07-L02: Receive the Module 7 service and HOLDDATA

Goal: receive four PTFs and HOLDDATA with two FIXCAT holds and one SYSTEM hold.

Prerequisites: M07-L01.

Packages:

`labs/m07/mcs/UA00050.mcs` - member `UA00050` - verified: no

```text
++PTF(UA00050) .
++VER(Z038) FMID(HXYZ110) SUP(AXYZ007) .
++MAC(XYZM7A) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZM7A &P1
&NAME    DC    CL8'PTF50'
         MEND
```

`labs/m07/mcs/UA00051.mcs` - member `UA00051` - verified: no

```text
++PTF(UA00051) .
++VER(Z038) FMID(HXYZ110) .
++MAC(XYZM7B) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZM7B &P1
&NAME    DC    CL8'PTF51'
         MEND
```

`labs/m07/mcs/UA00052.mcs` - member `UA00052` - verified: no

```text
++PTF(UA00052) .
++VER(Z038) FMID(HXYZ110) SUP(AXYZ008) .
++MAC(XYZM7C) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZM7C &P1
&NAME    DC    CL8'PTF52'
         MEND
```

`labs/m07/mcs/UA00053.mcs` - member `UA00053` - verified: no

```text
++ASSIGN SOURCEID(LABRSU) TO(UA00053) .
++PTF(UA00053) .
++VER(Z038) FMID(HXYZ110) .
++MAC(XYZM7D) DISTLIB(AXYZMAC) SYSLIB(SXYZMAC) .
         MACRO
&NAME    XYZM7D &P1
&NAME    DC    CL8'PTF53'
         MEND
```

Steps:

1. Upload the four packages and `HOLDM07`.
2. Run `M07L02-RCVM07`.

`labs/m07/jcl/M07L02-RCVM07.jcl` - member `RCVM07` - verified: no

```jcl
//M07L02R  JOB (ACCT),'SMPE M07 RCV',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* RECEIVE THE MODULE 7 PTFS FIRST, THEN THE HOLDDATA, SO THAT THE
//* RESOLVING PTFS EXIST WHEN THE FIXCAT HOLDS ARE PROCESSED.
//RCV      EXEC SMPPROC
//SMP.SMPPTFIN DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00050)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00051)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00052)
//             DD DISP=SHR,DSN=SMPE.LAB.SMPPTFIN(UA00053)
//SMP.SMPHOLD  DD DUMMY
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE SYSMODS SELECT(UA00050,UA00051,UA00052,UA00053)
          SOURCEID(LABM07) .
/*
//HLD      EXEC SMPPROC,COND=(4,LT,RCV.SMP)
//SMP.SMPPTFIN DD DUMMY
//SMP.SMPHOLD  DD DISP=SHR,DSN=SMPE.LAB.HOLDDATA(HOLDM07)
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  RECEIVE HOLDDATA .
  LIST HOLDDATA .
  LIST SYSMODS SOURCEID(LABM07) .
/*
```

Expected result: both steps end with return code 4 or lower. `LIST HOLDDATA` shows the three new holds. The entries for `UA00050` and `UA00052` carry `LABM07` and the category names of their holds as source IDs; `UA00053` also carries `LABRSU`.

Verification: save the output to `labs/expected/M07L02-RCVM07.txt`. Record exactly which source IDs appear.

Troubleshooting: for `GIM58903W` see "Receiving FIXCAT HOLDS". If a syntax error is reported on `++HOLD`, record the message; the FIXCAT statements are unverified.

Rollback: `M07L01-RESTOR7`.

### M07-L03: Run one maintenance cycle

Goal: report, check, apply and verify one PTF with a SYSTEM hold, and leave it unaccepted.

Prerequisites: M07-L02.

Steps:

1. Run `M07L03-PRECHK`. The `APPLY CHECK` is expected to report the unresolved SYSTEM hold.
2. Read the hold comment in `LIST HOLDDATA` output from M07-L02. The action is to reassemble anything that uses `XYZM7D`; in this lab nothing does.
3. Run `M07L03-APPMNT`.

`M07L03-PRECHK`:

`labs/m07/jcl/M07L03-PRECHK.jcl` - member `PRECHK` - verified: no

```jcl
//M07L03P  JOB (ACCT),'SMPE M07 PRECHK',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* READ ONLY. REPORT AND CHECK BEFORE MAINTENANCE. THE CHECK IS
//* EXPECTED TO FAIL ON THE SYSTEM HOLD.
//RPT      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REPORT ERRSYSMODS ZONES(TGT1) NOPUNCH .
/*
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00053) CHECK .
/*
```

`M07L03-APPMNT`:

`labs/m07/jcl/M07L03-APPMNT.jcl` - member `APPMNT` - verified: no

```jcl
//M07L03A  JOB (ACCT),'SMPE M07 MAINT',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* SUBMIT AFTER THE ACTION NAMED BY THE SYSTEM HOLD IS AGREED.
//* THE REAL APPLY RUNS ONLY IF THE CHECK ENDED WITH RC 4 OR LOWER.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00053) CHECK
    BYPASS(HOLDSYSTEM(ACTION)) .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00053)
    BYPASS(HOLDSYSTEM(ACTION)) .
  LIST SYSMODS SYSMOD(UA00053) .
  LIST MAC(XYZM7D) .
/*
```

Expected result: `PRECHK` step `CHK` ends with a high return code because of the hold. `APPMNT` ends with return code 4 or lower, `UA00053` is applied in `TGT1`, and `LIST MAC(XYZM7D)` shows `UA00053` as the `RMID` of the element.

Verification: browse `SMPE.LAB.SXYZMAC(XYZM7D)`; it contains `PTF53`. Run `SMPESCAN` on the `SMPOUT`. Save the outputs to `labs/expected/M07L03-PRECHK.txt` and `M07L03-APPMNT.txt`.

Troubleshooting: if `APP` was skipped, read the `CHK` step. Note any pre-existing exception SYSMOD in the `ERRSYSMODS` report that comes from earlier modules; do not resolve it here.

Rollback: `RESTORE SELECT(UA00053)` for this PTF alone (Module 4), or `M07L01-RESTOR7`. Do not accept.

### M07-L04: Find and install a missing fix

Goal: see a missing fix category APAR, install its resolver, and see the report clear.

Prerequisites: M07-L02.

Steps:

1. Run `M07L04-RPTFIX` and save all output.
2. Read the report: `AXYZ007` against `HXYZ110`, resolved by `UA00050`, which is received. Compare the punched `APPLY` with `M07L04-APPMFIX`.
3. Run `M07L04-APPMFIX`.
4. Run `M07L04-RPTFIX` again.

`M07L04-RPTFIX`:

`labs/m07/jcl/M07L04-RPTFIX.jcl` - member `RPTFIX` - verified: no

```jcl
//M07L04R  JOB (ACCT),'SMPE M07 MFIX',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* REPORT ONLY. RUN BEFORE AND AFTER M07L04-APPMFIX. SAVE SMPRPT,
//* SMPPUNCH AND SMPOUT OF BOTH RUNS.
//RPT      EXEC SMPPROC
//SMP.SMPPUNCH DD SYSOUT=*
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  REPORT MISSINGFIX ZONES(TGT1)
         FIXCAT(XYZLAB.*) .
/*
```

`M07L04-APPMFIX`:

`labs/m07/jcl/M07L04-APPMFIX.jcl` - member `APPMFIX` - verified: no

```jcl
//M07L04A  JOB (ACCT),'SMPE M07 APFIX',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* COMPARE WITH THE APPLY COMMAND THAT REPORT MISSINGFIX PUNCHED
//* BEFORE SUBMITTING. CHECK FIRST.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00050) FIXCAT(XYZLAB.*) CHECK .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00050) FIXCAT(XYZLAB.*) .
  LIST SYSMODS SYSMOD(UA00050) .
/*
```

Expected result: the first report lists `AXYZ007` under both invented categories of its hold. `AXYZ008` is not listed, because `UA00051` is not installed (if M07-L05 was run first, it is resolved by `UA00052`). The second report lists no missing APAR for `AXYZ007`.

Verification: save both reports and punch files to `labs/expected/M07L04-RPTFIX.txt`, before and after. Record the punched command text.

Troubleshooting: no missing fix in the first run means the hold was not received, or `UA00050` is already applied. Check the category case in `FIXCAT`.

Rollback: `M07L01-RESTOR7`.

### M07-L05: Use the FIXCAT operand on APPLY and ACCEPT

Goal: see a FIXCAT hold ignored, enforced, bypassed and resolved.

Prerequisites: M07-L02.

Steps:

1. Run `M07L05-CHKFCAT`. All four steps are checks.
2. If step `GEXT` lists `UA00052`, run `M07L05-APPFCAT`. If not, record the result and add `UA00052` to `SELECT` in that job.
3. Run `M07L05-ACCCHKF`.

| Step of `CHKFCAT` | Expected |
|---|---|
| `NOCAT` | `UA00051` not held |
| `HELD` | `UA00051` held for `AXYZ008`; high return code |
| `BYP` | Check passes with the bypass reported |
| `GEXT` | `UA00052` listed with `UA00051` |

`M07L05-CHKFCAT`:

`labs/m07/jcl/M07L05-CHKFCAT.jcl` - member `CHKFCAT` - verified: no

```jcl
//M07L05C  JOB (ACCT),'SMPE M07 FCCHK',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* FOUR APPLY CHECKS. NOTHING IS UPDATED. STEP HELD IS EXPECTED
//* TO END WITH A HIGH RETURN CODE.
//NOCAT    EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051) CHECK .
/*
//HELD     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051) CHECK
    FIXCAT(XYZLAB.Function.*) .
/*
//BYP      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051) CHECK
    FIXCAT(XYZLAB.Function.*)
    BYPASS(HOLDFIXCAT(AXYZ008)) .
/*
//GEXT     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051) CHECK
    FIXCAT(XYZLAB.Function.*)
    GROUPEXTEND .
/*
```

`M07L05-APPFCAT`:

`labs/m07/jcl/M07L05-APPFCAT.jcl` - member `APPFCAT` - verified: no

```jcl
//M07L05A  JOB (ACCT),'SMPE M07 FCAPP',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* SUBMIT ONLY IF STEP GEXT OF M07L05-CHKFCAT LISTED UA00052.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051) CHECK
    FIXCAT(XYZLAB.Function.*)
    GROUPEXTEND .
/*
//APP      EXEC SMPPROC,COND=(4,LT,CHK.SMP)
//SMP.SMPCNTL  DD *
  SET BDY(TGT1) .
  APPLY SELECT(UA00051)
    FIXCAT(XYZLAB.Function.*)
    GROUPEXTEND .
  LIST SYSMODS SYSMOD(UA00051,UA00052) .
/*
```

`M07L05-ACCCHKF`:

`labs/m07/jcl/M07L05-ACCCHKF.jcl` - member `ACCCHKF` - verified: no

```jcl
//M07L05K  JOB (ACCT),'SMPE M07 ACCCHK',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* ACCEPT CHECK ONLY. NOTHING IS ACCEPTED. DO NOT REMOVE CHECK.
//CHK      EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(DLB1) .
  ACCEPT SELECT(UA00051) CHECK
    FIXCAT(XYZLAB.Function.*)
    GROUPEXTEND .
/*
```

Expected result: both PTFs applied in `TGT1`. The `ACCEPT CHECK` shows what would be accepted and changes nothing.

Verification: save the outputs to `labs/expected/` under the job member names. `LIST SYSMODS` in `DLB1` must not show `UA00051` or `UA00052`.

Troubleshooting: if `HELD` is not held, compare the category value and its case with the HOLDDATA.

Rollback: `M07L01-RESTOR7`. Nothing was accepted.

### M07-L06: Collect the evidence for a problem report

Goal: assemble what a case needs from the lab zones.

Prerequisites: M07-L03, M07-L04, M07-L05.

Steps:

1. Run `M07L06-EVIDENC`.
2. Save `SMPOUT` to a data set and run `SMPESCAN` on it.
3. Write a one-page problem statement for an imaginary failure of `XYZM7D`: symptom, message IDs, product and FMID, SYSMOD level, what changed, business impact, what you searched.

`M07L06-EVIDENC`:

`labs/m07/jcl/M07L06-EVIDENC.jcl` - member `EVIDENC` - verified: no

```jcl
//M07L06E  JOB (ACCT),'SMPE M07 EVID',CLASS=A,MSGCLASS=H
//         JCLLIB ORDER=SMPE.LAB.PROCLIB
//* LIST AND REPORT ONLY. COLLECTS SMP/E EVIDENCE FOR A PROBLEM
//* REPORT. KEEP THE WHOLE JOB OUTPUT.
//EVID     EXEC SMPPROC
//SMP.SMPCNTL  DD *
  SET BDY(GLOBAL) .
  LIST GLOBALZONE .
  LIST SYSMODS SYSMOD(UA00050,UA00051,UA00052,UA00053) .
  LIST HOLDDATA .
  REPORT ERRSYSMODS ZONES(TGT1) NOPUNCH .
  SET BDY(TGT1) .
  LIST SYSMODS SYSMOD(HXYZ110,UA00050,UA00051,UA00052,UA00053) .
  LIST MAC(XYZM7D) XREF .
/*
```

Expected result: return code 0 or 4, and a package with JCL, full output and statement.

Verification: a colleague can tell from the package which PTF last changed `XYZM7D`. Save the listing to `labs/expected/M07L06-EVIDENC.txt`.

Troubleshooting: if `LIST MAC` finds nothing, M07-L03 did not complete.

Rollback: none; the job only lists and reports.

End state: `TGT1` also has `UA00050`, `UA00051`, `UA00052` and `UA00053` applied. `TGT2` is unchanged. Nothing is accepted. `UA00033`, `UA00004` and `UA00037` are still received and not applied.

## Review questions

1. Which SMP/E output do you attach to a case about a failed `APPLY`?
2. Why does a FIXCAT hold not block an `APPLY` that has no `FIXCAT` operand and no `OPTIONS` list?
3. What is the reason ID of a FIXCAT hold?
4. What is the difference between `REPORT ERRSYSMODS` and `REPORT MISSINGFIX`?
5. Why is CBPDO service handled differently from ServerPac service?
6. Why must you apply every RSU level you have not yet installed?
7. What replaces the service recommendation section of a PSP bucket?
8. Which `RECEIVE ORDER` content value would you schedule daily for holds only?
9. Why should you not submit punched commands unchanged?
10. What makes `ACCEPT` different from every other step of the cycle?

---

## Sources

- [SMP/E Reference: ++HOLD MCS](https://www.ibm.com/docs/en/zos/3.1.0?topic=statements-hold-mcs) - z/OS 3.1 (read as search excerpt)
- [SMP/E for z/OS Commands: FIXCAT operand, category values, BYPASS(HOLDFIXCAT)](https://www.ibm.com/docs/en/SSLTBW_3.1.0/pdf/gim1000_v3r1.pdf) - z/OS 3.1 (read as search excerpts only)
- [SMP/E for z/OS Commands: HOLDFIXCAT reason ID](https://www.ibm.com/docs/en/SSLTBW_3.2.0/pdf/gim1000_v3r2.pdf) - z/OS 3.2 (read as search excerpts only)
- [SMP/E for z/OS Reference: OPTIONS entry (global zone), FIXCAT subentry](https://www.ibm.com/docs/en/zos/3.1.0?topic=entries-options-entry-global-zone) - z/OS 3.1 (read as search excerpt)
- [SMP/E for z/OS User's Guide: RECEIVE ORDER and order content](https://www.ibm.com/docs/en/SSLTBW_3.2.0/pdf/gim3000_v3r2.pdf) - z/OS 3.2 (read as search excerpts only)
- [IBM Support: IBM Fix Category Values and Descriptions](https://www.ibm.com/support/pages/ibm-fix-category-values-and-descriptions) - current at time of review
- [IBM Support: PSP bucket information for IBM Z products](https://www.ibm.com/support/pages/psp-bucket-information-ibm-z-products) - current at time of review
- [IBM Support: z/OS Consolidated Service Test, get CST service](https://www.ibm.com/support/pages/ibm-zos-consolidated-service-test-get-cst-service) - current at time of review
- [z/OS Planning for Installation (GA32-0890-70)](https://www.ibm.com/docs/en/SSLTBW_3.2.0/pdf/e0zb100_v3r2.pdf) - z/OS 3.2 (read as search excerpts only)
- [z/OS Planning for Installation (GA32-0890-60): service in ServerPac and Shopz](https://www.ibm.com/docs/en/SSLTBW_3.1.0/pdf/e0zb100_v3r1.pdf) - z/OS 3.1 (read as search excerpts only)
- [z/OS 3.2 summary of changes: PSP information removed](https://www.ibm.com/docs/en/zos/3.2.0?topic=sc-summary-changes-zos-32-66) - z/OS 3.2
- [IBM Support: CustomPac Dialog to be removed for ServerPac](https://www.ibm.com/support/pages/node/6588793) - 2022 announcement
- [IBM Z Content Solutions: ServerPac installation with z/OSMF](https://www.ibm.com/support/z-content-solutions/serverpac-install-zosmf/) - current at time of review
- [IBM Canada: CustomPac services](https://www.ibm.com/services/ca/en/custompac/) - older page; offering names only
- [IBM Support: SECINT HOLDDATA with SMP/E RECEIVE ORDER](https://www.ibm.com/support/pages/secint-holddata-now-available-smpe-receive-order) - October 2025
- [IBM Support: Obtain compiler product PTFs from Shopz](https://www.ibm.com/support/pages/obtain-compiler-product-ptfs-shopz) - current at time of review
- [IBM Support: Order processing for IBM MQ z/OS product or maintenance](https://www.ibm.com/support/pages/order-processing-ibm-mq-zos-and-vse-product-or-maintenance) - older page; lists ESO
- [IBM Support Client Quick Reference Guide](https://www.ibm.com/support/pages/system/files/inline-files/Client%20Quick%20Reference%20Guide%20(February)_0_2.pdf) - current at time of review
- [z/OS 2.3 Planning for Installation: CBPDO and ServerPac entitlement](https://www.ibm.com/docs/en/SSLTBW_2.3.0/pdf/e0zb100_v2r3.pdf) - z/OS 2.3 (old; recheck)
- [IBM Support: Collect troubleshooting data for File Manager for z/OS (SMP/E errors)](https://www.ibm.com/support/pages/collect-troubleshooting-data-file-manager-zos) - current at time of review
- [IBM Support: Technical Support case creation options](https://www.ibm.com/support/pages/technical-support-%E2%80%94-case-creation-options) - current at time of review
- [IBM presentation: z/OS Support for IBM z15 (REPORT MISSINGFIX report sample)](https://www.ibm.com/support/pages/system/files/inline-files/zOS_Support_for_z15.pdf) - 2019
- [IBM Support: Using FIXCAT for coexistence PTFs (REPORT MISSINGFIX output)](https://www.ibm.com/support/pages/using-fixcat-coexistence-ptfs-zos-v2r1) - z/OS 2.1 (old example; recheck)
- [IBM Program Directory for Enterprise COBOL for z/OS V6.5 (REPORT MISSINGFIX prerequisites)](https://www.ibm.com/docs/en/SS6SG3_6.5/GI13452604.pdf) - COBOL 6.5
- [Marna's Musings (Marna Walle): PSP buckets](https://www.marnasmusings.com/2024/04/avoiding-your-bucket-list.html) - 2024 blog, secondary source
