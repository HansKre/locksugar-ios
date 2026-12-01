import Foundation

public enum MarketAsset: String, CaseIterable, Codable, Identifiable {
    case btc
    case lyx018
    case lyx0q9
    case a142n1
    
    public var id: String { yahooSymbol }
    
    public var displayName: String {
        switch self {
        case .btc: return "BTC"
        case .lyx018: return "SEMIC"
        case .lyx0q9: return "S&P 500"
        case .a142n1: return "S&P IT"
        }
    }
    
    public var yahooSymbol: String {
        switch self {
        case .btc: return "BTC-USD"
        case .lyx018: return "LSMC.DE"
        case .lyx0q9: return "LYP5.DE"
        case .a142n1: return "QDVE.DE"
        }
    }
    
    public var onvistaEntityId: String? {
        switch self {
        case .btc: return nil
        case .lyx018: return "19930156"
        case .lyx0q9: return "84105513"
        case .a142n1: return "99206458"
        }
    }
    
    public var currencySymbol: String {
        switch self {
        case .btc: return "$"
        case .lyx018, .lyx0q9, .a142n1: return "€"
        }
    }
}

public enum MarketWidgetRowOption: String, CaseIterable, Codable, Identifiable {
    case btc
    case lyx018
    case lyx0q9
    case portfolioCompact
    case portfolioSemiconductors
    case portfolioBtc
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .btc: return "BTC (USD/EUR)"
        case .lyx018: return "SEMIC (LYX018)"
        case .lyx0q9: return "S&P 500 (LYX0Q9)"
        case .portfolioCompact: return "Portfolio"
        case .portfolioSemiconductors: return "Portfolio Semiconductors"
        case .portfolioBtc: return "Portfolio BTC"
        }
    }
    
    public static let defaultRows: [MarketWidgetRowOption] = [.btc, .lyx018, .lyx0q9]
}

public struct MarketQuote: Codable, Equatable, Identifiable {
    public let id: String
    public let asset: MarketAsset
    public let price: Double
    public let previousClose: Double
    public let secondaryPrice: Double?
    public let secondaryPreviousClose: Double?
    public let secondaryChangePercent: Double?
    public let marketTime: Date
    public let fetchedAt: Date
    
    public init(
        asset: MarketAsset,
        price: Double,
        previousClose: Double,
        secondaryPrice: Double? = nil,
        secondaryPreviousClose: Double? = nil,
        secondaryChangePercent: Double? = nil,
        marketTime: Date = Date(),
        fetchedAt: Date = Date()
    ) {
        self.id = asset.yahooSymbol
        self.asset = asset
        self.price = price
        self.previousClose = previousClose
        self.secondaryPrice = secondaryPrice
        self.secondaryPreviousClose = secondaryPreviousClose
        if let explicitSecondary = secondaryChangePercent {
            self.secondaryChangePercent = explicitSecondary
        } else if let secPrice = secondaryPrice, let secPrev = secondaryPreviousClose, secPrev > 0 {
            self.secondaryChangePercent = ((secPrice - secPrev) / secPrev) * 100.0
        } else {
            self.secondaryChangePercent = nil
        }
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
    
    public static let portfolioBtcShares: Double = 0.44675749
    
    public var formattedPortfolioBtcLabel: String? {
        guard asset == .btc, let eurPrice = secondaryPrice, eurPrice > 0 else { return nil }
        let eurValueInThousands = (Self.portfolioBtcShares * eurPrice) / 1_000.0
        return String(format: "%.1fk", locale: Locale(identifier: "en_US_POSIX"), eurValueInThousands)
    }
    
    public var portfolioBtcDayGain: Double? {
        guard asset == .btc,
              let eurPrice = secondaryPrice, eurPrice > 0,
              let eurPrevClose = secondaryPreviousClose, eurPrevClose > 0 else {
            return nil
        }
        return Self.portfolioBtcShares * (eurPrice - eurPrevClose)
    }
    
    public var formattedPortfolioBtcGain: String? {
        guard let dayGain = portfolioBtcDayGain else { return nil }
        let sign = dayGain >= 0 ? "+" : "-"
        let absGainInThousands = abs(dayGain) / 1_000.0
        return String(format: "%@%.1fk", locale: Locale(identifier: "en_US_POSIX"), sign, absGainInThousands)
    }
    
    public var formattedChangePercent: String {
        Self.formatChangePercent(changePercent)
    }
    
    public var formattedSecondaryChangePercent: String? {
        secondaryChangePercent.map { Self.formatChangePercent($0) }
    }
    
    public var formattedCompactPrimaryChange: String {
        if secondaryChangePercent != nil {
            return Self.formatChangePercent(changePercent, maxDecimals: 2, includePercentSign: false)
        }
        return formattedChangePercent
    }
    
    public var formattedCompactSecondaryChange: String? {
        secondaryChangePercent.map { Self.formatChangePercent($0, maxDecimals: 2, includePercentSign: true) }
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
            MarketQuote(
                asset: .btc,
                price: 61442.68,
                previousClose: 60378.20,
                secondaryPrice: 55950.0,
                secondaryPreviousClose: 55020.0,
                marketTime: now,
                fetchedAt: now
            ),
            MarketQuote(asset: .lyx018, price: 87.19, previousClose: 85.33, marketTime: now, fetchedAt: now),
            MarketQuote(asset: .lyx0q9, price: 4.86, previousClose: 4.794, marketTime: now, fetchedAt: now),
            MarketQuote(asset: .a142n1, price: 40.74, previousClose: 40.25, marketTime: now, fetchedAt: now)
        ]
    }
}

public struct PortfolioSummary: Equatable {
    public static let sp500Shares: Double = 121_737.01
    public static let btcShares: Double = 6.5872
    public static let semicShares: Double = 21_460.21
    public static let sp500TechShares: Double = 2_094.65
    
    public let totalValue: Double
    public let totalDayGain: Double
    public let totalPercent: Double
    public let sp500DayGain: Double
    public let sp500Percent: Double
    public let btcDayGain: Double
    public let btcPercent: Double
    
    public init(
        totalValue: Double,
        totalDayGain: Double,
        totalPercent: Double,
        sp500DayGain: Double,
        sp500Percent: Double,
        btcDayGain: Double,
        btcPercent: Double
    ) {
        self.totalValue = totalValue
        self.totalDayGain = totalDayGain
        self.totalPercent = totalPercent
        self.sp500DayGain = sp500DayGain
        self.sp500Percent = sp500Percent
        self.btcDayGain = btcDayGain
        self.btcPercent = btcPercent
    }
    
    public static func calculate(from quotes: [MarketQuote]) -> PortfolioSummary? {
        guard let spQuote = quotes.first(where: { $0.asset == .lyx0q9 }),
              let btcQuote = quotes.first(where: { $0.asset == .btc }),
              let btcEurPrice = btcQuote.secondaryPrice,
              let btcEurPrevClose = btcQuote.secondaryPreviousClose else {
            return nil
        }
        return calculateTwoAssets(
            firstPrice: spQuote.price,
            firstPrev: spQuote.previousClose,
            firstShares: sp500Shares,
            secondPrice: btcEurPrice,
            secondPrev: btcEurPrevClose,
            secondShares: btcShares
        )
    }
    
    public static func calculateSemiconductors(from quotes: [MarketQuote]) -> PortfolioSummary? {
        guard let semicQuote = quotes.first(where: { $0.asset == .lyx018 }),
              let techQuote = quotes.first(where: { $0.asset == .a142n1 }) else {
            return nil
        }
        return calculateTwoAssets(
            firstPrice: semicQuote.price,
            firstPrev: semicQuote.previousClose,
            firstShares: semicShares,
            secondPrice: techQuote.price,
            secondPrev: techQuote.previousClose,
            secondShares: sp500TechShares
        )
    }
    
    private static func calculateTwoAssets(
        firstPrice: Double,
        firstPrev: Double,
        firstShares: Double,
        secondPrice: Double,
        secondPrev: Double,
        secondShares: Double
    ) -> PortfolioSummary? {
        guard firstPrev > 0, secondPrev > 0 else { return nil }
        
        let firstValue = firstShares * firstPrice
        let firstPrevValue = firstShares * firstPrev
        let firstDayGain = firstValue - firstPrevValue
        let firstPercent = ((firstPrice - firstPrev) / firstPrev) * 100.0
        
        let secondValue = secondShares * secondPrice
        let secondPrevValue = secondShares * secondPrev
        let secondDayGain = secondValue - secondPrevValue
        let secondPercent = ((secondPrice - secondPrev) / secondPrev) * 100.0
        
        let totalValue = firstValue + secondValue
        let totalPrevValue = firstPrevValue + secondPrevValue
        let totalDayGain = firstDayGain + secondDayGain
        let totalPercent = totalPrevValue > 0 ? (totalDayGain / totalPrevValue) * 100.0 : 0.0
        
        return PortfolioSummary(
            totalValue: totalValue,
            totalDayGain: totalDayGain,
            totalPercent: totalPercent,
            sp500DayGain: firstDayGain,
            sp500Percent: firstPercent,
            btcDayGain: secondDayGain,
            btcPercent: secondPercent
        )
    }
    
    public var formattedTotalValue: String {
        if abs(totalValue) >= 999_500 {
            return String(format: "%.2fM", locale: Locale(identifier: "en_US_POSIX"), totalValue / 1_000_000.0)
        }
        return "\(Int(round(totalValue / 1000.0)))k"
    }
    
    public var formattedTotalPercent: String {
        Self.formatGermanSigned(totalPercent, decimals: 2, suffix: "%")
    }
    
    public var formattedSp500Percent: String {
        Self.formatGermanSigned(sp500Percent, decimals: 2, suffix: "")
    }
    
    public var formattedBtcPercent: String {
        Self.formatGermanSigned(btcPercent, decimals: 2, suffix: "")
    }
    
    public var formattedTotalGain: String {
        let rounded = Int(round(totalDayGain / 1000.0))
        let sign = rounded > 0 ? "+" : (rounded < 0 ? "-" : (totalDayGain >= 0 ? "+" : "-"))
        return "\(sign)\(abs(rounded))k"
    }
    
    public var formattedSp500Gain: String {
        Self.formatGermanSigned(sp500DayGain / 1000.0, decimals: 1, suffix: "k")
    }
    
    public var formattedBtcGain: String {
        Self.formatGermanSigned(btcDayGain / 1000.0, decimals: 1, suffix: "k")
    }
    
    private static func formatGermanSigned(_ value: Double, decimals: Int, suffix: String) -> String {
        let sign = value >= 0 ? "+" : "-"
        let formatted = String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), abs(value))
            .replacingOccurrences(of: ".", with: ",")
        return "\(sign)\(formatted)\(suffix)"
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
