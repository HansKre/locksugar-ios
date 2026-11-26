import AppIntents
import Foundation

@available(iOS 17.0, *)
public struct RefreshMarketsIntent: AppIntent {
    public static var title: LocalizedStringResource = "Refresh Market Quotes"
    public static var description = IntentDescription("Forces a refresh of market quotes in the 2×2 widget without opening the app.")
    public static var openAppWhenRun: Bool = false
    
    public init() {}
    
    public func perform() async throws -> some IntentResult {
        _ = await MarketQuoteClient.shared.fetchQuotesIfNeeded(forceRefresh: true)
        return .result()
    }
}
