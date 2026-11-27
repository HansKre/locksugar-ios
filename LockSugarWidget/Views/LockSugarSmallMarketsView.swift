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
    
    public var body: some View {
        GeometryReader { geometry in
            let separatorBlockHeight: CGFloat = 9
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
                        .padding(.vertical, 4)
                    
                    VStack(spacing: 0) {
                        ForEach(Array(selectedRows.enumerated()), id: \.offset) { _, rowOption in
                            rowView(for: rowOption)
                                .frame(maxHeight: .infinity)
                        }
                    }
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
        case .portfolioValueAndPercent:
            portfolioValueAndPercentRow(summary: portfolioSummary)
        case .portfolioDailyGain:
            portfolioDailyGainRow(summary: portfolioSummary)
        case .portfolioCompact:
            portfolioCompactRow(summary: portfolioSummary)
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
    private func portfolioValueAndPercentRow(summary: PortfolioSummary?) -> some View {
        HStack(spacing: 4) {
            if let summary = summary {
                Text(summary.formattedTotalValue)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .layoutPriority(1)
                
                Spacer(minLength: 2)
                
                signedPairBlock(
                    totalText: summary.formattedTotalPercent,
                    totalPositive: summary.totalPercent >= 0,
                    firstText: summary.formattedSp500Percent,
                    firstPositive: summary.sp500Percent >= 0,
                    secondText: summary.formattedBtcPercent,
                    secondPositive: summary.btcPercent >= 0
                )
            } else {
                portfolioPlaceholderRow(label: "1_BTC")
            }
        }
    }
    
    @ViewBuilder
    private func portfolioDailyGainRow(summary: PortfolioSummary?) -> some View {
        HStack(spacing: 4) {
            if let summary = summary {
                Text(summary.formattedTotalValue)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .layoutPriority(1)
                
                Spacer(minLength: 2)
                
                signedPairBlock(
                    totalText: summary.formattedTotalGain,
                    totalPositive: summary.totalDayGain >= 0,
                    firstText: summary.formattedSp500Gain,
                    firstPositive: summary.sp500DayGain >= 0,
                    secondText: summary.formattedBtcGain,
                    secondPositive: summary.btcDayGain >= 0
                )
            } else {
                portfolioPlaceholderRow(label: "Portfolio")
            }
        }
    }
    
    @ViewBuilder
    private func portfolioCompactRow(summary: PortfolioSummary?) -> some View {
        if let summary = summary {
            HStack(spacing: 0) {
                (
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
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                
                Spacer(minLength: 0)
            }
        } else {
            HStack(spacing: 4) {
                portfolioPlaceholderRow(label: "Portfolio")
            }
        }
    }
    
    @ViewBuilder
    private func signedPairBlock(
        totalText: String,
        totalPositive: Bool,
        firstText: String,
        firstPositive: Bool,
        secondText: String,
        secondPositive: Bool
    ) -> some View {
        (
            Text(totalText)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(totalPositive ? .green : .red)
            + Text("(")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
            + Text(firstText)
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .foregroundColor(firstPositive ? .green : .red)
            + Text("/")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
            + Text(secondText)
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .foregroundColor(secondPositive ? .green : .red)
            + Text(")")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
        )
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.75)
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
