# Medix App Flow Diagram

Open this in any Mermaid renderer (GitHub markdown, mermaid.live, VS Code extension, etc.)

```mermaid
flowchart TD
    subgraph Entry
        A[MedixApp<br/>App Entry Point]
    end

    subgraph Dashboard
        B[DashboardView<br/>Main Hub]
        B1[Settings Icon]
        B2[EKG Tile]
        B3[Patients Tile]
        B4[History Tile]
        B5[Connect/Disconnect]
    end

    subgraph Settings
        C[SettingsView<br/>Configuration]
        C1[Facility Name Modal]
        C2[Appearance Picker]
        C3[Filter Pickers x3]
        C4[Demo Password Alert]
    end

    subgraph EKG["EKG Recording Flow"]
        D[EKGView<br/>Real-Time Monitor]
        D1[PatientSearchModal<br/>Select Patient]
        D2[DeviceListModal<br/>Connect Device]
        D3["Recording<br/>10s | 30s | 60s | ∞"]
        D4[ECGAnalysisService<br/>SDK Analysis]
        D5[ECGPDFGenerator<br/>PDF Creation]
        D6[PDFPreviewView<br/>View & Share PDF]
    end

    subgraph Patients["Patient Management"]
        E[PatientsListView<br/>Patient List]
        E1[AddPatientView<br/>Add/Edit Patient]
        E2[PatientRecordingsView<br/>Patient History]
    end

    subgraph History
        F[RecordingHistoryView<br/>All Recordings]
    end

    %% Entry
    A --> B

    %% Dashboard navigation
    B --- B1 & B2 & B3 & B4 & B5
    B1 -->|gear icon| C
    B2 -->|tap tile| D
    B3 -->|tap tile| E
    B4 -->|tap tile| F
    B5 -->|sheet| D2

    %% Settings modals
    C --- C1 & C2 & C3 & C4

    %% EKG flow
    D -->|on appear<br/>if no patient| D1
    D1 -->|patient selected| D
    D1 -->|"+ button"| E1
    D -->|on appear<br/>if not connected| D2
    D2 -->|connected| D
    D -->|tap Record| D3
    D3 -->|auto-stop or<br/>manual stop| D4
    D4 -->|analysis complete| D5
    D5 -->|PDF ready| D6
    D6 -->|Done| B

    %% Patient management
    E -->|"+ FAB"| E1
    E -->|pencil icon| E1
    E -->|clipboard icon| E2
    E -->|heart icon| D
    E2 -->|tap recording| D6

    %% Recording history
    F -->|tap recording| D6

    %% Styling
    style A fill:#0B1120,stroke:#00E676,color:#fff
    style B fill:#162235,stroke:#00E676,color:#fff
    style D fill:#162235,stroke:#FF5252,color:#fff
    style E fill:#162235,stroke:#FFC107,color:#fff
    style F fill:#162235,stroke:#00E676,color:#fff
    style C fill:#162235,stroke:#FFC107,color:#fff

    style D3 fill:#FF5252,stroke:#FF5252,color:#fff
    style D4 fill:#0B1120,stroke:#00E676,color:#00E676
    style D5 fill:#0B1120,stroke:#00E676,color:#00E676
    style D6 fill:#fff,stroke:#333,color:#333

    style B2 fill:#FF5252,color:#fff
    style B3 fill:#FFC107,color:#000
    style B4 fill:#00E676,color:#000
```

## Screen Inventory

| # | Screen | File | Presentation |
|---|--------|------|-------------|
| 1 | Dashboard | `DashboardView.swift` | Root (NavigationStack) |
| 2 | Settings | `DashboardView.swift` (SettingsView) | NavigationDestination |
| 3 | EKG Monitor | `EKGView.swift` | NavigationDestination |
| 4 | Patient Search | `PatientSearchModal.swift` | Sheet (on EKG appear) |
| 5 | Device List | `DeviceListModal.swift` | Sheet |
| 6 | Patients List | `PatientsListView.swift` | NavigationDestination |
| 7 | Add/Edit Patient | `AddPatientView.swift` | Sheet |
| 8 | Patient Recordings | `PatientsListView.swift` (PatientRecordingsView) | Sheet |
| 9 | Recording History | `RecordingHistoryView.swift` | NavigationDestination |
| 10 | PDF Preview | `RecordingHistoryView.swift` (PDFPreviewView) | FullScreenCover |

## Recording Data Flow

```
User taps Record
    → ECGViewManager.startBuffering()
    → Timer counts down (captureSeconds)
    → ECGViewManager.stopBuffering() → [[NSNumber]] (12 leads)
    → Trim to last N seconds (for 10s option)
    → Background thread:
        → ECGAnalysisService.analyze() → ECGAnalysisResult
        → ECGPDFGenerator.generatePDF() → PDF file path
    → Main thread:
        → Save ECGRecording to SwiftData
        → Show PDFPreviewView
```
