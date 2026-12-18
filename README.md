# Smart Power Monitoring & Management System — MBSE Architecture (MATLAB System Composer)

![MATLAB](https://img.shields.io/badge/MATLAB-R2026a-0076A8?style=flat-square)
![System Composer](https://img.shields.io/badge/Tool-System%20Composer%2026.1-blue?style=flat-square)
![MBSE](https://img.shields.io/badge/Methodology-MBSE%20%2F%20ISO%2029148-purple?style=flat-square)
![Edge Node](https://img.shields.io/badge/Edge%20Node-ESP32--S3%20%2B%20BL0942-E7352C?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)

A full **Model-Based Systems Engineering (MBSE)** architecture package for a **Smart Power Monitoring & Management System (SPM)** targeting multi-tenant boarding houses (up to 50 rooms per deployment), developed in **MATLAB R2026a (`System Composer 26.1` + `Requirements Toolbox 26.1`)**.

All stereotypes, interface dictionaries, 3-level functional decompositions, 4-level physical architectures, functional-to-physical allocations, bidirectional requirement traceability links, and 13 high-resolution exports are constructed programmatically by [`build_spm_model.m`](build_spm_model.m) and audited end-to-end by [`verify_spm_model.m`](verify_spm_model.m).

---

## Automated Verification Summary

Running `build_spm_model; r = verify_spm_model()` reports **`ALL VERIFICATION CHECKS PASSED (100% CONSISTENT, 0 ORPHAN)`**:

| Audit Axis | Verified Metrics |
| :--- | :--- |
| **Vertical Requirements Traceability** | `12` Stakeholder Needs (`SN`) → `6` Operational Requirements (`OR`) → `54` System Requirements (`SR`, EARS / ISO 29148) ↔ `54` Test Cases (`TC-01..TC-49`) linked 1-to-1 to test anchors in `verify_spm_model.m` (`0` orphan) |
| **Functional Architecture (`SPM_Functional.slx`)** | `7` External Entities (`EXT-01..07`) + `8` Top Functions (`F1..F8`) → `25` Leaf Sub-Functions (`F1.1..F8.4`) across `4` Kossiakoff Swimlanes |
| **Physical Architecture (`SPM_Physical.slx`)** | `20` Primary Components (`P01..P20`) split into Edge Room Unit (`S1_UnitKamarEdge`: `P01..P14`) & Cloud Subsystem (`S2_SubsistemCloud`: `P15..P20`), plus `6` Level-4 subcomponents (`P02.1–P02.2`, `P05.1–P05.4`) |
| **Allocation Matrix (`SPM_Allocation.mldatx`)** | `89` total allocations (`28` Responsible + `61` Support) under Concept `ALC_01_Konsep_K1` (`0` unallocated sub-functions, `0` idle components) |
| **Interface Dictionary (`SPM_Interfaces.sldd`)** | `8` typed ICD interfaces (`IF-01..IF-08`) + `3` internal RTOS interfaces (`IF-INT-*`), `6` typed `ValueType` definitions, `0` unconnected ports |
| **Native Architecture Views** | `5` grouped Architecture Views (`V1..V5`) automatically verified and exported |
| **Concept `K1` Engineering & TCO** | Edge BOM: `Rp 349,000` \| 3-Year Cloud Share: `Rp 255,053` \| 3-Year TCO: `Rp 736,053/room` (`39.6%` savings vs PLN 1,300 VA new connection at `Rp 1,218,000`) \| Isolation: `5,000 VAC` / `10.0 mm` creepage (`HF115F`), `6.0 mm` (`P01`) |

---

## Key Architecture Views (`exports/`)

### 1. Functional Architecture — 4 Kossiakoff Swimlanes (`V1`)
![Functional 4 Swimlanes](exports/View_V1_Functional_4_Swimlane.svg)

### 2. Physical System Hierarchy — Edge `S1` & Cloud `S2` (`V2`)
![Physical System Hierarchy](exports/View_V2_Physical_System_Hierarchy.svg)

### 3. HV / LV Galvanic Isolation Zones (`V3`)
Separates `HV_220VAC` mains & `BL0942` floating sensing from the `5 kVAC` `IsolationBarrier` (`HLK-PM01`, `HF115F` latching/power relay, `BL0942` opto/UART boundary) and `LV_3V3_5V` logic.

![HV LV Galvanic Isolation](exports/View_V3_HV_LV_Galvanic_Isolation.svg)

### 4. Spotlight — Closed-Loop Cutoff Verification Path (`V4`)
![Spotlight Cutoff Closed Loop](exports/View_V4_Spotlight_Cutoff_ClosedLoop.svg)

### 5. Single-Point-of-Failure (SPOF) Critical Components (`V5`)
![SPOF Critical Components](exports/View_V5_SPOF_Critical_Components.svg)

<details>
<summary>View All 8 High-Resolution Functional & Physical Decomposition PNGs (300 DPI)</summary>

| Diagram | Description | File |
| :--- | :--- | :--- |
| Functional Context Root | `EXT-01..07` ↔ `SYS_FunctionalArchitecture` | [`01_SPM_Functional_Context_Root.png`](exports/01_SPM_Functional_Context_Root.png) |
| Functional Flow `F1..F8` | Internal flow across `F1..F8` | [`02_SPM_Functional_F1_to_F8.png`](exports/02_SPM_Functional_F1_to_F8.png) |
| Physical Context Root | `EXT-01..07` ↔ `SYS_SmartPowerSystem` | [`03_SPM_Physical_Context_Root.png`](exports/03_SPM_Physical_Context_Root.png) |
| System Hierarchy | `S1_UnitKamarEdge` & `S2_SubsistemCloud` | [`04_SPM_Physical_System_Hierarchy.png`](exports/04_SPM_Physical_System_Hierarchy.png) |
| Edge Room Unit (`S1`) | Hardware (`P01..P07`) & FreeRTOS tasks (`P08..P14`) | [`05_SPM_Physical_S1_UnitKamarEdge.png`](exports/05_SPM_Physical_S1_UnitKamarEdge.png) |
| Cloud Subsystem (`S2`) | MQTT Broker, API, Billing & Dashboard (`P15..P20`) | [`06_SPM_Physical_S2_SubsistemCloud.png`](exports/06_SPM_Physical_S2_SubsistemCloud.png) |
| SMPS & Hold-Up ISR (`P02`) | `HLK-PM01` + `SY6280` + Hold-up power-loss NVS ISR | [`07_SPM_Physical_P02_SMPS_PowerLoss.png`](exports/07_SPM_Physical_P02_SMPS_PowerLoss.png) |
| ESP32-S3 Internals (`P05`) | Dual-core LX7, AES-XTS Flash, Wi-Fi STA/SoftAP, WDT | [`08_SPM_Physical_P05_ESP32S3_Internals.png`](exports/08_SPM_Physical_P05_ESP32S3_Internals.png) |

</details>

---

## Repository Structure

```text
matlab-mbse-smart-power-system/
├── build_spm_model.m                 # 6-stage programmatic MBSE model builder & exporter
├── verify_spm_model.m                # 5-axis automated consistency & traceability auditor
├── SPM_Profile.xml                   # Custom System Composer stereotypes & link types
├── SPM_Interfaces.sldd               # Typed DataInterface / PhysicalInterface dictionary
├── SPM_Functional.slx                # 3-level functional architecture + View V1
├── SPM_Physical.slx                  # 4-level physical architecture + Views V2..V5
├── SPM_Allocation.mldatx             # 89 functional-to-physical allocations (ALC_01_Konsep_K1)
├── SPM_Requirements.slreqx           # 12 SN, 6 OR, 54 SR, and 54 TC requirements tree
├── *~*.slmx                          # Bidirectional Requirement/Model/Code link sets
├── SPM_*Enum.m                       # Simulink.IntEnumType definitions for View grouping
├── exports/                          # 8 PNG (300 DPI) + 5 SVG Architecture View exports
├── LICENSE
└── README.md
```

---

## Quickstart (MATLAB R2026a+)

1. Open MATLAB with **System Composer** and **Requirements Toolbox** installed and set the working directory to the repo root.
2. Rebuild and run the full automated verification suite:
   ```matlab
   build_spm_model;
   results = verify_spm_model();
   ```
3. Inspect the models and traceability matrices interactively:
   ```matlab
   open_system('SPM_Functional');
   open_system('SPM_Physical');
   systemcomposer.allocation.open('SPM_Allocation');
   slreq.editor;
   ```

---

## Authors & Credits

Developed by **Group 06 — Computer Engineering, Faculty of Computer Science (FILKOM), Universitas Brawijaya**:
- **Muhammad Minanur Rohman**
- **Muhammad Zaki Firmansyah**
- **Muhammad Raihan A. A.**
- **Maulana Rheza Saputra**

## License

Licensed under the [MIT License](LICENSE).
