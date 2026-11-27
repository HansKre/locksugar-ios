import SwiftUI
import WidgetKit

/// 2x2 (`systemSmall`) Home Screen widget view:
/// - Top 50%: Exact Lock Screen rectangular glucose widget (`LockSugarRectangularView`) with zone colors.
/// - Bottom 50%: 3 configurable rows (market tickers or Onvista portfolio summary).
public struct LockSugarSmallMarketsView: View {
    public let reading: GlucoseReading?
    public let history: [GlucoseReading]
    public let delta: Double?
    public let forecast: [GlucoseForecastPoint]
    public let targetLow: Double
    public let targetHigh: Double
    public let isDynamicYAxisEnabled: Bool
    public let historyDurationHours: Double
    public let marketQuotes: [MarketQuote]
    public let selectedRows: [MarketWidgetRowOption]
    
    public init(
        reading: GlucoseReading?,
        history: [GlucoseReading] = [],
        delta: Double? = nil,
        forecast: [GlucoseForecastPoint] = [],
        targetLow: Double = GlucoseZone.defaultTargetLow,
        targetHigh: Double = GlucoseZone.defaultTargetHigh,
        isDynamicYAxisEnabled: Bool = true,
        historyDurationHours: Double = SharedStorage.defaultChartHistoryDurationHours,
        marketQuotes: [MarketQuote] = [],
        selectedRows: [MarketWidgetRowOption] = MarketWidgetRowOption.defaultRows
    ) {
        self.reading = reading
        self.history = history
        self.delta = delta
        self.forecast = forecast
        self.targetLow = targetLow
        self.targetHigh = targetHigh
        self.isDynamicYAxisEnabled = isDynamicYAxisEnabled
        self.historyDurationHours = historyDurationHours
        self.marketQuotes = marketQuotes
        self.selectedRows = selectedRows.count == 3 ? selectedRows : MarketWidgetRowOption.defaultRows
    }
    
    private var portfolioSummary: PortfolioSummary? {
        PortfolioSummary.calculate(from: marketQuotes)
    }
    
    private var semiconductorsSummary: PortfolioSummary? {
        PortfolioSummary.calculateSemiconductors(from: marketQuotes)
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let separatorBlockHeight: CGFloat = 7
            let halfHeight = max(0, (geometry.size.height - separatorBlockHeight) / 2.0)
            
            Button(intent: RefreshMarketsIntent()) {
                VStack(spacing: 0) {
                    LockSugarRectangularView(
                        reading: reading,
                        history: history,
                        delta: delta,
                        forecast: forecast,
                        targetLow: targetLow,
                        targetHigh: targetHigh,
                        isDynamicYAxisEnabled: isDynamicYAxisEnabled,
                        historyDurationHours: historyDurationHours,
                        insulinTimerURL: nil,
                        libre3URL: nil,
                        useZoneColors: true
                    )
                    .frame(height: halfHeight)
                    
                    Divider()
                        .padding(.vertical, 3)
                    
                    VStack(spacing: 0) {
                        ForEach(Array(selectedRows.enumerated()), id: \.offset) { index, rowOption in
                            rowView(for: rowOption)
                            if index < selectedRows.count - 1 {
                                Spacer(minLength: 6)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                    .frame(height: halfHeight)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
    
    @ViewBuilder
    private func rowView(for option: MarketWidgetRowOption) -> some View {
        switch option {
        case .btc:
            marketRow(asset: .btc, quote: marketQuotes.first(where: { $0.asset == .btc }))
        case .lyx018:
            marketRow(asset: .lyx018, quote: marketQuotes.first(where: { $0.asset == .lyx018 }))
        case .lyx0q9:
            marketRow(asset: .lyx0q9, quote: marketQuotes.first(where: { $0.asset == .lyx0q9 }))
        case .portfolioCompact:
            portfolioCompactRow(summary: portfolioSummary, placeholderLabel: "Portfolio")
        case .portfolioSemiconductors:
            portfolioCompactRow(summary: semiconductorsSummary, placeholderLabel: "Semic")
        case .portfolioBtc:
            portfolioBtcRow(quote: marketQuotes.first(where: { $0.asset == .btc }))
        }
    }
    
    @ViewBuilder
    private func marketRow(asset: MarketAsset, quote: MarketQuote?) -> some View {
        HStack(spacing: 4) {
            Text(asset.displayName)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .lineLimit(1)
                .layoutPriority(1)
            
            Spacer(minLength: 2)
            
            if let quote = quote {
                let changeColor: Color = quote.isPositive ? .green : .red
                
                Text(quote.formattedCompactPrice)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                
                HStack(spacing: 1) {
                    Text(quote.trendArrowSymbol)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(changeColor)
                    Text(quote.formattedCompactPrimaryChange)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(changeColor)
                    
                    if let secondaryText = quote.formattedCompactSecondaryChange,
                       let secondaryVal = quote.secondaryChangePercent {
                        Text("/")
                            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.secondary)
                        Text(secondaryText)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(secondaryVal >= 0 ? .green : .red)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            } else {
                Text("--")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    @ViewBuilder
    private func portfolioBtcRow(quote: MarketQuote?) -> some View {
        if let quote = quote {
            let label = quote.formattedPortfolioBtcLabel ?? "BTC"
            let secondaryPart = quote.formattedCompactSecondaryChange.map { secondaryText in
                Text(" ")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                + Text(secondaryText)
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundColor((quote.secondaryChangePercent ?? 0) >= 0 ? .green : .red)
            } ?? Text("")
            
            HStack(spacing: 0) {
                Text(label)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .layoutPriority(1)
                
                Spacer(minLength: 6)
                
                (
                    Text(quote.formattedCompactPrice)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    + Text(" ")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    + Text(quote.formattedCompactPrimaryChange)
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundColor(quote.isPositive ? .green : .red)
                    + secondaryPart
                )
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
        } else {
            HStack(spacing: 4) {
                portfolioPlaceholderRow(label: "BTC")
            }
        }
    }
    
    @ViewBuilder
    private func portfolioCompactRow(summary: PortfolioSummary?, placeholderLabel: String) -> some View {
        if let summary = summary {
            compactZeroGapRow(
                Text(summary.formattedTotalValue)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                + Text(summary.formattedTotalPercent)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(summary.totalPercent >= 0 ? .green : .red)
                + Text(summary.formattedSp500Percent)
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundColor(summary.sp500Percent >= 0 ? .green : .red)
                + Text(summary.formattedBtcPercent)
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundColor(summary.btcPercent >= 0 ? .green : .red)
                + Text(summary.formattedTotalGain)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(summary.totalDayGain >= 0 ? .green : .red)
            )
        } else {
            HStack(spacing: 4) {
                portfolioPlaceholderRow(label: placeholderLabel)
            }
        }
    }
    
    @ViewBuilder
    private func compactZeroGapRow(_ combinedText: Text) -> some View {
        HStack(spacing: 0) {
            combinedText
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            
            Spacer(minLength: 0)
        }
    }
    
    @ViewBuilder
    private func portfolioPlaceholderRow(label: String) -> some View {
        Text(label)
            .font(.system(size: 10.5, weight: .bold, design: .rounded))
            .foregroundColor(.primary)
        Spacer(minLength: 2)
        Text("--")
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundColor(.secondary)
    }
}
