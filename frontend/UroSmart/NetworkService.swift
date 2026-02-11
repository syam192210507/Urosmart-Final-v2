import Foundation

/// Backend API service for authentication and reports
actor NetworkService {
    static let shared = NetworkService()
    
    // Configure your backend URL here
    private let baseURL = AppConfig.apiBaseURL
    private let pythonBaseURL = AppConfig.pythonApiBaseURL
    
    private let connectivity = ConnectivityMonitor.shared
    private let keychain = KeychainHelper.shared
    
    private init() {}
    
    // MARK: - Authentication
    
    func signup(phoneNumber: String, email: String, password: String) async throws -> User {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/signup.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "phone_number": phoneNumber,
            "email": email,
            "password": password
        ]
        request.httpBody = try JSONEncoder().encode(body)
        
        print("📤 Signup request to: \(url)")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ Invalid response type")
            throw NetworkError.invalidResponse
        }
        
        print("← Signup response: HTTP \(httpResponse.statusCode)")
        
        if httpResponse.statusCode == 409 {
            if let message = parseError(from: data) {
                throw NetworkError.serverError(message)
            }
            throw NetworkError.duplicateUser
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let message = parseError(from: data) {
                print("❌ Server error: \(message)")
                throw NetworkError.serverError(message)
            } else if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Server error (raw): \(errorString)")
            }
            throw NetworkError.invalidResponse
        }
        
        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
        
        // Save access token to keychain
        _ = keychain.save(authResponse.access_token, forKey: KeychainHelper.Key.accessToken)
        
        print("✅ Signup successful, user ID: \(authResponse.user.id)")
        return authResponse.user
    }
    
    // Helper to parse errors even if PHP outputs warnings before JSON
    private func parseError(from data: Data) -> String? {
        // 1. Try standard decoding
        if let jsonError = try? JSONDecoder().decode([String: String].self, from: data),
           let message = jsonError["error"] {
            return message
        }
        
        // 2. Try to find JSON object within string (skips PHP warnings)
        if let string = String(data: data, encoding: .utf8),
           let start = string.firstIndex(of: "{"),
           let end = string.lastIndex(of: "}") {
            let jsonString = String(string[start...end])
            if let cleanData = jsonString.data(using: .utf8),
               let jsonError = try? JSONDecoder().decode([String: String].self, from: cleanData),
               let message = jsonError["error"] {
                return message
            }
        }
        return nil
    }
    
    func login(email: String, password: String) async throws -> User {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/login.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "email": email,
            "password": password
        ]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
        
        // Save access token to keychain
        _ = keychain.save(authResponse.access_token, forKey: KeychainHelper.Key.accessToken)
        
        return authResponse.user
    }
    
    func forgotPassword(phoneNumber: String) async throws -> String {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/forgot-password.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["phone_number": phoneNumber]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        // For dev, we might get an OTP back. In prod, just a message.
        struct ForgotResponse: Codable {
            let message: String
            let otp: String? // Changed from dev_otp to otp to match PHP
        }
        
        let result = try JSONDecoder().decode(ForgotResponse.self, from: data)
        return result.otp ?? result.message
    }
    
    func resetPassword(phoneNumber: String, otp: String, newPassword: String) async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/reset-password.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "phone_number": phoneNumber,
            "otp": otp,
            "new_password": newPassword
        ]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Server error: \(errorString)")
                // Try to parse JSON error
                if let jsonError = try? JSONDecoder().decode([String: String].self, from: data),
                   let message = jsonError["error"] {
                    throw NetworkError.serverError(message)
                }
            }
            throw NetworkError.invalidResponse
        }
    }
    
    // New email-based password reset methods
    func checkEmailExists(email: String) async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/check-email.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["email": email]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        if httpResponse.statusCode == 404 {
            throw NetworkError.serverError("Email not registered")
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Server error: \(errorString)")
                if let jsonError = try? JSONDecoder().decode([String: String].self, from: data),
                   let message = jsonError["error"] {
                    throw NetworkError.serverError(message)
                }
            }
            throw NetworkError.invalidResponse
        }
    }
    
    func resetPasswordWithEmail(email: String, newPassword: String) async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/auth/reset-password-email.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "email": email,
            "new_password": newPassword
        ]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Server error: \(errorString)")
                if let jsonError = try? JSONDecoder().decode([String: String].self, from: data),
                   let message = jsonError["error"] {
                    throw NetworkError.serverError(message)
                }
            }
            throw NetworkError.invalidResponse
        }
    }
    
    func changePassword(email: String, currentPassword: String, newPassword: String) async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(baseURL)/auth/change-password.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body = [
            "email": email,
            "current_password": currentPassword,
            "new_password": newPassword
        ]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        if httpResponse.statusCode == 401 {
            throw AuthError.invalidCredentials
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Password change error: \(errorString)")
            }
            throw NetworkError.invalidResponse
        }
    }
    
    func deleteAccount() async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(baseURL)/auth/delete-account.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ Account deletion error: \(errorString)")
            }
            throw NetworkError.invalidResponse
        }
    }
    
    // MARK: - Reports
    
    func uploadFile(fileURL: URL, type: String) async throws -> String {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        // 1. Prepare URL and Request
        let url = URL(string: "\(baseURL)/files/upload.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        // 2. Prepare Body
        var body = Data()
        let fileData = try Data(contentsOf: fileURL)
        let filename = fileURL.lastPathComponent
        let mimeType = type == "image" ? "image/jpeg" : "application/pdf"
        
        // --Boundary
        // Content-Disposition: form-data; name="type"
        //
        // image
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"type\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(type)\r\n".data(using: .utf8)!)
        
        // --Boundary
        // Content-Disposition: form-data; name="file"; filename="filename.jpg"
        // Content-Type: image/jpeg
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n".data(using: .utf8)!)
        
        // --Boundary--
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // 3. Send
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("❌ File upload error: \(errorString)")
            }
            throw NetworkError.serverError("File upload failed")
        }
        
        struct UploadResponse: Decodable {
            let filename: String
        }
        
        let uploadResponse = try JSONDecoder().decode(UploadResponse.self, from: data)
        print("✅ Uploaded \(type): \(uploadResponse.filename)")
        return uploadResponse.filename
    }

    func uploadReport(_ report: StoredReport) async throws -> String {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        let url = URL(string: "\(baseURL)/reports/index.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add auth token if available (optional for development)
        if let token = keychain.get(forKey: KeychainHelper.Key.accessToken) {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        // 1. Upload Images and PDF if they exist locally
        var serverImagePaths: [String] = []
        var serverPdfPath: String? = nil
        
        let reportsDir = ReportStore.shared.reportsDirectory
        
        // Upload Image
        if let imageFileName = report.imageFileName {
            let imageURL = reportsDir.appendingPathComponent(imageFileName)
            if FileManager.default.fileExists(atPath: imageURL.path) {
                do {
                    print("📤 Uploading image for report \(report.caseNumber)...")
                    let serverFilename = try await uploadFile(fileURL: imageURL, type: "image")
                    serverImagePaths.append(serverFilename)
                } catch {
                    print("⚠️ Failed to upload image: \(error). Proceeding without it.")
                }
            }
        }
        
        // Upload PDF
        let pdfURL = reportsDir.appendingPathComponent(report.pdfFileName)
        if FileManager.default.fileExists(atPath: pdfURL.path) {
            do {
                print("📤 Uploading PDF for report \(report.caseNumber)...")
                let serverFilename = try await uploadFile(fileURL: pdfURL, type: "pdf")
                serverPdfPath = serverFilename
            } catch {
                print("⚠️ Failed to upload PDF: \(error). Proceeding without it.")
            }
        }
        
        // Transform to backend format
        let backendReport: [String: Any] = [
            "case_number": report.caseNumber,
            "yeast_present": report.analysis.yeast.present,
            "yeast_count": report.analysis.yeast.present ? 1 : 0,
            "yeast_confidence": report.analysis.yeast.confidence,
            "triple_phosphate_present": report.analysis.triplePhosphate.present,
            "triple_phosphate_count": report.analysis.triplePhosphate.present ? 1 : 0,
            "triple_phosphate_confidence": report.analysis.triplePhosphate.confidence,
            "calcium_oxalate_present": report.analysis.calciumOxalate.present,
            "calcium_oxalate_count": report.analysis.calciumOxalate.present ? 1 : 0,
            "calcium_oxalate_confidence": report.analysis.calciumOxalate.confidence,
            "squamous_cells_present": report.analysis.squamousCells.present,
            "squamous_cells_count": report.analysis.squamousCells.present ? 1 : 0,
            "squamous_cells_confidence": report.analysis.squamousCells.confidence,
            "uric_acid_present": report.analysis.uricAcid.present,
            "uric_acid_count": report.analysis.uricAcid.present ? 1 : 0,
            "uric_acid_confidence": report.analysis.uricAcid.confidence,
            "image_paths": serverImagePaths.isEmpty ? "[]" : String(data: try! JSONSerialization.data(withJSONObject: serverImagePaths), encoding: .utf8)!,
            "pdf_path": serverPdfPath ?? NSNull() // Can be null
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: backendReport)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        if httpResponse.statusCode == 409 {
            throw NetworkError.duplicateCaseNumber
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        // Parse the response to extract the backend-assigned ID
        struct CreateReportResponse: Decodable {
            struct ReportData: Decodable {
                let id: Int
            }
            let report: ReportData
        }
        
        let createResponse = try JSONDecoder().decode(CreateReportResponse.self, from: data)
        return String(createResponse.report.id)
    }
    
    func getNextCaseNumber() async throws -> String {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(baseURL)/reports/next-case-number.php")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        struct NextCaseResponse: Decodable {
            let case_number: String
        }
        
        let result = try JSONDecoder().decode(NextCaseResponse.self, from: data)
        return result.case_number
    }
    
    func fetchReports() async throws -> [StoredReport] {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        // Get access token from keychain
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(baseURL)/reports/index.php")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        // Decode backend response
        struct BackendReportResponse: Decodable {
            let reports: [BackendReport]
        }
        
        struct BackendReport: Decodable {
            let id: Int
            let case_number: String
            let report_date: String
            let results: BackendAnalysisResults
            let pdf_path: String?
            let image_paths: String? // JSON string
        }
        
        struct BackendAnalysisResults: Decodable {
            let yeast: BackendDetection
            let triple_phosphate: BackendDetection
            let calcium_oxalate: BackendDetection
            let squamous_cells: BackendDetection
            let uric_acid: BackendDetection
        }
        
        struct BackendDetection: Decodable {
            let present: Bool
            let confidence: Double
        }
        
        let decodedResponse = try JSONDecoder().decode(BackendReportResponse.self, from: data)
        
        // Map to StoredReport and download images
        var storedReports: [StoredReport] = []
        
        for backendReport in decodedResponse.reports {
            // Parse date
            let date = ISO8601DateFormatter().date(from: backendReport.report_date) ?? Date()
            
            // Map analysis results
            let analysis = AnalysisResult(
                yeast: ObjectDetection(name: "Yeast", present: backendReport.results.yeast.present, confidence: backendReport.results.yeast.confidence),
                triplePhosphate: ObjectDetection(name: "Triple Phosphate", present: backendReport.results.triple_phosphate.present, confidence: backendReport.results.triple_phosphate.confidence),
                calciumOxalate: ObjectDetection(name: "Calcium Oxalate", present: backendReport.results.calcium_oxalate.present, confidence: backendReport.results.calcium_oxalate.confidence),
                squamousCells: ObjectDetection(name: "Squamous Cells", present: backendReport.results.squamous_cells.present, confidence: backendReport.results.squamous_cells.confidence),
                uricAcid: ObjectDetection(name: "Uric Acid", present: backendReport.results.uric_acid.present, confidence: backendReport.results.uric_acid.confidence)
            )
            
            // Download image if available
            var imageFileName: String? = nil
            if let imagePaths = backendReport.image_paths,
               !imagePaths.isEmpty,
               let imagePathData = imagePaths.data(using: .utf8),
               let pathsArray = try? JSONSerialization.jsonObject(with: imagePathData) as? [String],
               let firstImagePath = pathsArray.first {
                
                // Download the image from server with authentication
                guard let imageUrl = URL(string: "\(baseURL)/files/download.php?type=image&file=\(firstImagePath)"),
                      let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
                    print("⚠️ Cannot download image: missing URL or token")
                    continue
                }
                
                var imageRequest = URLRequest(url: imageUrl)
                imageRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                
                if let (imageData, response) = try? await URLSession.shared.data(for: imageRequest),
                   let httpResponse = response as? HTTPURLResponse,
                   (200...299).contains(httpResponse.statusCode) {
                    // Save to local documents directory
                    let localFileName = "image_\(backendReport.id).jpg"
                    let localURL = ReportStore.shared.reportsDirectory.appendingPathComponent(localFileName)
                    
                    try? imageData.write(to: localURL)
                    imageFileName = localFileName
                    print("✅ Downloaded image for report \(backendReport.id)")
                } else {
                    print("⚠️ Failed to download image for report \(backendReport.id)")
                }
            }
            
            // Download PDF if available
            var pdfFileName: String? = nil
            if let serverPdfPath = backendReport.pdf_path, !serverPdfPath.isEmpty {
                guard let pdfUrl = URL(string: "\(baseURL)/files/download.php?type=pdf&file=\(serverPdfPath)"),
                      let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
                    print("⚠️ Cannot download PDF: missing URL or token")
                    continue
                }
                
                var pdfRequest = URLRequest(url: pdfUrl)
                pdfRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                
                if let (pdfData, response) = try? await URLSession.shared.data(for: pdfRequest),
                   let httpResponse = response as? HTTPURLResponse,
                   (200...299).contains(httpResponse.statusCode) {
                    // Save to local documents directory with server filename
                    let localURL = ReportStore.shared.reportsDirectory.appendingPathComponent(serverPdfPath)
                    
                    try? pdfData.write(to: localURL)
                    pdfFileName = serverPdfPath
                    print("✅ Downloaded PDF for report \(backendReport.id)")
                } else {
                    print("⚠️ Failed to download PDF for report \(backendReport.id)")
                }
            }
            
            let storedReport = StoredReport(
                id: String(backendReport.id),
                caseNumber: backendReport.case_number,
                date: date,
                analysis: analysis,
                pdfFileName: pdfFileName ?? "",
                imageFileName: imageFileName
            )
            
            storedReports.append(storedReport)
        }
        
        return storedReports
    }
    
    func downloadReportPDF(fileName: String) async throws -> URL {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(baseURL)/files/download.php?type=pdf&file=\(fileName)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (localURL, response) = try await URLSession.shared.download(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        // Move to documents directory
        let destinationURL = ReportStore.shared.reportsDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: destinationURL)
        try FileManager.default.moveItem(at: localURL, to: destinationURL)
        
        return destinationURL
    }
    
    /// Delete a report from the server
    /// - Parameter reportId: The ID of the report to delete
    func deleteReport(reportId: String) async throws {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let endpoint = "\(baseURL)/reports/delete.php"
        guard let url = URL(string: endpoint) else {
            throw NetworkError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "report_id": reportId
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        // Check status code
        if httpResponse.statusCode == 401 {
            throw NetworkError.unauthorized
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to parse error message
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = json["error"] as? String ?? json["message"] as? String {
                throw NetworkError.serverError(message)
            }
            throw NetworkError.invalidResponse
        }
        
        print("✅ Deleted report from server: \(reportId)")
    }
    
    // MARK: - Federated Learning
    
    /// Check if a new model version is available
    func checkModelUpdates(currentVersion: Int) async throws -> ModelUpdateCheck {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        var components = URLComponents(string: "\(pythonBaseURL)/model/check")!
        components.queryItems = [URLQueryItem(name: "version", value: "\(currentVersion)")]
        
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        return try JSONDecoder().decode(ModelUpdateCheck.self, from: data)
    }
    
    /// Download the latest global model from the federated server
    func getLatestModel() async throws -> GlobalModelResponse {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(pythonBaseURL)/model/latest")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        return try JSONDecoder().decode(GlobalModelResponse.self, from: data)
    }
    
    /// Submit local model updates to the federated server
    func submitModelUpdate(
        deviceId: String,
        version: Int,
        weightUpdates: [String: [Double]],
        numSamples: Int,
        trainingLoss: Double,
        validationAccuracy: Double
    ) async throws -> ModelUpdateResponse {
        guard connectivity.isOnline else {
            throw NetworkError.offline
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw NetworkError.unauthorized
        }
        
        let url = URL(string: "\(pythonBaseURL)/model/update")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "device_id": deviceId,
            "version": version,
            "weight_updates": weightUpdates,
            "num_samples": numSamples,
            "training_loss": trainingLoss,
            "validation_accuracy": validationAccuracy
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        return try JSONDecoder().decode(ModelUpdateResponse.self, from: data)
    }
    // MARK: - FL API (php_api)
    
    struct FLGlobalModelInfo: Codable {
        let status: String
        let version: String
        let download_url: String
    }
    
    /// Get the latest global model info from fl.php
    func fetchGlobalFLModelInfo() async throws -> FLGlobalModelInfo {
        guard connectivity.isOnline else { throw NetworkError.offline }
        
        let url = URL(string: "\(AppConfig.flApiBaseURL)/fl.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let body = "action=get_global_model"
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.invalidResponse
        }
        
        return try JSONDecoder().decode(FLGlobalModelInfo.self, from: data)
    }
    
    /// Upload gradients to fl.php
    func uploadFLGradients(clientId: String, gradientsJSON: String) async throws {
        guard connectivity.isOnline else { throw NetworkError.offline }
        
        let url = URL(string: "\(AppConfig.flApiBaseURL)/fl.php")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        // Encode parameters
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "action", value: "upload_gradients"),
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "gradients", value: gradientsJSON)
        ]
        
        // Use form-encoded body
        request.httpBody = components.query?.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            if let str = String(data: data, encoding: .utf8) {
                print("❌ FL Upload Error: \(str)")
            }
            throw NetworkError.invalidResponse
        }
        
        // Check for success status in JSON
        if let json = try? JSONDecoder().decode([String: String].self, from: data),
           json["status"] == "error" {
             throw NetworkError.serverError(json["message"] ?? "Unknown error")
        }
    }
}


// MARK: - Models

struct AuthResponse: Codable {
    let user: User
    let access_token: String
}


// MARK: - Errors

enum NetworkError: LocalizedError {
    case offline
    case invalidResponse
    case serverError(String)
    case unauthorized
    case duplicateCaseNumber
    case duplicateUser
    
    var errorDescription: String? {
        switch self {
        case .offline:
            return "No internet connection"
        case .invalidResponse:
            return "Invalid server response"
        case .serverError(let message):
            return message
        case .unauthorized:
            return "Please login to continue"
        case .duplicateCaseNumber:
            return "Case number already exists"
        case .duplicateUser:
            return "User with this email or phone already exists"
        }
    }
}

// MARK: - Federated Learning Models

/// Response from checking if model updates are available
struct ModelUpdateCheck: Codable {
    let has_update: Bool
    let latest_version: Int
    let online: Bool
    let client_version: Int
}

/// Global model weights from the federated server
struct GlobalModelResponse: Codable {
    let model_available: Bool
    let version: Int?
    let weights: [String: [Double]]?
    let aggregation_timestamp: String?
    let participating_devices: Int?
    let average_accuracy: Double?
    let status: String?
    let message: String?
}

/// Response after submitting a model update
struct ModelUpdateResponse: Codable {
    let status: String
    let message: String
    let new_version: Int?
    let pending_count: Int?
    let queued: Bool?
    let threshold: Int?
}
