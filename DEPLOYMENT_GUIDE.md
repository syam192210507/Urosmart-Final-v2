# UroSmart Deployment Guide

## 📦 Server Deployment (Backend)

### Files to Upload to Your Server:

```
backend_php/
├── api/                          ← UPLOAD ENTIRE FOLDER
│   ├── auth/
│   │   ├── signup.php
│   │   ├── login.php
│   │   ├── check-email.php
│   │   ├── reset-password-email.php
│   │   ├── change-password.php
│   │   └── delete-account.php
│   ├── reports/
│   │   ├── index.php
│   │   └── next-case-number.php
│   └── feedback/
│       └── submit.php
├── db_connect.php               ← UPLOAD (update credentials)
├── email_helper.php             ← UPLOAD
├── fl.php                       ← UPLOAD (federated learning endpoint)
├── server_train.py              ← UPLOAD (FL aggregation script)
├── urosmart_schema.sql          ← Use to create database
├── .htaccess                    ← UPLOAD (URL rewriting)
├── verify_setup.php             ← UPLOAD (optional, for testing)
├── run_training.sh              ← UPLOAD (FL automation)
├── setup_cron.sh                ← UPLOAD (FL automation setup)
└── vendor/                      ← UPLOAD (Composer dependencies)
```

### Directories to Create on Server:

```bash
# Create these empty directories with write permissions
mkdir -p uploads reports fl_updates models logs
chmod 755 uploads reports fl_updates models logs
```

---

## 🛠️ Server Setup Steps:

### 1. Upload Files
```bash
# Using FTP/SFTP, upload the backend_php folder to your server
# Typical path: /var/www/html/urosmart/ or /public_html/urosmart/
```

### 2. Update Configuration

#### `db_connect.php` - Database credentials
```php
$host = 'localhost';           // Your DB host
$dbname = 'urosmart_db';       // Your database name
$username = 'your_db_user';    // Your DB username
$password = 'your_db_pass';    // Your DB password
```

#### `email_helper.php` - Email SMTP settings (if using)
```php
$mail->Host = 'smtp.gmail.com';
$mail->Username = 'your-email@gmail.com';
$mail->Password = 'your-app-password';
```

### 3. Database Setup
```bash
# SSH into your server
mysql -u your_user -p

# Create database
CREATE DATABASE urosmart_db;

# Import schema
mysql -u your_user -p urosmart_db < urosmart_schema.sql
```

### 4. Set Permissions
```bash
chmod 644 *.php
chmod 755 api/
chmod 755 uploads/ reports/ fl_updates/ models/ logs/
chmod +x run_training.sh setup_cron.sh server_train.py
```

### 5. Install Python Dependencies (for FL)
```bash
pip3 install numpy  # If not already installed
```

### 6. Setup Federated Learning Automation
```bash
cd /path/to/backend_php
./setup_cron.sh
# Choose frequency (e.g., every 6 hours)
```

### 7. Test Backend
```bash
# Visit in browser:
https://yourdomain.com/urosmart/verify_setup.php

# Should show green checkmarks for all components
```

---

## 📱 iOS App Deployment

### Files You DON'T Upload (These stay in your project):

```
frontend/
└── UroSmart/     ← Xcode project folder
    ├── All .swift files
    ├── Assets.xcassets
    ├── model2_float32.tflite
    └── Info.plist
```

### Before App Store Submission:

#### 1. Update `AppConfig.swift`
```swift
// Change from localhost to your production server
static let apiBaseURL = "https://yourdomain.com/urosmart/api"
static let flApiBaseURL = "https://yourdomain.com/urosmart"
```

#### 2. Update App Settings in Xcode

**Project Settings:**
- Bundle Identifier: `com.yourcompany.urosmart`
- Version: `1.0`
- Build: `1`
- Team: Your Apple Developer Team
- Signing: Automatic or Manual

**Capabilities:**
- Background Modes (if using FL background sync)
- Push Notifications (if needed)

**Info.plist:**
- App Name
- Privacy descriptions:
  - Camera Usage: "To capture microscopy images"
  - Photo Library: "To select images for analysis"

#### 3. Build for Release
```
1. Select "Any iOS Device (arm64)" as target
2. Product → Archive
3. Upload to App Store Connect
4. Submit for review
```

---

## ✅ Deployment Checklist

### Server Side:
- [ ] Upload all PHP files to server
- [ ] Upload Python script (`server_train.py`)
- [ ] Update `db_connect.php` with production credentials
- [ ] Create database and import `urosmart_schema.sql`
- [ ] Create required directories (uploads, reports, fl_updates, models, logs)
- [ ] Set correct permissions
- [ ] Upload Composer vendor folder (or run `composer install`)
- [ ] Setup cron job for FL training automation
- [ ] Test with `verify_setup.php`
- [ ] Upload initial TFLite model to `models/urosmart_model.tflite`

### iOS App Side:
- [ ] Update `AppConfig.swift` with production URLs
- [ ] Update Bundle Identifier
- [ ] Set Version and Build number
- [ ] Configure signing with your Apple Developer account
- [ ] Add Privacy descriptions in Info.plist
- [ ] Test on physical device
- [ ] Archive and upload to App Store Connect
- [ ] Fill in App Store metadata (screenshots, description, etc.)
- [ ] Submit for review

---

## 🔐 Security Notes

### Before Going Live:

1. **Remove dev OTP exposure:**
   - No need to edit, already using email-based reset

2. **Enable HTTPS:**
   - Get SSL certificate (Let's Encrypt is free)
   - Update URLs to use `https://`

3. **Secure database:**
   - Use strong passwords
   - Disable remote root login

4. **File permissions:**
   - PHP files: `644`
   - Directories: `755`
   - No `777` permissions!

5. **Remove test files:**
   ```bash
   rm verify_setup.php  # After initial verification
   ```

---

## 📊 Post-Deployment Monitoring

### Check These Regularly:

1. **FL Training Logs:**
   ```bash
   tail -f logs/fl_training_$(date +%Y%m%d).log
   ```

2. **Database Growth:**
   ```sql
   SELECT COUNT(*) FROM reports;
   SELECT COUNT(*) FROM training_updates;
   ```

3. **Storage Usage:**
   ```bash
   du -sh uploads/ reports/ fl_updates/
   ```

4. **Server Errors:**
   ```bash
   tail -f /var/log/apache2/error.log  # or nginx
   ```

---

## 🚀 Quick Deploy Commands

### Upload Backend (via SCP):
```bash
# From your local machine:
scp -r backend_php/* user@yourserver.com:/var/www/html/urosmart/

# Or using rsync:
rsync -avz --exclude='.DS_Store' backend_php/ user@yourserver.com:/var/www/html/urosmart/
```

### Test Endpoints:
```bash
# After upload, test:
curl https://yourdomain.com/urosmart/verify_setup.php
curl -X POST https://yourdomain.com/urosmart/api/auth/login.php \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"test123"}'
```

---

## 📞 Support

If you encounter issues:
1. Check `verify_setup.php` output
2. Review server error logs
3. Verify database connection
4. Test API endpoints with curl/Postman
5. Check FL training logs

Good luck with your deployment! 🎉
