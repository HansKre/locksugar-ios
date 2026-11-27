import Foundation

public enum MarketQuoteError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case missingChartData
    
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid market quote URL."
        case .invalidResponse:
            return "Invalid market quote HTTP response."
        case .missingChartData:
            return "Missing price data in chart response."
        }
    }
}

public final class MarketQuoteClient {
    public static let shared = MarketQuoteClient()
    public static let cacheIntervalSeconds: TimeInterval = 15 * 60
    
    public let session: URLSession
    public let storage: SharedStorage
    
    public init(
        session: URLSession = .shared,
        storage: SharedStorage = .shared
    ) {
        self.session = session
        self.storage = storage
    }
    
    /// Returns cached market quotes when younger than 15 minutes; otherwise refreshes concurrently.
    /// Falls back per-symbol to cached values if any network request fails.
    public func fetchQuotesIfNeeded(now: Date = Date(), forceRefresh: Bool = false) async -> [MarketQuote] {
        let cached = storage.cachedMarketQuotes
        if !forceRefresh,
           let cached = cached,
           now.timeIntervalSince(cached.fetchedAt) < Self.cacheIntervalSeconds,
           MarketAsset.allCases.allSatisfy({ asset in cached.quotes.contains(where: { $0.asset == asset }) }) {
            return Self.orderedQuotes(from: cached.quotes)
        }
        
        var freshByAsset: [MarketAsset: MarketQuote] = [:]
        await withTaskGroup(of: (MarketAsset, MarketQuote?).self) { group in
            for asset in MarketAsset.allCases {
                group.addTask { [weak self] in
                    guard let self = self else { return (asset, nil) }
                    let quote = try? await self.fetchQuote(for: asset, now: now)
                    return (asset, quote)
                }
            }
            for await (asset, quote) in group {
                if let quote = quote {
                    freshByAsset[asset] = quote
                }
            }
        }
        
        let cachedByAsset = Dictionary(
            uniqueKeysWithValues: (cached?.quotes ?? []).map { ($0.asset, $0) }
        )
        
        var merged: [MarketQuote] = []
        for asset in MarketAsset.allCases {
            if let fresh = freshByAsset[asset] {
                merged.append(fresh)
            } else if let fallback = cachedByAsset[asset] {
                merged.append(fallback)
            }
        }
        
        if !freshByAsset.isEmpty {
            storage.cachedMarketQuotes = MarketQuoteCache(quotes: merged, fetchedAt: now)
        }
        
        return merged
    }
    
    public func fetchQuote(for asset: MarketAsset, now: Date = Date()) async throws -> MarketQuote {
        if let entityId = asset.onvistaEntityId {
            do {
                return try await fetchOnvistaQuote(entityId: entityId, asset: asset, now: now)
            } catch {
                // Fallback to Yahoo Finance (Xetra) if Onvista is unavailable
                return try await fetchYahooQuote(for: asset, now: now)
            }
        }
        if asset == .btc {
            async let usdQuote = fetchYahooChart(symbol: asset.yahooSymbol, asset: asset, now: now)
            async let eurQuote = fetchBtcEurQuote(now: now)
            let primary = try await usdQuote
            let secondary = await eurQuote
            return MarketQuote(
                asset: primary.asset,
                price: primary.price,
                previousClose: primary.previousClose,
                secondaryPrice: secondary?.price,
                secondaryPreviousClose: secondary?.previousClose,
                secondaryChangePercent: secondary?.changePercent,
                marketTime: primary.marketTime,
                fetchedAt: primary.fetchedAt
            )
        }
        return try await fetchYahooQuote(for: asset, now: now)
    }
    
    /// Fetches BTC-EUR from Onvista (Bitfinex) first, falling back to Yahoo Finance `BTC-EUR`.
    private func fetchBtcEurQuote(now: Date) async -> MarketQuote? {
        if let onvista = try? await fetchOnvistaCryptoQuote(symbol: "BTCEUR", asset: .btc, now: now) {
            return onvista
        }
        return try? await fetchYahooChart(symbol: "BTC-EUR", asset: .btc, now: now)
    }
    
    public func fetchOnvistaCryptoQuote(symbol: String, asset: MarketAsset, now: Date = Date()) async throws -> MarketQuote {
        try await fetchOnvistaSnapshot(path: "crypto/\(symbol)/snapshot", asset: asset, now: now)
    }
    
    public func fetchOnvistaQuote(entityId: String, asset: MarketAsset, now: Date = Date()) async throws -> MarketQuote {
        try await fetchOnvistaSnapshot(path: "funds/\(entityId)/snapshot", asset: asset, now: now)
    }
    
    private func fetchOnvistaSnapshot(path: String, asset: MarketAsset, now: Date) async throws -> MarketQuote {
        guard let url = URL(string: "https://api.onvista.de/api/v1/\(path)") else {
            throw MarketQuoteError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw MarketQuoteError.invalidResponse
        }
        
        return try Self.parseOnvistaResponse(data: data, asset: asset, now: now)
    }
    
    public func fetchYahooQuote(for asset: MarketAsset, now: Date = Date()) async throws -> MarketQuote {
        try await fetchYahooChart(symbol: asset.yahooSymbol, asset: asset, now: now)
    }
    
    public func fetchYahooChart(symbol: String, asset: MarketAsset, now: Date = Date()) async throws -> MarketQuote {
        guard let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=7d") else {
            throw MarketQuoteError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw MarketQuoteError.invalidResponse
        }
        
        return try Self.parseChartResponse(data: data, asset: asset, now: now)
    }
    
    /// Parses an Onvista fund snapshot response, preferring LS Exchange (`LSX`, matching Onvista/L&S)
    /// and falling back to Tradegate BSX (`GAT`) or EUR listings.
    public static func parseOnvistaResponse(data: Data, asset: MarketAsset, now: Date = Date()) throws -> MarketQuote {
        let decoded = try JSONDecoder().decode(OnvistaSnapshotEnvelope.self, from: data)
        var candidates: [OnvistaQuote] = []
        if let list = decoded.quoteList?.list {
            candidates.append(contentsOf: list)
        }
        if let topQuote = decoded.quote {
            candidates.append(topQuote)
        }
        
        let lsExchange = candidates.first(where: { $0.market?.codeExchange == "LSX" && ($0.last ?? 0) > 0 })
        let tradegate = candidates.first(where: { $0.market?.codeExchange == "GAT" && ($0.last ?? 0) > 0 })
        let eurFallback = candidates.first(where: { $0.isoCurrency == "EUR" && ($0.last ?? 0) > 0 })
        let anyFallback = candidates.first(where: { ($0.last ?? 0) > 0 })
        
        guard let selected = lsExchange ?? tradegate ?? eurFallback ?? anyFallback,
              let last = selected.last,
              last.isFinite,
              last > 0 else {
            throw MarketQuoteError.missingChartData
        }
        
        let previousClose: Double
        if let perf = selected.performance, (last - perf).isFinite, (last - perf) > 0 {
            previousClose = last - perf
        } else if let pct = selected.performancePct, (1.0 + pct / 100.0) > 0 {
            previousClose = last / (1.0 + pct / 100.0)
        } else {
            previousClose = last
        }
        
        let marketTime = parseISO8601(selected.datetimeLast) ?? now
        
        return MarketQuote(
            asset: asset,
            price: last,
            previousClose: previousClose,
            marketTime: marketTime,
            fetchedAt: now
        )
    }
    
    private static func parseISO8601(_ value: String?) -> Date? {
        guard let value = value else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) {
            return date
        }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }
    
    /// Parses a Yahoo Finance v8 chart response and resolves the previous trading-day close
    /// across active trading days, weekends, holidays, and 24/7 UTC crypto sessions.
    public static func parseChartResponse(data: Data, asset: MarketAsset, now: Date = Date()) throws -> MarketQuote {
        let decoded = try JSONDecoder().decode(YahooChartEnvelope.self, from: data)
        guard let result = decoded.chart.result?.first else {
            throw MarketQuoteError.missingChartData
        }
        
        let meta = result.meta
        let timestamps = result.timestamp ?? []
        let closes = result.indicators?.quote?.first?.close ?? []
        
        var validBars: [(timestamp: TimeInterval, close: Double)] = []
        for (idx, ts) in timestamps.enumerated() where idx < closes.count {
            if let close = closes[idx], close.isFinite, close > 0 {
                validBars.append((timestamp: ts, close: close))
            }
        }
        
        guard let currentPrice = meta.regularMarketPrice ?? validBars.last?.close,
              currentPrice.isFinite,
              currentPrice > 0 else {
            throw MarketQuoteError.missingChartData
        }
        
        let marketTime: Date
        if let regTime = meta.regularMarketTime {
            marketTime = Date(timeIntervalSince1970: regTime)
        } else if let lastBar = validBars.last {
            marketTime = Date(timeIntervalSince1970: lastBar.timestamp)
        } else {
            marketTime = now
        }
        
        let previousClose = resolvePreviousClose(
            meta: meta,
            validBars: validBars,
            marketTime: marketTime,
            fallbackPrice: currentPrice
        )
        
        return MarketQuote(
            asset: asset,
            price: currentPrice,
            previousClose: previousClose,
            marketTime: marketTime,
            fetchedAt: now
        )
    }
    
    private static func resolvePreviousClose(
        meta: YahooChartMeta,
        validBars: [(timestamp: TimeInterval, close: Double)],
        marketTime: Date,
        fallbackPrice: Double
    ) -> Double {
        let tz = TimeZone(identifier: meta.exchangeTimezoneName ?? "") ?? TimeZone(secondsFromGMT: 0)!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        
        if let lastBar = validBars.last {
            let lastBarDate = Date(timeIntervalSince1970: lastBar.timestamp)
            let marketDay = calendar.startOfDay(for: marketTime)
            let lastBarDay = calendar.startOfDay(for: lastBarDate)
            
            if marketDay > lastBarDay {
                // New trading day has begun before today's daily bar exists; compare against last completed bar
                return lastBar.close
            } else if validBars.count >= 2 {
                // Active session or weekend/holiday still referencing the latest trading session:
                // previous trading day is the second-to-last bar
                return validBars[validBars.count - 2].close
            }
        }
        
        if let prev = meta.previousClose ?? meta.chartPreviousClose, prev.isFinite, prev > 0 {
            return prev
        }
        return fallbackPrice
    }
    
    private static func orderedQuotes(from quotes: [MarketQuote]) -> [MarketQuote] {
        let map = Dictionary(uniqueKeysWithValues: quotes.map { ($0.asset, $0) })
        return MarketAsset.allCases.compactMap { map[$0] }
    }
}

// MARK: - Yahoo Finance Decodable Models

private struct YahooChartEnvelope: Decodable {
    let chart: YahooChartBody
}

private struct YahooChartBody: Decodable {
    let result: [YahooChartResult]?
}

private struct YahooChartResult: Decodable {
    let meta: YahooChartMeta
    let timestamp: [TimeInterval]?
    let indicators: YahooChartIndicators?
}

private struct YahooChartMeta: Decodable {
    let regularMarketPrice: Double?
    let regularMarketTime: TimeInterval?
    let chartPreviousClose: Double?
    let previousClose: Double?
    let exchangeTimezoneName: String?
}

private struct YahooChartIndicators: Decodable {
    let quote: [YahooChartQuote]?
}

private struct YahooChartQuote: Decodable {
    let close: [Double?]?
}

// MARK: - Onvista Decodable Models

private struct OnvistaSnapshotEnvelope: Decodable {
    let quote: OnvistaQuote?
    let quoteList: OnvistaQuoteList?
}

private struct OnvistaQuoteList: Decodable {
    let list: [OnvistaQuote]?
}

private struct OnvistaQuote: Decodable {
    let last: Double?
    let performance: Double?
    let performancePct: Double?
    let datetimeLast: String?
    let isoCurrency: String?
    let market: OnvistaMarket?
}

private struct OnvistaMarket: Decodable {
    let codeExchange: String?
}
