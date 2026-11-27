import WidgetKit
import SwiftUI

public struct GlucoseEntry: TimelineEntry {
    public let date: Date
    public let reading: GlucoseReading?
    public let history: [GlucoseReading]
    public let explicitDelta: Double?
    public let forecast: [GlucoseForecastPoint]
    public let targetLow: Double
    public let targetHigh: Double
    public let isDynamicYAxisEnabled: Bool
    public let historyDurationHours: Double
    public let widgetURL: URL?
    public let insulinTimerURL: URL?
    public let marketQuotes: [MarketQuote]
    public let marketWidgetRows: [MarketWidgetRowOption]
    
    public var delta: Double? {
        explicitDelta ?? GlucoseReading.calculateDelta(current: reading, history: history)
    }
    
    public init(
        date: Date,
        reading: GlucoseReading?,
        history: [GlucoseReading] = [],
        delta: Double? = nil,
        forecast: [GlucoseForecastPoint] = [],
        targetLow: Double = GlucoseZone.defaultTargetLow,
        targetHigh: Double = GlucoseZone.defaultTargetHigh,
        isDynamicYAxisEnabled: Bool = true,
        historyDurationHours: Double = SharedStorage.defaultChartHistoryDurationHours,
        widgetURL: URL? = nil,
        insulinTimerURL: URL? = nil,
        marketQuotes: [MarketQuote] = [],
        marketWidgetRows: [MarketWidgetRowOption] = MarketWidgetRowOption.defaultRows
    ) {
        self.date = date
        self.reading = reading
        self.history = history
        self.explicitDelta = delta
        self.forecast = forecast
        self.targetLow = targetLow
        self.targetHigh = targetHigh
        self.isDynamicYAxisEnabled = isDynamicYAxisEnabled
        self.historyDurationHours = historyDurationHours
        self.widgetURL = widgetURL
        self.insulinTimerURL = insulinTimerURL
        self.marketQuotes = marketQuotes
        self.marketWidgetRows = marketWidgetRows
    }
}

public struct GlucoseTimelineProvider: TimelineProvider {
    public let client: LibreLinkUpClient
    public let marketClient: MarketQuoteClient
    public let storage: SharedStorage
    
    public init(
        client: LibreLinkUpClient = .shared,
        marketClient: MarketQuoteClient = .shared,
        storage: SharedStorage = .shared
    ) {
        self.client = client
        self.marketClient = marketClient
        self.storage = storage
    }
    
    public func placeholder(in context: Context) -> GlucoseEntry {
        let mock = GlucoseReading.previewMock
        let history = GlucoseReading.previewHistory
        let forecast = GlucoseForecastCalculator.calculateProjection(from: history, current: mock, minutesAhead: 30)
        return GlucoseEntry(
            date: Date(),
            reading: mock,
            history: history,
            forecast: forecast,
            targetLow: storage.targetLow ?? GlucoseZone.defaultTargetLow,
            targetHigh: storage.targetHigh ?? GlucoseZone.defaultTargetHigh,
            isDynamicYAxisEnabled: storage.isDynamicYAxisEnabled,
            historyDurationHours: storage.chartHistoryDurationHours,
            widgetURL: storage.widgetLaunchURL,
            insulinTimerURL: storage.insulinTimerLaunchURL,
            marketQuotes: MarketQuote.previewMocks,
            marketWidgetRows: storage.marketWidgetRows
        )
    }
    
    public func getSnapshot(in context: Context, completion: @escaping (GlucoseEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        let rawReading = storage.cachedGlucoseReading ?? .previewMock
        let history = storage.cachedGlucoseHistory.isEmpty ? GlucoseReading.previewHistory : storage.cachedGlucoseHistory
        let reading = rawReading.resolvingTrendArrow(with: history)
        let forecast = GlucoseForecastCalculator.calculateProjection(from: history, current: reading, minutesAhead: 30)
        let quotes = storage.cachedMarketQuotes?.quotes ?? MarketQuote.previewMocks
        let entry = GlucoseEntry(
            date: Date(),
            reading: reading,
            history: history,
            forecast: forecast,
            targetLow: storage.targetLow ?? GlucoseZone.defaultTargetLow,
            targetHigh: storage.targetHigh ?? GlucoseZone.defaultTargetHigh,
            isDynamicYAxisEnabled: storage.isDynamicYAxisEnabled,
            historyDurationHours: storage.chartHistoryDurationHours,
            widgetURL: storage.widgetLaunchURL,
            insulinTimerURL: storage.insulinTimerLaunchURL,
            marketQuotes: quotes,
            marketWidgetRows: storage.marketWidgetRows
        )
        completion(entry)
    }
    
    public func getTimeline(in context: Context, completion: @escaping (Timeline<GlucoseEntry>) -> Void) {
        Task {
            async let readingTask: GlucoseReading? = {
                do {
                    return try await client.fetchCurrentReading()
                } catch {
                    return storage.cachedGlucoseReading
                }
            }()
            
            async let quotesTask: [MarketQuote] = {
                guard context.family == .systemSmall else {
                    return storage.cachedMarketQuotes?.quotes ?? []
                }
                return await marketClient.fetchQuotesIfNeeded()
            }()
            
            let reading = await readingTask
            let marketQuotes = await quotesTask
            
            let history = storage.cachedGlucoseHistory.isEmpty && reading == nil ? GlucoseReading.previewHistory : storage.cachedGlucoseHistory
            let resolvedReading = reading?.resolvingTrendArrow(with: history)
            let forecast = GlucoseForecastCalculator.calculateProjection(from: history, current: resolvedReading, minutesAhead: 30)
            let entry = GlucoseEntry(
                date: Date(),
                reading: resolvedReading,
                history: history,
                forecast: forecast,
                targetLow: storage.targetLow ?? GlucoseZone.defaultTargetLow,
                targetHigh: storage.targetHigh ?? GlucoseZone.defaultTargetHigh,
                isDynamicYAxisEnabled: storage.isDynamicYAxisEnabled,
                historyDurationHours: storage.chartHistoryDurationHours,
                widgetURL: storage.widgetLaunchURL,
                insulinTimerURL: storage.insulinTimerLaunchURL,
                marketQuotes: marketQuotes,
                marketWidgetRows: storage.marketWidgetRows
            )
            let reloadDate = TimelineScheduler.calculateNextReloadDate(for: resolvedReading?.timestamp, from: Date())
            
            let timeline = Timeline(entries: [entry], policy: .after(reloadDate))
            completion(timeline)
        }
    }
    
    public static func calculateNextReloadDate(for measurementTimestamp: Date?, from now: Date = Date()) -> Date {
        TimelineScheduler.calculateNextReloadDate(for: measurementTimestamp, from: now)
    }
}

struct LockSugarWidgetEntryView: View {
    var entry: GlucoseTimelineProvider.Entry
    @Environment(\.widgetFamily) var family
    
    private var targetWidgetURL: URL? {
        switch family {
        case .systemMedium, .systemSmall:
            return nil
        case .accessoryCircular, .accessoryInline:
            return entry.widgetURL
        case .accessoryRectangular:
            // Handled via inner 50/50 Links in LockSugarRectangularView
            return nil
        default:
            return entry.widgetURL
        }
    }
    
    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                LockSugarCircularView(reading: entry.reading, delta: entry.delta)
            case .accessoryInline:
                LockSugarInlineView(reading: entry.reading, delta: entry.delta)
            case .accessoryRectangular:
                LockSugarRectangularView(
                    reading: entry.reading,
                    history: entry.history,
                    delta: entry.delta,
                    forecast: entry.forecast,
                    targetLow: entry.targetLow,
                    targetHigh: entry.targetHigh,
                    isDynamicYAxisEnabled: entry.isDynamicYAxisEnabled,
                    historyDurationHours: entry.historyDurationHours,
                    insulinTimerURL: entry.insulinTimerURL,
                    libre3URL: entry.widgetURL,
                    useZoneColors: false
                )
            case .systemSmall:
                LockSugarSmallMarketsView(
                    reading: entry.reading,
                    history: entry.history,
                    delta: entry.delta,
                    forecast: entry.forecast,
                    targetLow: entry.targetLow,
                    targetHigh: entry.targetHigh,
                    isDynamicYAxisEnabled: entry.isDynamicYAxisEnabled,
                    historyDurationHours: entry.historyDurationHours,
                    marketQuotes: entry.marketQuotes,
                    selectedRows: entry.marketWidgetRows
                )
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
            case .systemMedium:
                LockSugarMediumView(
                    reading: entry.reading,
                    history: entry.history,
                    delta: entry.delta,
                    forecast: entry.forecast,
                    targetLow: entry.targetLow,
                    targetHigh: entry.targetHigh,
                    isDynamicYAxisEnabled: entry.isDynamicYAxisEnabled,
                    historyDurationHours: entry.historyDurationHours
                )
                .padding(16)
            default:
                LockSugarCircularView(reading: entry.reading, delta: entry.delta)
            }
        }
        .applyContainerBackgroundIfAvailable(family: family, reading: entry.reading)
        .widgetURL(targetWidgetURL)
    }
}

private struct HomeWidgetContainerBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        colorScheme == .dark ? Color.black : Color(UIColor.secondarySystemBackground)
    }
}

private extension View {
    @ViewBuilder
    func applyContainerBackgroundIfAvailable(family: WidgetFamily, reading: GlucoseReading?) -> some View {
        if #available(iOS 17.0, *) {
            switch family {
            case .accessoryCircular, .accessoryInline, .accessoryRectangular:
                self.containerBackground(for: .widget) {
                    Color.clear
                }
            case .systemSmall, .systemMedium:
                self.containerBackground(for: .widget) {
                    HomeWidgetContainerBackground()
                }
            default:
                self.containerBackground(for: .widget) {
                    HomeWidgetContainerBackground()
                }
            }
        } else {
            self
        }
    }
}

private extension WidgetConfiguration {
    func disableContentMarginsIfAvailable() -> some WidgetConfiguration {
        if #available(iOS 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

public struct LockSugarWidget: Widget {
    public static let kind: String = "LockSugarWidget"
    
    public init() {}
    
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: GlucoseTimelineProvider()) { entry in
            LockSugarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("LockSugar")
        .description("Ultra-minimalist glucose reading on your Lock Screen and Home Screen.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryInline,
            .accessoryRectangular,
            .systemSmall,
            .systemMedium
        ])
        .disableContentMarginsIfAvailable()
    }
}
