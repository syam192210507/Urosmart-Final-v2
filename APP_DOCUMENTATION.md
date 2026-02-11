# UroSmart - Medical Microscopy Analysis App

## 📱 Overview

UroSmart is an iOS medical imaging application that uses AI-powered computer vision to analyze urine microscopy images. The app detects and identifies various crystals and cells, generates professional PDF reports, and supports both online and offline operation with automatic data synchronization.

---

## ✨ Key Features

### 🤖 AI-Powered Analysis
- **TensorFlow Lite** object detection model (YOLO-based)
- Detects 5 types of objects:
  - Yeast cells
  - Triple Phosphate crystals
  - Calcium Oxalate crystals
  - Squamous cells
  - Uric Acid crystals
- Real-time confidence scoring
- Bounding box visualization

### 📊 Report Generation
- Professional PDF reports with analysis results
- Image thumbnails with detection overlays
- Case number tracking (sequential, no duplicates)
- Date and time stamping
- Shareable via iOS Share Sheet

### 🔄 Federated Learning
- **Privacy-preserving** on-device training
- Users verify AI predictions to improve model accuracy
- Local gradient computation (no raw images sent to server)
- Server aggregates updates from multiple users
- Automatic model updates (optional)
- Customizable training thresholds (default: 10 samples)

### 📴 Offline-First Architecture
- Full functionality without internet connection
- Local report storage and management
- Automatic background sync when online
- Local case number generation
- Queued operations sync automatically

### 👤 User Management
- Email & phone-based authentication
- Secure password reset (email-based, no OTP)
- Profile management
- Account deletion
- Multi-device support

### 📱 User Experience
- **Modern iOS design** with gradient backgrounds
- Responsive layouts for all device sizes
- Dark mode support
- SwiftUI animations and transitions
- Keyboard handling and auto-dismiss
- Loading states and error handling

---

## 🏗️ Technical Architecture

### Frontend (iOS)

**Language:** Swift 5  
**Framework:** SwiftUI  
**Minimum iOS:** 15.0+

**Key Components:**
```
├── Authentication
│   ├── AuthenticationView - Login/Signup
│   ├── AuthService - Offline-first auth logic
│   └── KeychainHelper - Secure credential storage
├── Scanning & Analysis
│   ├── ScanSubmissionView - Image upload
│   ├── ImageAnalyzer - TFLite inference
│   └── TFLiteWrapper - Model interface
├── Reports
│   ├── MedicalReportsView - Report listing
│   ├── ReportPreviewView - Report viewer
│   ├── PDFReportGenerator - PDF creation
│   └── ReportStore - Local persistence
├── Federated Learning
│   ├── LabelVerificationView - User label correction
│   ├── FederatedLearningManager - Local training
│   └── LocalAggregationStore - Data storage
└── Profile
    ├── ProfileView - User settings
    └── FeedbackView - User feedback
```

**ML Model:**
- `model2_float32.tflite` (43 MB)
- Input: 640x640x3 RGB image
- Output: Bounding boxes + class probabilities
- 5 detection classes

**Storage:**
- **Keychain:** Passwords, tokens
- **UserDefaults:** User preferences, cached data
- **FileManager:** PDFs, images, reports JSON

---

### Backend (PHP)

**Server:** Apache/Nginx  
**Language:** PHP 8.0+  
**Database:** MySQL/MariaDB  
**Dependencies:** Composer (PHPMailer)

**Key Endpoints:**
```
api/
├── auth/
│   ├── signup.php - User registration
│   ├── login.php - User authentication
│   ├── check-email.php - Email verification
│   ├── reset-password-email.php - Password reset
│   ├── change-password.php - Password update
│   └── delete-account.php - Account deletion
├── reports/
│   ├── index.php - CRUD operations
│   └── next-case-number.php - Sequential numbering
├── feedback/
│   └── submit.php - User feedback collection
└── fl.php - Federated learning endpoint
```

**Database Schema:**
```sql
users
├── id (INT, PRIMARY KEY)
├── phone_number (VARCHAR)
├── email (VARCHAR, UNIQUE)
├── password_hash (VARCHAR)
└── created_at (TIMESTAMP)

reports
├── id (INT, PRIMARY KEY)
├── user_id (INT, FOREIGN KEY)
├── case_number (VARCHAR, UNIQUE)
├── report_date (TIMESTAMP)
├── yeast_present (BOOLEAN)
├── yeast_confidence (DECIMAL)
├── ... (other detection fields)
└── created_at (TIMESTAMP)

feedbacks
├── id (INT, PRIMARY KEY)
├── user_id (INT, FOREIGN KEY)
├── rating (INT)
├── comments (TEXT)
└── timestamp (TIMESTAMP)

training_updates
├── id (INT, PRIMARY KEY)
├── client_id (VARCHAR)
├── update_path (VARCHAR)
└── created_at (TIMESTAMP)
```

**Federated Learning:**
- `fl.php` - Receives gradient uploads, serves model info
- `server_train.py` - Aggregates gradients, updates model
- `run_training.sh` - Automation wrapper with logging
- `setup_cron.sh` - Cron job setup for periodic training

---

## 🔄 Data Flow

### Image Analysis Flow
```
User selects image
    ↓
Validate image (brightness, contrast, saturation)
    ↓
Try online analysis → Backend API
    ↓ (if fails)
Fallback to local TFLite model
    ↓
Generate PDF report
    ↓
Save locally + Queue for sync
    ↓
Show preview → Label Verification → Feedback
    ↓
Sync to backend when online
```

### Federated Learning Flow
```
User uploads image
    ↓
AI makes predictions
    ↓
User views report
    ↓
Label Verification screen appears
    ↓
User verifies/corrects predictions
    ↓
Collect as training sample (image + verified labels)
    ↓
After 10 samples: Compute local gradients
    ↓
Upload gradients to backend (NOT raw images)
    ↓
Server aggregates from multiple clients
    ↓
Update global model
    ↓
Clients download improved model (optional)
```

### Offline Sync Flow
```
User performs action offline
    ↓
Save locally + Add to sync queue
    ↓
Monitor connectivity
    ↓
When online: Process queue
    ↓
Sync reports, resolve conflicts
    ↓
Update local cache
```

---

## 🔐 Security & Privacy

### Authentication
- ✅ Bcrypt password hashing (PHP)
- ✅ Secure keychain storage (iOS)
- ✅ JWT tokens for API authorization
- ✅ Password strength requirements (6+ chars)

### Federated Learning Privacy
- ✅ **No raw images sent to server**
- ✅ Only gradient updates transmitted
- ✅ Differential privacy (optional enhancement)
- ✅ User can skip label verification
- ✅ Local model training on-device

### Data Protection
- ✅ HTTPS required for production
- ✅ SQL injection prevention (prepared statements)
- ✅ Input validation on all endpoints
- ✅ No sensitive data in logs

---

## 📊 Performance

### App Size
- **Frontend:** ~119 MB (43 MB model + code/assets)
- **Backend:** 43 MB (deployable package)

### Response Times
- **Local analysis:** < 1 second
- **Report generation:** < 2 seconds
- **Backend sync:** 2-5 seconds (network dependent)

### Offline Capability
- ✅ Image analysis
- ✅ Report generation
- ✅ Report viewing
- ✅ Case number generation
- ✅ User authentication (after first login)

---

## 🚀 Deployment

### iOS App Store
1. Update `AppConfig.swift` with production URLs
2. Set Bundle ID and signing
3. Archive in Xcode
4. Upload to App Store Connect
5. Submit for review

### Backend Server
1. Upload PHP files to web server
2. Configure `db_connect.php` with DB credentials
3. Import `urosmart_schema.sql`
4. Create directories: `uploads/`, `reports/`, `fl_updates/`, `models/`
5. Set permissions (755 for dirs, 644 for files)
6. Upload TFLite model to `models/`
7. Setup SSL certificate (Let's Encrypt)
8. Configure cron for FL automation: `./setup_cron.sh`

---

## 🔧 Configuration

### AppConfig.swift (iOS)
```swift
// API Endpoints
static let apiBaseURL = "https://yourdomain.com/urosmart/api"
static let flApiBaseURL = "https://yourdomain.com/urosmart"

// Federated Learning
static let enableFederatedLearning = true
static let minTrainingSamples = 10
static let maxTrainingSamples = 100
static let modelSyncInterval: TimeInterval = 21600 // 6 hours
```

### db_connect.php (Backend)
```php
$host = 'localhost';
$dbname = 'urosmart_db';
$username = 'db_user';
$password = 'db_password';
```

---

## 📈 Future Enhancements

### Potential Features
- [ ] Multi-image analysis (batch processing)
- [ ] Export to DICOM format
- [ ] Integration with hospital EMR systems
- [ ] Voice annotations for reports
- [ ] Advanced statistics and trends
- [ ] Model quantization (43MB → 11MB)
- [ ] Real-time collaboration
- [ ] Telemedicine integration

### ML Improvements
- [ ] Dynamic model updates (auto-download)
- [ ] A/B testing framework
- [ ] Model performance monitoring
- [ ] Edge case detection
- [ ] Multi-model ensemble

---

## 📞 Support & Contact

For technical support or questions:
- Check `DEPLOYMENT_GUIDE.md` for deployment help
- Review `backend_php/AUTOMATION_SETUP.md` for FL automation
- Database schema in `backend_php/urosmart_schema.sql`

---

## 📄 License

Proprietary - All rights reserved

---

## 🏥 Medical Disclaimer

This application is intended for educational and research purposes. It should not be used as the sole diagnostic tool for medical decisions. Always consult qualified healthcare professionals for medical diagnosis and treatment.

---

**Version:** 1.0  
**Last Updated:** January 2026  
**Technologies:** Swift, SwiftUI, TensorFlow Lite, PHP, MySQL, Federated Learning
