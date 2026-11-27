import SwiftUI
import WidgetKit

/// 2x2 (`systemSmall`) Home Screen widget view:
/// - Top 50%: Exact Lock Screen rectangular glucose widget (`LockSugarRectangularView`) with zone colors.
/// - Bottom 50%: 3 market ticker rows (`BTC` in USD, `LYX018` in EUR, `LYX0Q9` in EUR) with daily % change.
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
    
    public init(
        reading: GlucoseReading?,
        history: [GlucoseReading] = [],
        delta: Double? = nil,
        forecast: [GlucoseForecastPoint] = [],
        targetLow: Double = GlucoseZone.defaultTargetLow,
        targetHigh: Double = GlucoseZone.defaultTargetHigh,
        isDynamicYAxisEnabled: Bool = true,
        historyDurationHours: Double = SharedStorage.defaultChartHistoryDurationHours,
        marketQuotes: [MarketQuote] = []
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
                        ForEach(MarketAsset.allCases) { asset in
                            let quote = marketQuotes.first(where: { $0.asset == asset })
                            marketRow(asset: asset, quote: quote)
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
}
