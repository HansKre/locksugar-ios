import Foundation
#if canImport(LockSugarCore)
import LockSugarCore
#endif

func assertEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    if actual != expected {
        print("❌ Assertion Failed: Expected [\(expected)], got [\(actual)] - \(message) at \(file):\(line)")
        exit(1)
    }
}

func assertTrue(_ condition: Bool, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    if !condition {
        print("❌ Assertion Failed: Expected true, got false - \(message) at \(file):\(line)")
        exit(1)
    }
}

func assertFalse(_ condition: Bool, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    if condition {
        print("❌ Assertion Failed: Expected false, got true - \(message) at \(file):\(line)")
        exit(1)
    }
}

func runTest(_ name: String, block: () throws -> Void) {
    print("▶️ Running \(name)...")
    do {
        try block()
        print("✅ Passed \(name)")
    } catch {
        print("❌ Test \(name) failed with error: \(error)")
        exit(1)
    }
}

func runAsyncTest(_ name: String, block: () async throws -> Void) async {
    print("▶️ Running \(name)...")
    do {
        try await block()
        print("✅ Passed \(name)")
    } catch {
        print("❌ Test \(name) failed with error: \(error)")
        exit(1)
    }
}

print("=== Running LockSugar Test Suite ===")

runTest("CryptoUtils.sha256Hex") {
    assertEqual(
        CryptoUtils.sha256Hex("test"),
        "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
    )
    assertEqual(
        CryptoUtils.sha256Hex(""),
        "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    )
    assertEqual(
        CryptoUtils.sha256Hex("uuid-1234"),
        "af49d47531cc2985690efa69f83c285ec49e640638d105aaed1eda679509e57a"
    )
}

runTest("GlucoseReading.unitFormatting") {
    let mgReading = GlucoseReading(
        value: 124,
        valueInMgPerDl: 124,
        glucoseUnits: .mgPerDl,
        timestamp: Date()
    )
    assertEqual(mgReading.formattedValue, "124")
    
    // Always formatted as integer without float part
    let floatReading = GlucoseReading(
        value: 6.9,
        valueInMgPerDl: 124,
        glucoseUnits: .mmolPerL,
        timestamp: Date()
    )
    assertEqual(floatReading.formattedValue, "7")
    
    let floatEvenReading = GlucoseReading(
        value: 5.0,
        valueInMgPerDl: 90,
        glucoseUnits: .mmolPerL,
        timestamp: Date()
    )
    assertEqual(floatEvenReading.formattedValue, "5")
}

runTest("GlucoseReading.staleness") {
    let now = Date()
    let freshReading = GlucoseReading(
        value: 120,
        valueInMgPerDl: 120,
        glucoseUnits: .mgPerDl,
        timestamp: now.addingTimeInterval(-15 * 60)
    )
    assertFalse(freshReading.isStale(relativeTo: now))
    
    let staleReading = GlucoseReading(
        value: 120,
        valueInMgPerDl: 120,
        glucoseUnits: .mgPerDl,
        timestamp: now.addingTimeInterval(-21 * 60)
    )
    assertTrue(staleReading.isStale(relativeTo: now))
}

runTest("GlucoseZone.classificationAndColors") {
    // Threshold tests based on glucoseConfig.ts
    assertEqual(GlucoseZone.zone(for: 50), .veryLow)
    assertEqual(GlucoseZone.zone(for: 69), .veryLow)
    assertEqual(GlucoseZone.zone(for: 70), .low)
    assertEqual(GlucoseZone.zone(for: 99), .low)
    assertEqual(GlucoseZone.zone(for: 100), .normal)
    assertEqual(GlucoseZone.zone(for: 155), .normal)
    assertEqual(GlucoseZone.zone(for: 156), .elevated)
    assertEqual(GlucoseZone.zone(for: 189), .elevated)
    assertEqual(GlucoseZone.zone(for: 190), .high)
    assertEqual(GlucoseZone.zone(for: 249), .high)
    assertEqual(GlucoseZone.zone(for: 250), .veryHigh)
    assertEqual(GlucoseZone.zone(for: 350), .veryHigh)
    
    // Hex colors
    assertEqual(GlucoseZone.veryLow.hexColor, "#8B0000")
    assertEqual(GlucoseZone.low.hexColor, "#FF9800")
    assertEqual(GlucoseZone.normal.hexColor, "#4CAF50")
    assertEqual(GlucoseZone.elevated.hexColor, "#FF9800")
    assertEqual(GlucoseZone.high.hexColor, "#F44336")
    assertEqual(GlucoseZone.veryHigh.hexColor, "#8B0000")
}

runTest("GlucoseReading.trendArrows") {
    let reading1 = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: 1)
    assertEqual(reading1.trendArrowSymbol, "↓")
    
    let reading2 = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: 2)
    assertEqual(reading2.trendArrowSymbol, "↘")
    
    let reading3 = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: 3)
    assertEqual(reading3.trendArrowSymbol, "→")
    
    let reading4 = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: 4)
    assertEqual(reading4.trendArrowSymbol, "↗")
    
    let reading5 = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: 5)
    assertEqual(reading5.trendArrowSymbol, "↑")
    
    let readingNil = GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: Date(), trendArrow: nil)
    assertEqual(readingNil.trendArrowSymbol, "→")
}

runTest("GlucoseReading.calculateTrendArrowAbbottDefinitions") {
    let now = Date()
    let prev15 = now.addingTimeInterval(-15 * 60)
    
    // 1. Delta +17 in 15 min: rate = 17 / 15 = 1.133 mg/dL/min -> 4 (↗ Rising)
    let curRising = GlucoseReading(value: 156, valueInMgPerDl: 156, glucoseUnits: .mgPerDl, timestamp: now)
    let prevRising = GlucoseReading(value: 139, valueInMgPerDl: 139, glucoseUnits: .mgPerDl, timestamp: prev15)
    let arrowRising = GlucoseReading.calculateTrendArrow(current: curRising, previous: prevRising)
    assertEqual(arrowRising, 4)
    assertEqual(GlucoseReading.arrowSymbol(for: arrowRising), "↗")
    
    // 2. Delta +35 in 15 min: rate = 35 / 15 = 2.333 mg/dL/min -> 5 (↑ Rising quickly)
    let curRisingFast = GlucoseReading(value: 174, valueInMgPerDl: 174, glucoseUnits: .mgPerDl, timestamp: now)
    let arrowRisingFast = GlucoseReading.calculateTrendArrow(current: curRisingFast, previous: prevRising)
    assertEqual(arrowRisingFast, 5)
    assertEqual(GlucoseReading.arrowSymbol(for: arrowRisingFast), "↑")
    
    // 3. Delta +5 in 15 min: rate = 5 / 15 = 0.333 mg/dL/min -> 3 (→ Changing slowly / Stable)
    let curStable = GlucoseReading(value: 144, valueInMgPerDl: 144, glucoseUnits: .mgPerDl, timestamp: now)
    let arrowStable = GlucoseReading.calculateTrendArrow(current: curStable, previous: prevRising)
    assertEqual(arrowStable, 3)
    assertEqual(GlucoseReading.arrowSymbol(for: arrowStable), "→")
    
    // 4. Delta -18 in 15 min: rate = -18 / 15 = -1.2 mg/dL/min -> 2 (↘ Falling)
    let curFalling = GlucoseReading(value: 121, valueInMgPerDl: 121, glucoseUnits: .mgPerDl, timestamp: now)
    let arrowFalling = GlucoseReading.calculateTrendArrow(current: curFalling, previous: prevRising)
    assertEqual(arrowFalling, 2)
    assertEqual(GlucoseReading.arrowSymbol(for: arrowFalling), "↘")
    
    // 5. Delta -35 in 15 min: rate = -35 / 15 = -2.333 mg/dL/min -> 1 (↓ Falling quickly)
    let curFallingFast = GlucoseReading(value: 104, valueInMgPerDl: 104, glucoseUnits: .mgPerDl, timestamp: now)
    let arrowFallingFast = GlucoseReading.calculateTrendArrow(current: curFallingFast, previous: prevRising)
    assertEqual(arrowFallingFast, 1)
    assertEqual(GlucoseReading.arrowSymbol(for: arrowFallingFast), "↓")
    
    // 6. resolvingTrendArrow helper
    let resolved = curRising.resolvingTrendArrow(with: [prevRising])
    assertEqual(resolved.trendArrow, 4)
    assertEqual(resolved.trendArrowSymbol, "↗")
}

runTest("GlucoseForecastCalculator.projections") {
    let now = Date()
    
    // 1. Sparse data (< 3 points) returns empty
    let sparse = [
        GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: now)
    ]
    let sparseProj = GlucoseForecastCalculator.calculateProjection(from: sparse)
    assertTrue(sparseProj.isEmpty)
    
    // 2. Falling trend: 130 -> 120 -> 110 -> 100 (every 10 minutes)
    let fallingHistory = [
        GlucoseReading(value: 130, valueInMgPerDl: 130, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-30 * 60)),
        GlucoseReading(value: 120, valueInMgPerDl: 120, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-20 * 60)),
        GlucoseReading(value: 110, valueInMgPerDl: 110, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-10 * 60)),
        GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: now)
    ]
    let fallingProj = GlucoseForecastCalculator.calculateProjection(from: fallingHistory, minutesAhead: 30)
    assertTrue(!fallingProj.isEmpty)
    assertTrue(fallingProj.count >= 2)
    // First projected point should be lower than last reading (100)
    assertTrue(fallingProj[0].value < 100.0)
    // Points should continue to descend
    assertTrue(fallingProj.last!.value < fallingProj[0].value)
    // Uncertainty band widens over time
    let firstBandWidth = fallingProj[0].upperBound - fallingProj[0].lowerBound
    let lastBandWidth = fallingProj.last!.upperBound - fallingProj.last!.lowerBound
    assertTrue(lastBandWidth > firstBandWidth)
    
    // 3. Rising trend: 90 -> 100 -> 110 -> 120
    let risingHistory = [
        GlucoseReading(value: 90, valueInMgPerDl: 90, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-30 * 60)),
        GlucoseReading(value: 100, valueInMgPerDl: 100, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-20 * 60)),
        GlucoseReading(value: 110, valueInMgPerDl: 110, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-10 * 60)),
        GlucoseReading(value: 120, valueInMgPerDl: 120, glucoseUnits: .mgPerDl, timestamp: now)
    ]
    let risingProj = GlucoseForecastCalculator.calculateProjection(from: risingHistory, minutesAhead: 30)
    assertTrue(!risingProj.isEmpty)
    assertTrue(risingProj[0].value > 120.0)
    assertTrue(risingProj.last!.value > risingProj[0].value)
    
    // 4. Cone width check: verify tight confidence funnel
    let totalBandWidthAtEnd = risingProj.last!.upperBound - risingProj.last!.lowerBound
    // At 30 minutes, total band width should be tight (under 25 mg/dL), NOT explosive (e.g. 60+ mg/dL)
    assertTrue(totalBandWidthAtEnd < 25.0)
    assertTrue(totalBandWidthAtEnd > 15.0)
    
    // 5. 1-minute streaming data interval does NOT cause uncertainty explosion
    var streamingHistory: [GlucoseReading] = []
    for m in (0...30).reversed() {
        let val = 120.0 + Double(30 - m) * 0.5
        streamingHistory.append(GlucoseReading(value: val, valueInMgPerDl: val, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-Double(m) * 60)))
    }
    let streamingProj = GlucoseForecastCalculator.calculateProjection(from: streamingHistory, minutesAhead: 30)
    assertTrue(!streamingProj.isEmpty)
    let streamingEndBandWidth = streamingProj.last!.upperBound - streamingProj.last!.lowerBound
    assertTrue(streamingEndBandWidth < 25.0)
}

runTest("LibreLinkUpResponses.decodeGraph") {
    let jsonString = """
    {
      "status": 0,
      "data": {
        "connection": {
          "id": "sample-conn",
          "patientId": "patient-uuid-1",
          "targetLow": 70,
          "targetHigh": 180,
          "uom": 1,
          "glucoseMeasurement": {
            "FactoryTimestamp": "4/1/2026 7:14:42 AM",
            "Timestamp": "4/1/2026 10:14:42 AM",
            "type": 1,
            "ValueInMgPerDl": 182,
            "TrendArrow": 3,
            "TrendMessage": null,
            "MeasurementColor": 2,
            "GlucoseUnits": 1,
            "Value": 182,
            "isHigh": false,
            "isLow": false
          }
        }
      }
    }
    """
    
    let data = Data(jsonString.utf8)
    let response = try JSONDecoder().decode(LLUGraphResponse.self, from: data)
    assertEqual(response.status, 0)
    let measurement = response.data?.connection?.glucoseMeasurement
    assertTrue(measurement != nil)
    assertEqual(measurement?.value, 182.0)
    assertEqual(measurement?.glucoseUnits, 1)
    
    let reading = GlucoseReading(measurement: measurement!)
    assertTrue(reading != nil)
    assertEqual(reading?.formattedValue, "182")
}

runTest("KeychainHelper.inMemory") {
    let keychain = KeychainHelper(service: "test.service", accessGroup: nil, useInMemoryFallbackForTests: true)
    keychain.email = "test@example.com"
    keychain.password = "secret123"
    keychain.jwtToken = "jwt.token.abc"
    
    assertEqual(keychain.email, "test@example.com")
    assertEqual(keychain.password, "secret123")
    assertEqual(keychain.jwtToken, "jwt.token.abc")
    
    keychain.clearAll()
    assertTrue(keychain.email == nil)
    assertTrue(keychain.password == nil)
    assertTrue(keychain.jwtToken == nil)
}

runTest("SharedStorage.cacheAndRetrieve") {
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    
    assertEqual(storage.apiBaseUrl, SharedStorage.defaultBaseUrl)
    assertEqual(storage.apiMinimumVersion, SharedStorage.defaultMinimumVersion)
    
    storage.accountIdHash = "hash123"
    storage.patientId = "patient-abc"
    storage.apiBaseUrl = "https://api-eu.libreview.io"
    storage.apiMinimumVersion = "4.17.0"
    
    let sampleReading = GlucoseReading(
        value: 135,
        valueInMgPerDl: 135,
        glucoseUnits: .mgPerDl,
        timestamp: Date()
    )
    storage.cachedGlucoseReading = sampleReading
    
    assertEqual(storage.accountIdHash, "hash123")
    assertEqual(storage.patientId, "patient-abc")
    assertEqual(storage.apiBaseUrl, "https://api-eu.libreview.io")
    assertEqual(storage.apiMinimumVersion, "4.17.0")
    assertEqual(storage.cachedGlucoseReading?.formattedValue, "135")
}

runTest("SharedStorage.historyAndTargets") {
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    
    // Initially empty
    assertTrue(storage.cachedGlucoseHistory.isEmpty)
    assertTrue(storage.targetLow == nil)
    assertTrue(storage.targetHigh == nil)
    
    // Store targets and history
    storage.targetLow = 70.0
    storage.targetHigh = 180.0
    assertEqual(storage.targetLow, 70.0)
    assertEqual(storage.targetHigh, 180.0)
    
    let now = Date()
    let history = [
        GlucoseReading(value: 110, valueInMgPerDl: 110, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-15 * 60)),
        GlucoseReading(value: 115, valueInMgPerDl: 115, glucoseUnits: .mgPerDl, timestamp: now)
    ]
    storage.cachedGlucoseHistory = history
    assertEqual(storage.cachedGlucoseHistory.count, 2)
    assertEqual(storage.cachedGlucoseHistory[0].valueInMgPerDl, 110.0)
    assertEqual(storage.cachedGlucoseHistory[1].valueInMgPerDl, 115.0)
    
    // Test dynamic Y-axis setting
    assertTrue(storage.isDynamicYAxisEnabled == true) // Default true
    storage.isDynamicYAxisEnabled = false
    assertEqual(storage.isDynamicYAxisEnabled, false)
    storage.isDynamicYAxisEnabled = true
    assertEqual(storage.isDynamicYAxisEnabled, true)
    
    // Test chart history duration setting
    assertEqual(storage.chartHistoryDurationHours, 3.0) // Default 3.0
    storage.chartHistoryDurationHours = 6.0
    assertEqual(storage.chartHistoryDurationHours, 6.0)
    storage.chartHistoryDurationHours = 12.0
    assertEqual(storage.chartHistoryDurationHours, 12.0)
    
    // Clear all
    storage.clearAll()
    assertTrue(storage.cachedGlucoseHistory.isEmpty)
    assertTrue(storage.targetLow == nil)
    assertTrue(storage.targetHigh == nil)
    assertTrue(storage.isDynamicYAxisEnabled == true)
    assertEqual(storage.chartHistoryDurationHours, 3.0)
}

// MARK: - Client & Network Flow Tests

await runAsyncTest("LibreLinkUpClient.minimumVersionRetry") {
    MockURLProtocol.reset()
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    let keychain = KeychainHelper(useInMemoryFallbackForTests: true)
    let session = MockURLProtocol.makeMockSession()
    let client = LibreLinkUpClient(session: session, keychain: keychain, storage: storage)
    
    var requestCount = 0
    MockURLProtocol.requestHandler = { request in
        requestCount += 1
        if requestCount == 1 {
            // Return 403 with minimumVersion requirement
            let json = """
            {
                "status": 403,
                "data": { "minimumVersion": "4.18.0" }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 403, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        } else {
            // Verify version header was updated in retry
            assertEqual(request.value(forHTTPHeaderField: "version"), "4.18.0")
            let json = """
            {
                "status": 0,
                "data": {
                    "authTicket": { "token": "test-jwt-token" },
                    "user": { "id": "test-user-id" }
                }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
    }
    
    let (jwt, accountIdHash) = try await client.login(email: "user@test.com", password: "pwd")
    assertEqual(jwt, "test-jwt-token")
    assertEqual(accountIdHash, CryptoUtils.sha256Hex("test-user-id"))
    assertEqual(storage.apiMinimumVersion, "4.18.0")
    assertEqual(requestCount, 2)
}

await runAsyncTest("LibreLinkUpClient.regionRedirect") {
    MockURLProtocol.reset()
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    let keychain = KeychainHelper(useInMemoryFallbackForTests: true)
    let session = MockURLProtocol.makeMockSession()
    let client = LibreLinkUpClient(session: session, keychain: keychain, storage: storage)
    
    var requestCount = 0
    MockURLProtocol.requestHandler = { request in
        requestCount += 1
        if requestCount == 1 {
            // Return 200 with redirect to region "de"
            let json = """
            {
                "status": 0,
                "data": {
                    "redirect": true,
                    "region": "de"
                }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        } else {
            // Verify request goes to redirected URL
            assertTrue(request.url!.absoluteString.starts(with: "https://api-de.libreview.io"))
            let json = """
            {
                "status": 0,
                "data": {
                    "authTicket": { "token": "de-jwt-token" },
                    "user": { "id": "de-user-id" }
                }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
    }
    
    let (jwt, _) = try await client.login(email: "de@test.com", password: "pwd")
    assertEqual(jwt, "de-jwt-token")
    assertEqual(storage.apiBaseUrl, "https://api-de.libreview.io")
    assertEqual(requestCount, 2)
}

await runAsyncTest("LibreLinkUpClient.silentTokenRenewal") {
    MockURLProtocol.reset()
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    let keychain = KeychainHelper(useInMemoryFallbackForTests: true)
    let session = MockURLProtocol.makeMockSession()
    let client = LibreLinkUpClient(session: session, keychain: keychain, storage: storage)
    
    // Store credentials in Keychain, but NO jwtToken or patientId
    keychain.email = "silent@test.com"
    keychain.password = "pass123"
    
    MockURLProtocol.requestHandler = { request in
        let urlStr = request.url!.absoluteString
        if urlStr.contains("/llu/auth/login") {
            let json = """
            {
                "status": 0,
                "data": {
                    "authTicket": { "token": "new-jwt-token" },
                    "user": { "id": "patient-user-id" }
                }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        } else if urlStr.contains("/llu/connections") && !urlStr.contains("/graph") {
            let json = """
            {
                "status": 0,
                "data": [
                    { "patientId": "target-patient-uuid", "firstName": "Alice" }
                ]
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        } else if urlStr.contains("/graph") {
            let json = """
            {
                "status": 0,
                "data": {
                    "connection": {
                        "glucoseMeasurement": {
                            "Timestamp": "4/1/2026 11:00:00 AM",
                            "ValueInMgPerDl": 115,
                            "GlucoseUnits": 0,
                            "Value": 115
                        }
                    }
                }
            }
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
        fatalError("Unexpected URL: \(urlStr)")
    }
    
    let reading = try await client.fetchCurrentReading()
    assertEqual(reading.formattedValue, "115")
    assertEqual(keychain.jwtToken, "new-jwt-token")
    assertEqual(storage.patientId, "target-patient-uuid")
    assertEqual(storage.cachedGlucoseReading?.formattedValue, "115")
}

await runAsyncTest("LibreLinkUpClient.freshestReadingFromGraphData") {
    MockURLProtocol.reset()
    let defaults = UserDefaults(suiteName: "test.suite.\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    let keychain = KeychainHelper(useInMemoryFallbackForTests: true)
    let session = MockURLProtocol.makeMockSession()
    let client = LibreLinkUpClient(session: session, keychain: keychain, storage: storage)
    
    // Stale measurement in connection.glucoseMeasurement (10:00 AM), fresher measurement in graphData (10:15 AM)
    MockURLProtocol.requestHandler = { request in
        let json = """
        {
            "status": 0,
            "data": {
                "connection": {
                    "glucoseMeasurement": {
                        "Timestamp": "4/1/2026 10:00:00 AM",
                        "ValueInMgPerDl": 100,
                        "GlucoseUnits": 0,
                        "Value": 100
                    }
                },
                "graphData": [
                    {
                        "Timestamp": "4/1/2026 9:45:00 AM",
                        "ValueInMgPerDl": 95,
                        "GlucoseUnits": 0,
                        "Value": 95
                    },
                    {
                        "Timestamp": "4/1/2026 10:15:00 AM",
                        "ValueInMgPerDl": 142,
                        "GlucoseUnits": 0,
                        "Value": 142
                    }
                ]
            }
        }
        """
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (response, Data(json.utf8))
    }
    
    let reading = try await client.getGraph(patientId: "p1", jwtToken: "tok", accountIdHash: "hash")
    assertEqual(reading.formattedValue, "142")
    assertEqual(reading.valueInMgPerDl, 142)
    assertEqual(reading.trendArrow, 4)
    assertEqual(reading.trendArrowSymbol, "↗")
}

runTest("TimelineScheduler.calculateNextReloadDate") {
    let now = Date()
    // 1. Fresh measurement: 1 minute ago -> next reload should be now - 1m + 5m 15s = now + 4m 15s
    let measurement1MinAgo = now.addingTimeInterval(-60)
    let reload1 = TimelineScheduler.calculateNextReloadDate(for: measurement1MinAgo, from: now)
    let expected1 = measurement1MinAgo.addingTimeInterval(5 * 60 + 15)
    assertEqual(Int(reload1.timeIntervalSince(now)), Int(expected1.timeIntervalSince(now)))
    
    // 2. Old measurement: 10 minutes ago -> target reload (now - 10m + 5m 15s) is in the past -> fallback to now + 5 min
    let oldMeasurement = now.addingTimeInterval(-10 * 60)
    let reloadOld = TimelineScheduler.calculateNextReloadDate(for: oldMeasurement, from: now)
    assertEqual(Int(reloadOld.timeIntervalSince(now)), 5 * 60)
    
    // 3. Nil measurement -> fallback to now + 5 min
    let reloadNil = TimelineScheduler.calculateNextReloadDate(for: nil, from: now)
    assertEqual(Int(reloadNil.timeIntervalSince(now)), 5 * 60)
}

runTest("GlucoseReading.deltaCalculation") {
    let now = Date()
    let current = GlucoseReading(value: 112, valueInMgPerDl: 112, glucoseUnits: .mgPerDl, timestamp: now)
    let prev1 = GlucoseReading(value: 114, valueInMgPerDl: 114, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-5 * 60))
    let prev2 = GlucoseReading(value: 110, valueInMgPerDl: 110, glucoseUnits: .mgPerDl, timestamp: now.addingTimeInterval(-10 * 60))
    
    // Negative delta (-2)
    let deltaNeg = GlucoseReading.calculateDelta(current: current, history: [prev2, prev1])
    assertEqual(deltaNeg, -2.0)
    assertEqual(GlucoseReading.formatDelta(deltaNeg), "-2")
    
    // Positive delta (+4)
    let deltaPos = GlucoseReading.calculateDelta(current: prev1, history: [prev2])
    assertEqual(deltaPos, 4.0)
    assertEqual(GlucoseReading.formatDelta(deltaPos), "+4")
    
    // Fallback for empty history
    let deltaEmpty = GlucoseReading.calculateDelta(current: current, history: [])
    assertEqual(deltaEmpty, nil)
    assertEqual(GlucoseReading.formatDelta(deltaEmpty), "--")
}

runTest("SharedStorage.widgetTapActionAndURL") {
    let defaults = UserDefaults(suiteName: "test_suite_widget_url_\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    
    // 1. Default is .libre3Direct
    assertEqual(storage.widgetTapAction, .libre3Direct)
    assertEqual(storage.resolvedWidgetURL, URL(string: "freestylelibre3://"))
    assertTrue(storage.widgetLaunchURL.absoluteString.starts(with: "locksugar://widget-tap?target="))
    assertTrue(storage.widgetLaunchURL.absoluteString.contains("freestylelibre3"))
    
    // 2. Change to .libre3Shortcut
    storage.widgetTapAction = .libre3Shortcut
    assertEqual(storage.widgetTapAction, .libre3Shortcut)
    assertEqual(storage.resolvedWidgetURL, URL(string: "shortcuts://run-shortcut?name=Libre%203"))
    assertTrue(storage.widgetLaunchURL.absoluteString.contains("shortcuts"))
    
    // 3. Change to .lockSugar
    storage.widgetTapAction = .lockSugar
    assertEqual(storage.widgetTapAction, .lockSugar)
    assertEqual(storage.resolvedWidgetURL, URL(string: "locksugar://"))
    assertEqual(storage.widgetLaunchURL, URL(string: "locksugar://open"))
    
    // 4. Change to .custom
    storage.widgetTapAction = .custom
    storage.widgetTapCustomURL = "mycgm://action"
    assertEqual(storage.widgetTapAction, .custom)
    assertEqual(storage.resolvedWidgetURL, URL(string: "mycgm://action"))
    assertTrue(storage.widgetLaunchURL.absoluteString.contains("mycgm"))
    
    // 5. Clear all restores default
    storage.clearAll()
    assertEqual(storage.widgetTapAction, .libre3Direct)
    assertEqual(storage.widgetTapCustomURL, "")
    assertEqual(storage.resolvedWidgetURL, URL(string: "freestylelibre3://"))
}

runTest("SharedStorage.insulinShortcutAndURL") {
    let defaults = UserDefaults(suiteName: "test_suite_insulin_shortcut_\(UUID().uuidString)")!
    let storage = SharedStorage(userDefaults: defaults)
    
    // 1. Default shortcut name
    assertEqual(storage.insulinShortcutName, "Insulin Timer starten")
    assertEqual(storage.resolvedInsulinTimerURL, URL(string: "shortcuts://run-shortcut?name=Insulin%20Timer%20starten"))
    
    let defaultLaunchURL = storage.insulinTimerLaunchURL
    assertTrue(defaultLaunchURL.absoluteString.starts(with: "locksugar://widget-tap?target="))
    
    // Verify parsing with URLComponents (trampoline behavior)
    let comp1 = URLComponents(url: defaultLaunchURL, resolvingAgainstBaseURL: true)
    let target1 = comp1?.queryItems?.first(where: { $0.name == "target" })?.value
    assertEqual(target1, "shortcuts://run-shortcut?name=Insulin%20Timer%20starten")
    
    // 2. Custom shortcut name
    storage.insulinShortcutName = "Bolus Timer"
    assertEqual(storage.insulinShortcutName, "Bolus Timer")
    assertEqual(storage.resolvedInsulinTimerURL, URL(string: "shortcuts://run-shortcut?name=Bolus%20Timer"))
    
    let customLaunchURL = storage.insulinTimerLaunchURL
    let comp2 = URLComponents(url: customLaunchURL, resolvingAgainstBaseURL: true)
    let target2 = comp2?.queryItems?.first(where: { $0.name == "target" })?.value
    assertEqual(target2, "shortcuts://run-shortcut?name=Bolus%20Timer")
    
    // 3. Clear all restores default
    storage.clearAll()
    assertEqual(storage.insulinShortcutName, "Insulin Timer starten")
}

runTest("GlucoseReading.deltaWithTrendArrowFormatting") {
    let now = Date()
    let reading1 = GlucoseReading(value: 112, valueInMgPerDl: 112, glucoseUnits: .mgPerDl, timestamp: now, trendArrow: 3)
    let delta1 = 5.0
    let text1 = "\(reading1.formattedValue) \(reading1.trendArrowSymbol) \(GlucoseReading.formatDelta(delta1))"
    assertEqual(text1, "112 → +5")
    
    let reading2 = GlucoseReading(value: 95, valueInMgPerDl: 95, glucoseUnits: .mgPerDl, timestamp: now, trendArrow: 2)
    let delta2 = -3.0
    let text2 = "\(reading2.formattedValue) \(reading2.trendArrowSymbol) \(GlucoseReading.formatDelta(delta2))"
    assertEqual(text2, "95 ↘ -3")
    
    let reading3 = GlucoseReading(value: 150, valueInMgPerDl: 150, glucoseUnits: .mgPerDl, timestamp: now, trendArrow: 5)
    let delta3: Double? = nil
    let text3 = delta3 != nil ? "\(reading3.formattedValue) \(reading3.trendArrowSymbol) \(GlucoseReading.formatDelta(delta3))" : "\(reading3.formattedValue) \(reading3.trendArrowSymbol)"
    assertEqual(text3, "150 ↑")
}

runTest("GlucoseReading.trendArrowDefinitions") {
    let defs = TrendArrowDefinition.allDefinitions
    assertEqual(defs.count, 5)
    
    // Check mapping 5 -> ↑
    let def5 = TrendArrowDefinition.definition(for: 5)
    assertEqual(def5.symbol, "↑")
    assertEqual(def5.title, "Rising Quickly")
    assertTrue(def5.rateMgPerDl.contains("> 2 mg/dL"))
    assertTrue(def5.rateMmolPerL.contains("> 0.11 mmol/L"))
    
    // Check mapping 3 -> → (stable)
    let def3 = TrendArrowDefinition.definition(for: 3)
    assertEqual(def3.symbol, "→")
    assertEqual(def3.title, "Changing Slowly / Stable")
    assertTrue(def3.rateMgPerDl.contains("< 1 mg/dL"))
    
    // Check mapping 1 -> ↓
    let def1 = TrendArrowDefinition.definition(for: 1)
    assertEqual(def1.symbol, "↓")
    assertEqual(def1.title, "Falling Quickly")
    
    // Fallback for nil or unknown maps to stable (3)
    let defNil = TrendArrowDefinition.definition(for: nil)
    assertEqual(defNil.symbol, "→")
    assertEqual(defNil.id, 3)
}

runTest("MarketQuote.formattingAndChangePercent") {
    assertEqual(MarketAsset.btc.displayName, "BTC")
    assertEqual(MarketAsset.lyx018.displayName, "SEMIC")
    assertEqual(MarketAsset.lyx0q9.displayName, "S&P 500")
    
    let now = Date()
    let btc = MarketQuote(asset: .btc, price: 61442.68, previousClose: 60378.20, secondaryChangePercent: 1.68, marketTime: now, fetchedAt: now)
    assertEqual(btc.formattedPrice, "$61,443")
    assertEqual(btc.formattedCompactPrice, "$61.4k")
    assertEqual(btc.trendArrowSymbol, "▲")
    assertTrue(btc.isPositive)
    assertEqual(btc.formattedChangePercent, "+1.76%")
    assertEqual(btc.formattedSecondaryChangePercent, "+1.68%")
    assertEqual(btc.formattedCompactPrimaryChange, "+1.76")
    assertEqual(btc.formattedCompactSecondaryChange, "+1.68%")
    
    let lyx018 = MarketQuote(asset: .lyx018, price: 85.21, previousClose: 79.17, marketTime: now, fetchedAt: now)
    assertEqual(lyx018.formattedPrice, "€85.21")
    assertEqual(lyx018.formattedCompactPrice, "€85.21")
    assertEqual(lyx018.trendArrowSymbol, "▲")
    assertEqual(lyx018.formattedChangePercent, "+7.63%")
    assertEqual(lyx018.formattedCompactPrimaryChange, "+7.63%")
    assertEqual(lyx018.formattedCompactSecondaryChange, nil)
    
    let lyx0q9 = MarketQuote(asset: .lyx0q9, price: 4.80, previousClose: 5.40, marketTime: now, fetchedAt: now)
    assertEqual(lyx0q9.formattedPrice, "€4.80")
    assertEqual(lyx0q9.trendArrowSymbol, "▼")
    assertFalse(lyx0q9.isPositive)
    assertEqual(lyx0q9.formattedChangePercent, "-11.1%")
}

runTest("MarketQuoteClient.parseWeekdayWeekendAndPreOpen") {
    // 1. Weekend scenario: Saturday Nov 28, 2026 -> latest marketTime & bar are Friday Nov 27 (86.0 vs Thursday 80.0 = +7.5%)
    //    Thursday timestamp: 2026-11-26 08:00 UTC (1795680000), Friday timestamp: 2026-11-27 08:00 UTC (1795766400)
    //    regularMarketTime: Friday 2026-11-27 16:30 UTC (1795797000)
    let weekendJSON = """
    {
      "chart": {
        "result": [{
          "meta": {
            "regularMarketPrice": 86.0,
            "regularMarketTime": 1795797000,
            "chartPreviousClose": 75.0,
            "exchangeTimezoneName": "Europe/Berlin"
          },
          "timestamp": [1795593600, 1795680000, 1795766400],
          "indicators": {
            "quote": [{
              "close": [78.0, 80.0, 86.0]
            }]
          }
        }]
      }
    }
    """.data(using: .utf8)!
    let weekendQuote = try MarketQuoteClient.parseChartResponse(data: weekendJSON, asset: .lyx018)
    assertEqual(weekendQuote.price, 86.0)
    assertEqual(weekendQuote.previousClose, 80.0, "Weekend must compare Friday close against Thursday close, not chartPreviousClose")
    assertEqual(weekendQuote.formattedChangePercent, "+7.50%")
    
    // 2. Early Monday open before Monday daily bar is emitted:
    //    last bar is Friday 2026-11-27 08:00 UTC (1795766400), regularMarketTime is Monday 2026-11-30 08:05 UTC (1796025900)
    let mondayEarlyJSON = """
    {
      "chart": {
        "result": [{
          "meta": {
            "regularMarketPrice": 4.95,
            "regularMarketTime": 1796025900,
            "chartPreviousClose": 4.50,
            "exchangeTimezoneName": "Europe/Berlin"
          },
          "timestamp": [1795680000, 1795766400],
          "indicators": {
            "quote": [{
              "close": [4.65, 4.80]
            }]
          }
        }]
      }
    }
    """.data(using: .utf8)!
    let mondayQuote = try MarketQuoteClient.parseChartResponse(data: mondayEarlyJSON, asset: .lyx0q9)
    assertEqual(mondayQuote.price, 4.95)
    assertEqual(mondayQuote.previousClose, 4.80, "New trading day before bar exists must compare against Friday close")
}

await runAsyncTest("MarketQuoteClient.fifteenMinuteCacheAndFallback") {
    MockURLProtocol.reset()
    let suiteName = "MarketQuoteClientTests_\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    let storage = SharedStorage(userDefaults: defaults)
    let client = MarketQuoteClient(session: MockURLProtocol.makeMockSession(), storage: storage)
    
    let makeChartJSON: (Double, Double) -> Data = { price, prev in
        """
        {
          "chart": {
            "result": [{
              "meta": {
                "regularMarketPrice": \(price),
                "regularMarketTime": 1795693312,
                "exchangeTimezoneName": "UTC"
              },
              "timestamp": [1795564800, 1795651200],
              "indicators": {
                "quote": [{
                  "close": [\(prev), \(price)]
                }]
              }
            }]
          }
        }
        """.data(using: .utf8)!
    }
    
    MockURLProtocol.requestHandler = { request in
        let urlStr = request.url?.absoluteString ?? ""
        let payload: Data
        if urlStr.contains("api.onvista.de/api/v1/funds/19930156") {
            payload = """
            {
              "quote": { "last": 85.14, "performance": 1.56, "performancePct": 1.8665, "isoCurrency": "EUR", "market": { "codeExchange": "STU" } },
              "quoteList": {
                "list": [
                  { "last": 85.54, "performance": 1.17, "performancePct": 1.3867, "isoCurrency": "EUR", "market": { "codeExchange": "GAT" } },
                  { "last": 85.44, "performance": 1.78, "performancePct": 2.1277, "isoCurrency": "EUR", "market": { "codeExchange": "LSX" } }
                ]
              }
            }
            """.data(using: .utf8)!
        } else if urlStr.contains("api.onvista.de/api/v1/funds/84105513") {
            payload = """
            {
              "quote": { "last": 4.8015, "performance": 0.0324, "performancePct": 0.6794, "isoCurrency": "EUR", "market": { "codeExchange": "GAT" } }
            }
            """.data(using: .utf8)!
        } else if urlStr.contains("api.onvista.de/api/v1/funds/99206458") {
            payload = """
            {
              "quote": { "last": 40.76, "performance": 0.51, "performancePct": 1.2671, "isoCurrency": "EUR", "market": { "codeExchange": "LSX" } }
            }
            """.data(using: .utf8)!
        } else if urlStr.contains("api.onvista.de/api/v1/crypto/BTCEUR") {
            payload = """
            {
              "quote": { "last": 55500.0, "performance": 500.0, "performancePct": 0.9091, "isoCurrency": "EUR", "market": { "codeExchange": "BFN" } }
            }
            """.data(using: .utf8)!
        } else if urlStr.contains("BTC-USD") {
            payload = makeChartJSON(61000, 60000)
        } else if urlStr.contains("BTC-EUR") {
            payload = makeChartJSON(55500, 55000)
        } else if urlStr.contains("LSMC.DE") {
            payload = makeChartJSON(85.0, 80.0)
        } else if urlStr.contains("QDVE.DE") {
            payload = makeChartJSON(40.87, 40.145)
        } else {
            payload = makeChartJSON(4.80, 4.75)
        }
        let resp = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (resp, payload)
    }
    
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    let first = await client.fetchQuotesIfNeeded(now: t0)
    assertEqual(first.count, 4)
    assertEqual(first[0].asset, .btc)
    assertEqual(first[0].formattedChangePercent, "+1.67%")
    assertEqual(first[0].formattedSecondaryChangePercent, "+0.91%")
    assertEqual(first[0].secondaryPrice, 55500.0)
    assertEqual(first[0].secondaryPreviousClose, 55000.0)
    assertEqual(first[1].asset, .lyx018)
    assertEqual(first[1].price, 85.44, "Should prefer LS Exchange (LSX) from quoteList over GAT/STU")
    assertEqual(first[1].formattedChangePercent, "+2.13%")
    assertEqual(first[1].formattedSecondaryChangePercent, nil)
    assertEqual(first[2].asset, .lyx0q9)
    assertEqual(first[2].price, 4.8015)
    assertEqual(first[3].asset, .a142n1)
    assertEqual(first[3].price, 40.76)
    assertEqual(MockURLProtocol.recordedRequests.count, 5)
    
    // Within 15 minutes (10 min later): must serve from cache with 0 new requests
    let t10m = t0.addingTimeInterval(10 * 60)
    let cached = await client.fetchQuotesIfNeeded(now: t10m)
    assertEqual(cached.count, 4)
    assertEqual(MockURLProtocol.recordedRequests.count, 5)
    
    // Force refresh within 15 minutes (e.g. widget tap): must bypass cache and fetch fresh quotes
    let forced = await client.fetchQuotesIfNeeded(now: t10m, forceRefresh: true)
    assertEqual(forced.count, 4)
    assertEqual(MockURLProtocol.recordedRequests.count, 10)
    
    // After 15 minutes from forced refresh (16 min later) with network failure: must attempt Onvista + Yahoo fallback and gracefully fall back to cache
    MockURLProtocol.requestHandler = { request in
        let resp = HTTPURLResponse(url: request.url!, statusCode: 503, httpVersion: nil, headerFields: nil)!
        return (resp, Data())
    }
    let t26m = t10m.addingTimeInterval(16 * 60)
    let fallback = await client.fetchQuotesIfNeeded(now: t26m)
    assertEqual(fallback.count, 4)
    // 3 (BTC-USD + BTCEUR Onvista + BTC-EUR Yahoo) + 2 (LYX018) + 2 (LYX0Q9) + 2 (A142N1) = 9 new requests (total 19)
    assertEqual(MockURLProtocol.recordedRequests.count, 19)
    assertEqual(fallback[0].price, 61000)
    
    // Onvista failure alone must fall back to Yahoo Xetra for ETFs and Yahoo BTC-EUR for BTC
    MockURLProtocol.requestHandler = { request in
        let urlStr = request.url?.absoluteString ?? ""
        if urlStr.contains("api.onvista.de") {
            let resp = HTTPURLResponse(url: request.url!, statusCode: 503, httpVersion: nil, headerFields: nil)!
            return (resp, Data())
        }
        let payload: Data
        if urlStr.contains("BTC-USD") {
            payload = makeChartJSON(62000, 60000)
        } else if urlStr.contains("BTC-EUR") {
            payload = makeChartJSON(56000, 55000)
        } else if urlStr.contains("LSMC.DE") {
            payload = makeChartJSON(85.0, 80.0)
        } else if urlStr.contains("QDVE.DE") {
            payload = makeChartJSON(40.87, 40.00)
        } else {
            payload = makeChartJSON(4.80, 4.75)
        }
        let resp = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (resp, payload)
    }
    let yahooFallback = await client.fetchQuotesIfNeeded(now: t26m.addingTimeInterval(20 * 60))
    assertEqual(yahooFallback.count, 4)
    assertEqual(yahooFallback[0].secondaryPrice, 56000.0)
    assertEqual(yahooFallback[1].price, 85.0)
    assertEqual(yahooFallback[2].price, 4.80)
    assertEqual(yahooFallback[3].price, 40.87)
    
    defaults.removePersistentDomain(forName: suiteName)
}

runTest("PortfolioSummary.calculateAndCommercialRounding") {
    let now = Date()
    // Reproduces screenshot values: LYX0Q9 pos ~591,556.65 (+7,900.73), BTC pos ~369,245.69 (+5,892.18) -> 960,802.33 (+13,792.91 / +1.46%)
    let spPrice = 591_556.65 / PortfolioSummary.sp500Shares
    let spPrev = (591_556.65 - 7_900.73) / PortfolioSummary.sp500Shares
    let btcPrice = 369_245.69 / PortfolioSummary.btcShares
    let btcPrev = (369_245.69 - 5_892.18) / PortfolioSummary.btcShares
    
    let quotes = [
        MarketQuote(asset: .btc, price: 61442.68, previousClose: 60378.20, secondaryPrice: btcPrice, secondaryPreviousClose: btcPrev, marketTime: now, fetchedAt: now),
        MarketQuote(asset: .lyx0q9, price: spPrice, previousClose: spPrev, marketTime: now, fetchedAt: now)
    ]
    
    guard let summary = PortfolioSummary.calculate(from: quotes) else {
        assertTrue(false, "Expected valid PortfolioSummary")
        return
    }
    // Commercial rounding: 960.802k -> 961k, +13.793k -> +14k
    assertEqual(summary.formattedTotalValue, "961k")
    assertEqual(summary.formattedTotalPercent, "+1,46%")
    assertEqual(summary.formattedSp500Percent, "+1,35")
    assertEqual(summary.formattedBtcPercent, "+1,62")
    assertEqual(summary.formattedTotalGain, "+14k")
    assertEqual(summary.formattedSp500Gain, "+7,9k")
    assertEqual(summary.formattedBtcGain, "+5,9k")
    
    // Normal Portfolio > 1M must also format as x.xxM
    let largeQuotes = [
        MarketQuote(asset: .btc, price: 66000.0, previousClose: 65000.0, secondaryPrice: 65000.0, secondaryPreviousClose: 64000.0, marketTime: now, fetchedAt: now),
        MarketQuote(asset: .lyx0q9, price: 4.90, previousClose: 4.85, marketTime: now, fetchedAt: now)
    ]
    if let largeSummary = PortfolioSummary.calculate(from: largeQuotes) {
        assertEqual(largeSummary.formattedTotalValue, "1.02M")
    } else {
        assertTrue(false, "Expected valid large PortfolioSummary")
    }
}

runTest("PortfolioSummary.calculateSemiconductors") {
    let now = Date()
    // Reproduces screenshot 2: LYX018 pos 1,871,116.10 (+39,916.00), A142N1 pos 85,336.10 (+1,026.38)
    let semicPrice = 1_871_116.10 / PortfolioSummary.semicShares
    let semicPrev = (1_871_116.10 - 39_916.00) / PortfolioSummary.semicShares
    let techPrice = 85_336.10 / PortfolioSummary.sp500TechShares
    let techPrev = (85_336.10 - 1_026.38) / PortfolioSummary.sp500TechShares
    
    let quotes = [
        MarketQuote(asset: .lyx018, price: semicPrice, previousClose: semicPrev, marketTime: now, fetchedAt: now),
        MarketQuote(asset: .a142n1, price: techPrice, previousClose: techPrev, marketTime: now, fetchedAt: now)
    ]
    
    guard let summary = PortfolioSummary.calculateSemiconductors(from: quotes) else {
        assertTrue(false, "Expected valid Semiconductors PortfolioSummary")
        return
    }
    assertEqual(summary.formattedTotalValue, "1.96M")
    assertEqual(summary.formattedTotalPercent, "+2,14%")
    assertEqual(summary.formattedSp500Percent, "+2,18")
    assertEqual(summary.formattedBtcPercent, "+1,22")
    assertEqual(summary.formattedTotalGain, "+41k")
}

runTest("MarketQuote.portfolioBtcLabelRounding") {
    let now = Date()
    // 0.44675749 * 55950 = 24,996.08 -> 25.0k
    let btc25k = MarketQuote(asset: .btc, price: 61442.68, previousClose: 60378.20, secondaryPrice: 55950.0, secondaryPreviousClose: 55020.0, marketTime: now, fetchedAt: now)
    assertEqual(btc25k.formattedPortfolioBtcLabel, "25.0k")
    
    // 0.44675749 * 56300 = 25,152.45 -> 25.2k
    let btc25_2k = MarketQuote(asset: .btc, price: 61500.0, previousClose: 60378.20, secondaryPrice: 56300.0, secondaryPreviousClose: 55020.0, marketTime: now, fetchedAt: now)
    assertEqual(btc25_2k.formattedPortfolioBtcLabel, "25.2k")
    
    // 0.44675749 * 125000 = 55,844.69 -> 55.8k
    let btc55_8k = MarketQuote(asset: .btc, price: 135000.0, previousClose: 130000.0, secondaryPrice: 125000.0, secondaryPreviousClose: 120000.0, marketTime: now, fetchedAt: now)
    assertEqual(btc55_8k.formattedPortfolioBtcLabel, "55.8k")
}

runTest("MarketQuote.portfolioBtcGainFormatting") {
    let now = Date()
    // 0.44675749 * (55950 - 55020) = +415.48 -> +0.4k
    let positiveGain = MarketQuote(asset: .btc, price: 61442.68, previousClose: 60378.20, secondaryPrice: 55950.0, secondaryPreviousClose: 55020.0, marketTime: now, fetchedAt: now)
    assertEqual(positiveGain.formattedPortfolioBtcGain, "+0.4k")
    
    // 0.44675749 * (125000 - 120000) = +2233.79 -> +2.2k
    let largerPositiveGain = MarketQuote(asset: .btc, price: 135000.0, previousClose: 130000.0, secondaryPrice: 125000.0, secondaryPreviousClose: 120000.0, marketTime: now, fetchedAt: now)
    assertEqual(largerPositiveGain.formattedPortfolioBtcGain, "+2.2k")
    
    // 0.44675749 * (54020 - 55020) = -446.76 -> -0.4k
    let negativeGain = MarketQuote(asset: .btc, price: 60000.0, previousClose: 61000.0, secondaryPrice: 54020.0, secondaryPreviousClose: 55020.0, marketTime: now, fetchedAt: now)
    assertEqual(negativeGain.formattedPortfolioBtcGain, "-0.4k")
    
    // 0.44675749 * (55020 - 55020) = 0 -> +0.0k
    let zeroGain = MarketQuote(asset: .btc, price: 61000.0, previousClose: 61000.0, secondaryPrice: 55020.0, secondaryPreviousClose: 55020.0, marketTime: now, fetchedAt: now)
    assertEqual(zeroGain.formattedPortfolioBtcGain, "+0.0k")
    
    // Missing secondaryPreviousClose or non-BTC asset -> nil
    let missingPrevClose = MarketQuote(asset: .btc, price: 61442.68, previousClose: 60378.20, secondaryPrice: 55950.0, secondaryPreviousClose: nil, marketTime: now, fetchedAt: now)
    assertTrue(missingPrevClose.portfolioBtcDayGain == nil)
    assertTrue(missingPrevClose.formattedPortfolioBtcGain == nil)
    
    let nonBtc = MarketQuote(asset: .lyx0q9, price: 4.86, previousClose: 4.79, secondaryPrice: 4.86, secondaryPreviousClose: 4.79, marketTime: now, fetchedAt: now)
    assertTrue(nonBtc.portfolioBtcDayGain == nil)
    assertTrue(nonBtc.formattedPortfolioBtcGain == nil)
}

runTest("SharedStorage.marketWidgetRowsPersistence") {
    let suiteName = "MarketWidgetRowsTests_\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    let storage = SharedStorage(userDefaults: defaults)
    
    assertEqual(storage.marketWidgetRows, MarketWidgetRowOption.defaultRows)
    
    let custom: [MarketWidgetRowOption] = [.portfolioCompact, .portfolioSemiconductors, .portfolioBtc]
    storage.marketWidgetRows = custom
    assertEqual(storage.marketWidgetRows, custom)
    
    // Legacy option keys migrate to .portfolioCompact
    defaults.set(["portfolioValueAndPercent", "portfolioDailyGain", "lyx0q9"], forKey: SharedStorage.Key.marketWidgetRows)
    assertEqual(storage.marketWidgetRows, [.portfolioCompact, .portfolioCompact, .lyx0q9])
    
    storage.clearAll()
    assertEqual(storage.marketWidgetRows, MarketWidgetRowOption.defaultRows)
    defaults.removePersistentDomain(forName: suiteName)
}

runTest("SharedStorage.chartHistoryDurationOptions") {
    let hours = SharedStorage.chartHistoryDurationOptions.map(\.hours)
    assertEqual(hours, [2.0, 3.0, 4.0, 6.0, 8.0, 10.0, 12.0])
    assertEqual(
        SharedStorage.chartHistoryDurationOptions.first(where: { $0.hours == 8.0 })?.label,
        "8 Hours"
    )
    assertEqual(
        SharedStorage.chartHistoryDurationOptions.first(where: { $0.hours == 10.0 })?.label,
        "10 Hours"
    )
}

print("=== All Tests Passed Successfully ===")
