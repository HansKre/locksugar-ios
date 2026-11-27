import Foundation

public enum MarketAsset: String, CaseIterable, Codable, Identifiable {
    case btc
    case lyx018
    case lyx0q9
    
    public var id: String { yahooSymbol }
    
    public var displayName: String {
        switch self {
        case .btc: return "BTC"
        case .lyx018: return "SEMIC"
        case .lyx0q9: return "S&P 500"
        }
    }
    
    public var yahooSymbol: String {
        switch self {
        case .btc: return "BTC-USD"
        case .lyx018: return "LSMC.DE"
        case .lyx0q9: return "LYP5.DE"
        }
    }
    
    public var onvistaEntityId: String? {
        switch self {
        case .btc: return nil
        case .lyx018: return "19930156"
        case .lyx0q9: return "84105513"
        }
    }
    
    public var currencySymbol: String {
        switch self {
        case .btc: return "$"
        case .lyx018, .lyx0q9: return "€"
        }
    }
}

public struct MarketQuote: Codable, Equatable, Identifiable {
    public let id: String
    public let asset: MarketAsset
    public let price: Double
    public let previousClose: Double
    public let secondaryChangePercent: Double?
    public let marketTime: Date
    public let fetchedAt: Date
    
    public init(
        asset: MarketAsset,
        price: Double,
        previousClose: Double,
        secondaryChangePercent: Double? = nil,
        marketTime: Date = Date(),
        fetchedAt: Date = Date()
    ) {
        self.id = asset.yahooSymbol
        self.asset = asset
        self.price = price
        self.previousClose = previousClose
        self.secondaryChangePercent = secondaryChangePercent
        self.marketTime = marketTime
        self.fetchedAt = fetchedAt
    }
    
    public var changePercent: Double {
        guard previousClose > 0 else { return 0.0 }
        return ((price - previousClose) / previousClose) * 100.0
    }
    
    public var isPositive: Bool {
        changePercent >= 0
    }
    
    public var trendArrowSymbol: String {
        if changePercent > 0.005 {
            return "▲"
        } else if changePercent < -0.005 {
            return "▼"
        } else {
            return "▶"
        }
    }
    
    public var formattedPrice: String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        if price >= 1000 {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        } else {
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2
        }
        let numberString = formatter.string(from: NSNumber(value: price)) ?? String(format: "%.2f", price)
        return "\(asset.currencySymbol)\(numberString)"
    }
    
    public var formattedCompactPrice: String {
        if asset == .btc && price >= 1000 {
            return String(format: "%@%.1fk", locale: Locale(identifier: "en_US_POSIX"), asset.currencySymbol, price / 1000.0)
        }
        return formattedPrice
    }
    
    public var formattedChangePercent: String {
        Self.formatChangePercent(changePercent)
    }
    
    public var formattedSecondaryChangePercent: String? {
        secondaryChangePercent.map { Self.formatChangePercent($0) }
    }
    
    public var formattedCompactPrimaryChange: String {
        if secondaryChangePercent != nil {
            return Self.formatChangePercent(changePercent, maxDecimals: 1, includePercentSign: false)
        }
        return formattedChangePercent
    }
    
    public var formattedCompactSecondaryChange: String? {
        secondaryChangePercent.map { Self.formatChangePercent($0, maxDecimals: 1, includePercentSign: true) }
    }
    
    public static func formatChangePercent(
        _ value: Double,
        maxDecimals: Int = 2,
        includePercentSign: Bool = true
    ) -> String {
        let absVal = abs(value)
        let sign = value >= 0 ? "+" : "-"
        let decimals = absVal >= 10.0 ? 1 : maxDecimals
        let suffix = includePercentSign ? "%" : ""
        return String(format: "%@%.\(decimals)f%@", locale: Locale(identifier: "en_US_POSIX"), sign, absVal, suffix)
    }
    
    public static var previewMocks: [MarketQuote] {
        let now = Date()
        return [
            MarketQuote(asset: .btc, price: 60671.48, previousClose: 60378.20, secondaryChangePercent: 0.61, marketTime: now, fetchedAt: now),
            MarketQuote(asset: .lyx018, price: 85.21, previousClose: 79.17, marketTime: now, fetchedAt: now),
            MarketQuote(asset: .lyx0q9, price: 4.80, previousClose: 4.85, marketTime: now, fetchedAt: now)
        ]
    }
}

public struct MarketQuoteCache: Codable, Equatable {
    public let quotes: [MarketQuote]
    public let fetchedAt: Date
    
    public init(quotes: [MarketQuote], fetchedAt: Date) {
        self.quotes = quotes
        self.fetchedAt = fetchedAt
    }
}
