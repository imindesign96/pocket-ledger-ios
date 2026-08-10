import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PocketLedgerWidgetBundle: WidgetBundle {
    var body: some Widget {
        LedgerSummaryWidget()
        ShoppingLiveActivityWidget()
    }
}

private struct LedgerEntry: TimelineEntry {
    let date: Date
    let snapshot: LedgerWidgetSnapshot
}

private struct LedgerProvider: TimelineProvider {
    func placeholder(in context: Context) -> LedgerEntry {
        LedgerEntry(
            date: Date(),
            snapshot: LedgerWidgetSnapshot(
                monthlyTotalMinor: 12_800,
                pendingCount: 1,
                latestMerchant: "Shibuya Market",
                updatedAt: Date()
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (LedgerEntry) -> Void) {
        completion(LedgerEntry(date: Date(), snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LedgerEntry>) -> Void) {
        let entry = LedgerEntry(date: Date(), snapshot: loadSnapshot())
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(30 * 60))))
    }

    private func loadSnapshot() -> LedgerWidgetSnapshot {
        guard
            let defaults = UserDefaults(suiteName: LedgerSharedConstants.appGroup),
            let data = defaults.data(forKey: LedgerSharedConstants.snapshotKey),
            let snapshot = try? JSONDecoder().decode(LedgerWidgetSnapshot.self, from: data)
        else {
            return .empty
        }
        return snapshot
    }
}

struct LedgerSummaryWidget: Widget {
    let kind = "PocketLedgerSummary"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LedgerProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Label("This month", systemImage: "chart.pie.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text(entry.snapshot.monthlyTotalMinor, format: .currency(code: "JPY"))
                    .font(.title2.bold())
                    .minimumScaleFactor(0.7)
                if let merchant = entry.snapshot.latestMerchant {
                    Text(merchant)
                        .font(.caption)
                        .lineLimit(1)
                }
                if entry.snapshot.pendingCount > 0 {
                    Label("\(entry.snapshot.pendingCount) pending", systemImage: "icloud.and.arrow.up")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            .containerBackground(.indigo.gradient, for: .widget)
            .widgetURL(URL(string: "pocketledger://overview"))
        }
        .configurationDisplayName("Monthly Ledger")
        .description("See spending and offline sync state at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct ShoppingLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShoppingSessionAttributes.self) { context in
            ShoppingActivityView(context: context)
                .activityBackgroundTint(.indigo.opacity(0.16))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Shopping", systemImage: "cart.fill")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(remaining(context), format: .currency(code: context.attributes.currencyCode))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(
                        value: Double(context.state.currentTotalMinor),
                        total: Double(context.attributes.budgetMinor)
                    )
                }
            } compactLeading: {
                Image(systemName: "cart.fill")
            } compactTrailing: {
                Text(remaining(context), format: .currency(code: context.attributes.currencyCode))
            } minimal: {
                Image(systemName: "cart.fill")
            }
        }
    }

    private func remaining(_ context: ActivityViewContext<ShoppingSessionAttributes>) -> Int {
        max(0, context.attributes.budgetMinor - context.state.currentTotalMinor)
    }
}

private struct ShoppingActivityView: View {
    let context: ActivityViewContext<ShoppingSessionAttributes>

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(context.state.isComplete ? "Shopping complete" : "Shopping budget")
                    .font(.headline)
                Text("\(context.state.itemCount) items")
                    .font(.caption)
            }
            Spacer()
            Text(context.state.currentTotalMinor, format: .currency(code: context.attributes.currencyCode))
                .font(.title3.bold())
        }
        .padding()
    }
}

