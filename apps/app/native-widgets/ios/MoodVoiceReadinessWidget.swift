// MoodVoice iOS Home Screen Widget — WidgetKit (Story 6.7 / FR54, FR55, NFR3)
// Privacy Guarantee: Strictly displays Readiness Score (1-10), baseline direction, timestamp,
// and deep links — NEVER emotional labels, coach reflections, or user notes on the Home Screen.
// Target: Add to Widget Extension target after `pnpm tauri ios init` with App Group `group.com.moodvoice.app`.

import SwiftUI
import WidgetKit

struct MoodVoiceWidgetSnapshot: Codable {
    let hasCheckInToday: Bool
    let readinessScore: Int?
    let baselineStatus: String
    let baselineAverage: Double?
    let lastCheckInIso: String?
    let deepLinkDashboard: String
    let deepLinkCheckIn: String
    let updatedAt: String
}

struct MoodVoiceEntry: TimelineEntry {
    let date: Date
    let snapshot: MoodVoiceWidgetSnapshot
}

struct MoodVoiceProvider: TimelineProvider {
    private let appGroupId = "group.com.moodvoice.app"

    func placeholder(in context: Context) -> MoodVoiceEntry {
        MoodVoiceEntry(
            date: Date(),
            snapshot: MoodVoiceWidgetSnapshot(
                hasCheckInToday: true,
                readinessScore: 7,
                baselineStatus: "at",
                baselineAverage: 7.0,
                lastCheckInIso: nil,
                deepLinkDashboard: "moodvoice://dashboard",
                deepLinkCheckIn: "moodvoice://check-in",
                updatedAt: ""
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (MoodVoiceEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MoodVoiceEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> MoodVoiceEntry {
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
            let fileURL = containerURL.appendingPathComponent("widget_snapshot.json")
            if let data = try? Data(contentsOf: fileURL),
               let decoded = try? JSONDecoder().decode(MoodVoiceWidgetSnapshot.self, from: data) {
                return MoodVoiceEntry(date: Date(), snapshot: decoded)
            }
        }
        return MoodVoiceEntry(
            date: Date(),
            snapshot: MoodVoiceWidgetSnapshot(
                hasCheckInToday: false,
                readinessScore: nil,
                baselineStatus: "building",
                baselineAverage: nil,
                lastCheckInIso: nil,
                deepLinkDashboard: "moodvoice://dashboard",
                deepLinkCheckIn: "moodvoice://check-in",
                updatedAt: ""
            )
        )
    }
}

struct MoodVoiceWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: MoodVoiceEntry

    private var baselineLabel: String {
        switch entry.snapshot.baselineStatus {
        case "above": return "Above baseline"
        case "below": return "Below baseline"
        case "at": return "At baseline"
        default: return "Building baseline"
        }
    }

    var body: some View {
        let dashboardUrl = URL(string: entry.snapshot.deepLinkDashboard)
        let checkInUrl = URL(string: entry.snapshot.deepLinkCheckIn)!

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MoodVoice")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if family == .systemMedium {
                    Link(destination: checkInUrl) {
                        Text("Check In")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(red: 0.357, green: 0.604, blue: 0.545))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
            }

            if entry.snapshot.hasCheckInToday, let score = entry.snapshot.readinessScore {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(score)")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                    Text("/ 10")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(baselineLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("No check-in today")
                    .font(.headline)
                Text("Tap to speak for 30s")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .widgetURL(dashboardUrl)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

@main
struct MoodVoiceReadinessWidget: Widget {
    let kind: String = "MoodVoiceReadinessWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MoodVoiceProvider()) { entry in
            MoodVoiceWidgetView(entry: entry)
        }
        .configurationDisplayName("Readiness Score")
        .description("View your daily Readiness Score privately and start a voice check-in in one tap.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
