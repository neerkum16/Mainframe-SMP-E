# Lab Environment

All labs use one shared environment, created by Module 1 lab M01-L01.

## Names

| Item | Value |
|---|---|
| High-level qualifier | `SMPE.LAB` |
| CSI | `SMPE.LAB.CSI` (single CSI holding all three zones) |
| Global zone | `GLOBAL` |
| Target zone | `TGT1` |
| Distribution zone | `DLB1` |
| SREL | `Z038` |
| Product | XYZ, base function FMID `HXYZ110` |

## Data sets

| Data set | Organization | Created by |
|---|---|---|
| `SMPE.LAB.CSI` | VSAM KSDS | `labs/m01/jcl/M01L01-ALLOCCSI.jcl` |
| `SMPE.LAB.SMPPTS`, `SMPSCDS`, `SMPMTS`, `SMPSTS` | PDSE, FB 80 | `labs/m01/jcl/M01L01-ALLOCLIB.jcl` |
| `SMPE.LAB.SMPLTS` | PDSE, RECFM U | `M01L01-ALLOCLIB` |
| `SMPE.LAB.SXYZMAC`, `SXYZSRC` | PDSE (target libraries) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.AXYZMAC`, `AXYZSRC` | PDSE (distribution libraries) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.SMPPTFIN` | PDS, FB 80 (SYSMOD packages) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.PROCLIB` | PDS, FB 80 (holds `SMPPROC`) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.JCL` | PDS, FB 80 (lab job members from `labs/*/jcl`) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.EXEC` | PDS, FB 80 (REXX members from `rexx/`) | `M01L01-ALLOCLIB` |
| `SMPE.LAB.SMPCNTL` | PDS, FB 80 (`.smpcntl` members for UCLIN input) | `M02L01-ALLOCRF` |
| `SMPE.LAB.HOLDDATA` | PDS, FB 80 (HOLDDATA members) | `M02L01-ALLOCRF` |
| `SMPE.LAB.RELFILE.HXYZ120.F1` | PDS, FB 80 (relative file for function HXYZ120) | `M02L01-ALLOCRF` |
| `SMPE.LAB.SXYZLOAD` | PDSE, RECFM U (target module library) | `M03L01-ALLOCLIB` |
| `SMPE.LAB.SXYZDATA`, `SXYZDATX` | PDSE, FB 80 (target data libraries; `SXYZDATX` has no DDDEF until M03-L07) | `M03L01-ALLOCLIB` |
| `SMPE.LAB.AXYZMOD` | PDSE, RECFM U (distribution module library) | `M03L01-ALLOCLIB` |
| `SMPE.LAB.AXYZDATA` | PDSE, FB 80 (distribution data library) | `M03L01-ALLOCLIB` |
| `SMPE.LAB.XYZOBJ` | PDS, FB 80 (object text read through `TXLIB`) | `M03L01-ALLOCLIB` |
| `SMPE.LAB.*.BKUP` | Backup copies of the CSI, `SMPSCDS`, `SMPPTS` and four target libraries | `M03L01-BACKUP` |
| `SMPE.LAB.*.BKUP4` | Backup copies of the CSI, `SMPPTS`, `SMPSCDS` and the four distribution libraries (`AXYZMAC`, `AXYZSRC`, `AXYZMOD`, `AXYZDATA`) | `M04L01-BACKUP4` (restored by `M04L01-RESTOR4`) |
| `SMPE.LAB.*.BKUP5` | Backup copies of the CSI, `SMPPTS`, `SMPSCDS`, the four target libraries (`SXYZMAC`, `SXYZSRC`, `SXYZLOAD`, `SXYZDATA`) and the distribution libraries | `M05L01-BACKUP5` (restored by `M05L01-RESTOR5`) |
| `SMPE.LAB.SMPLTS6`, `SMPLTS2` | PDSE, RECFM U (`SMPLTS` for `TGT1` and `TGT2`) | `M06L01-ALLOC6` |
| `SMPE.LAB.SMPSCDS2`, `SMPMTS2`, `SMPSTS2` | PDSE, FB 80 (SMP/E data sets of `TGT2`) | `M06L01-ALLOC6` |
| `SMPE.LAB.SABCMAC`, `AABCMAC`, `SDEFMAC`, `ADEFMAC` | PDSE, FB 80 (macro libraries of ABC and DEF) | `M06L01-ALLOC6` |
| `SMPE.LAB.SABCLOAD`, `AABCMOD`, `SDEFLOAD`, `ADEFMOD` | PDSE, RECFM U (module libraries of ABC and DEF) | `M06L01-ALLOC6` |
| `SMPE.LAB.XYZCSL` | PDSE, RECFM U (synthetic callable library, not managed by SMP/E) | `M06L01-ALLOC6` |
| `SMPE.LAB.OBJ6`, `OBJ6B` | PDS, FB 80 (object text read through `TXLIB`) | `M06L01-ALLOC6` |
| `SMPE.LAB.ZEXP6` | Sequential VB (zone export) | `M06L09-ZONEEXP` |
| `SMPE.LAB.*.BKUP6` | Backup copies of the CSI, `SMPPTS`, the SMP/E, target and distribution libraries of Modules 1 to 6 (not `SXYZDATX`, which no lab writes to, or the original `SMPLTS`) | `M06L01-BACKUP6` (restored by `M06L01-RESTOR6`) |
| `SMPE.LAB.*.BKUP7` | Backup copies of the CSI, `SMPPTS`, the SMP/E, target and distribution libraries of all modules, including `SXYZDATX` and `SMPLTS` | `M07L01-BACKUP7` (restored by `M07L01-RESTOR7`) |
| `SMPE.LAB.SMPTLIB*` | Created by SMP/E at RECEIVE (prefix set by OPTIONS `DSPREFIX`) | SMP/E |
| `SMPE.LAB.SMPLOG`, `SMPLOGA` | Sequential | Allocate to site standards (not created by the lab jobs) |

## Zones and DDDEFs

Zones are defined by `labs/m01/uclin/M01L01-ZONES.smpcntl`. DDDEFs are added by `labs/m01/jcl/M01L01-DDDEFS.jcl`. Work-file DDDEFs (`SMPWRK1` to `SMPWRK6`, `SYSUT1` to `SYSUT4`) are added in Module 2 by `labs/m02/uclin/M02L01-WORKDD.smpcntl`; they are needed before any RECEIVE, APPLY or ACCEPT job runs. Target zone DDDEFs for Module 3 (libraries, `SMPLTS`, `MACLIB`, `MODGEN` and the `SYSLIB` concatenation) are added by `labs/m03/uclin/M03L01-TZDDDEF.smpcntl`; `SXYZDATX` is intentionally left without a DDDEF for M03-L07. Module 4 adds `ACCJCLIN` to the `DLB1` zone entry (`labs/m04/uclin/M04L01-DZONE.smpcntl`) and seven DDDEFs to `DLB1` (`AXYZMOD`, `AXYZDATA`, `SMPSCDS`, `SMPSTS`, `MACLIB`, `MODGEN` and `SYSLIB` with `CONCAT(MACLIB,MODGEN,AXYZMAC)`) from `labs/m04/uclin/M04L01-DZDDDEF.smpcntl`, which makes 20 DDDEFs in `DLB1` in all (3 from Module 1, 10 from Module 2, 7 from Module 4).

## Module 6

Module 6 adds target zone `TGT2` and distribution zone `DLB2` to `SMPE.LAB.CSI`, and zone set `ZSET6` (`TGT1`, `TGT2`), with `labs/m06/uclin/M06L02-ZONES6.smpcntl`. `labs/m06/uclin/M06L02-DDDEF6.smpcntl` adds DDDEFs `SABCMAC`, `SABCLOAD`, `AABCMAC`, `AABCMOD` and `XYZCSL` to `TGT1`, repoints the `TGT1` `SMPLTS` DDDEF to `SMPE.LAB.SMPLTS6`, adds the SMP/E, DEF and work-file DDDEFs to `TGT2`, and adds `ADEFMAC` and `ADEFMOD` to `DLB2`. Module 6 jobs choose the zone with `SET BDY` in `SMPCNTL`.

The lab installs `HABC100` in `TGT1` and `HDEF100` in `TGT2`, and uses `UA00040` to `UA00046` with source ID `LABM06`. Nothing is accepted. `M06L01-RESTOR6` is the only rollback for Module 6; the Module 3, 4 and 5 restore jobs are stale. `RESTOR6` does not delete `SMPE.LAB.ZEXP6`.

Expected state at the end of Module 6: `TGT1` has the Module 5 SYSMODs plus `HABC100`, `UA00040` to `UA00044` and `UA00046` applied; `TGT2` has `HDEF100` and `UA00045` applied; `DEFLMOD1` is tied to `TGT1` by `LINK MODULE`; `TGT3` and `TGT4` do not exist.

## Shared procedure

`labs/env/proc/SMPPROC.jcl` is copied into `SMPE.LAB.PROCLIB`. Job members use `JCLLIB ORDER=SMPE.LAB.PROCLIB`.

## Reset

To rebuild the environment, delete the data sets above and rerun M01-L01. Later modules add zones and entries to the same CSI; they state in their own prerequisites what must be reset.

Module 5 allocates no data sets other than the `BKUP5` copies. It adds elements through SYSMODs: `XYZMAC3` (`UA00030`), `XYZMAC5` (`UA00036`), `XYZMAC6` (`UA00037`, not installed at the end of the module), `XYZMAC8` (`UA00038`), `XYZSRC3` (`UA00034`) and `XYZSRC4` (`UA00035`), and it changes `XYZMAC1` through `UA00032` and `UA00033`. The SYSMOD packages in `labs/m05/mcs` (`UA00030` to `UA00038`) go to `SMPE.LAB.SMPPTFIN` and the three HOLDDATA members (`HOLDM05`, `HOLDM05E`, `HOLDM05R`) to `SMPE.LAB.HOLDDATA`, under the member names shown in the file names. `UA00036` and `UA00037` are functions with the `UA` prefix, because `NPRE` is valid only in functions. No zone or DDDEF changes are made. Module 5 uses `UA00030` to `UA00038` and the source ID `LABM05`; `UA00039` is unused and `UA00040` to `UA00049` are left for Module 6.

The Module 5 restore job `M05L01-RESTOR5` replaces `M03L01-RESTORE` and `M04L01-RESTOR4` as the rollback for Module 5 labs. Do not use the older jobs: they restore the CSI as it was in Modules 3 and 4, which no longer matches the libraries.

At the end of Module 5, `TGT1` has `UA00002`, `UA00003`, `UA00030`, `UA00032`, `UA00034`, `UA00035`, `UA00036` and `UA00038` applied. `UA00033`, `UA00004` and `UA00037` are received and not applied. `UA00031` is rejected. Nothing new is accepted, except `UA00001` if `M05L01-ACCUA1` was needed.

## Module 7

Module 7 allocates no data sets other than the `BKUP7` copies, adds no zones and changes no DDDEFs or `OPTIONS`. `M07L01-BACKUP7` and `M07L01-RESTOR7` are the only backup and restore pair for Module 7; the Module 3 to 6 restore jobs are stale.

The SYSMOD packages `UA00050` to `UA00053` in `labs/m07/mcs` go to `SMPE.LAB.SMPPTFIN` and `HOLDM07` to `SMPE.LAB.HOLDDATA`. They add macros `XYZM7A` to `XYZM7D` under `HXYZ110`, use source ID `LABM07`, and define two synthetic FIXCAT holds (APARs `AXYZ007` and `AXYZ008`, categories `XYZLAB.*`) and one SYSTEM hold. `UA00054` to `UA00059` are unused.

Expected state at the end of Module 7: the Module 6 state plus `UA00050` to `UA00053` applied in `TGT1`. Nothing is accepted. `UA00033`, `UA00004` and `UA00037` remain received and not applied.

`labs/m07/jcl/M07-RCVORDR.jcl` is a `RECEIVE ORDER` template. It is not part of any lab: it needs an IBM customer number, a certificate and network access.
