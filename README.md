# EMBER — Early Monitoring of Behavioral & Environmental Risk

> **Smart Vape & Cigarette Usage Monitoring and Addiction Reduction System**  
> *Final Year Major Project (2025–2026) | Department of Computer Science & Engineering, MITE*

**EMBER** is a privacy-first Flutter mHealth app that detects vaping and smoking puff gestures on-device using **YOLOv9 TFLite**, analyzes behavioral trends with **Decision Tree** and **Linear Regression** models, and provides guided **4-7-8 breathing** craving-relief tools—without storing or uploading raw video.

## Architecture

```text
Camera / Video ─▶ Dart Isolate Pre-processing ─▶ YOLOv9 TFLite Engine ─▶ Spatial & Dwell Filter
                                                                                │
Supabase Cloud (PostgreSQL + RLS, timestamps & counts only) ◀── ML Risk & Craving Predictor
```

## Key Features & ML Pipeline

- **On-Device Puff Detection:** Quantized **YOLOv9-tiny** (`assets/models/puff_detection.tflite`, `[1, 640, 640, 3]` Float32 → `[1, 6, 8400]`, 2 classes: `Vape`, `Cigarette`; mAP@50 **89.7%**, precision **88.5%**, recall **82.1%**) running inside a Dart `Isolate` via `tflite_flutter` with mirrored-preview flip handling, mouth proximity zone (`x: 0.20–0.80`, `y: 0.22–0.72`), per-class NMS, and adaptive 1.2s dwell filtering.
- **Detection Modes:** Live front-camera detection, batch video upload analysis, and manual fallback logging.
- **Behavioral Intelligence:** Decision Tree risk classifier (`Low` / `Moderate` / `High`, requires 3+ days of baseline logs) and Linear Regression craving-window predictor (requires 7+ days of history) with local push notifications.
- **Analytics & Craving Relief:** Interactive `fl_chart` trends, inter-puff intervals, smoke-free streak counter, guided **4-7-8 breathing** timer, and light/dark OLED themes.
- **Privacy by Design:** Camera frames stay strictly in RAM and are discarded immediately after inference; Supabase syncs only metadata guarded by Row-Level Security (RLS).

## Tech Stack

- **Mobile:** Flutter 3.x (Dart `^3.10.8`), `tflite_flutter`, `camera`, `image`, `fl_chart`, `provider`, `flutter_local_notifications`
- **Backend:** Supabase (Auth + PostgreSQL with RLS)
- **Model Training:** Python, PyTorch, Ultralytics YOLOv9, ONNX, `onnx2tf`

## Project Structure

```text
EMBER/
├── assets/models/puff_detection.tflite  # Quantized TFLite model
├── lib/
│   ├── core/                            # Constants, Supabase config, themes
│   ├── models/                          # PuffEvent, Session, AddictionScore, UserProfile
│   ├── screens/                         # Home, Dashboard, Detection, Video Upload, Relief
│   ├── services/                        # Backend API, ML models, TFLite FFI bridge
│   └── widgets/                         # Custom charts, dialogs, theme toggle
├── supabase/schema.sql                  # Tables, triggers, indexes, RLS policies
├── scripts/verify_tflite.py             # Tensor & validation verification
├── train_yolov9.py                      # YOLOv9 training script
├── export.py                            # Weights-to-TFLite exporter
└── pubspec.yaml
```

## Setup & Run

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.10.8`)
- Android device/emulator with camera (or Windows desktop)
- [Supabase](https://supabase.com) project

### Installation
```bash
git clone https://github.com/BioSOnline/ember-vape-monitoring.git
cd ember-vape-monitoring
flutter pub get
```

1. Run `supabase/schema.sql` in your Supabase **SQL Editor** to create tables and RLS policies.
2. Copy `.env.example` to `.env` and fill in your credentials:
   ```env
   SUPABASE_URL=https://your-project-id.supabase.co
   SUPABASE_ANON_KEY=your-anon-public-key
   ```
3. Run the app:
   ```bash
   flutter run              # Android/emulator
   flutter run -d windows   # Windows desktop
   flutter build apk --debug
   ```

## Testing & Model Workflow

```bash
flutter analyze
flutter test
python scripts/verify_tflite.py
```

Retrain and re-export the detection model:
```bash
python train_yolov9.py --epochs 20
python export.py --model runs/detect/train/weights/best.pt --target assets/models/puff_detection.tflite
python scripts/verify_tflite.py
```

## Project Team & Acknowledgments

- **Institution:** Mangalore Institute of Technology & Engineering (MITE), Moodabidri — Department of Computer Science & Engineering
- **Project Guide:** Dr. Rejeesh Rayaroth
- **Team Members:** Abdullah Kola, Adnan Irfan Rahiman, Ayush C. Umeshan, Eashan Y. Poojary

*Submitted as part of the B.E. Computer Science & Engineering academic curriculum.*

## License

Licensed under the [MIT License](LICENSE).
