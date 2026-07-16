import SwiftUI

/// Large ticking age readout: a big year number plus a live H:M:S sub-line.
struct LiveAgeView: View {
    let breakdown: AgeMath.AgeBreakdown
    var compact: Bool = false

    var body: some View {
        VStack(spacing: compact ? 2 : 6) {
            Text("\(breakdown.years)")
                .font(.system(size: compact ? 56 : 84, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mileAccent)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text("years old")
                .font(compact ? .subheadline : .title3)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                AgeUnit(value: breakdown.months, unit: "mo")
                AgeUnit(value: breakdown.days, unit: "d")
                AgeUnit(value: breakdown.hours, unit: "h")
                AgeUnit(value: breakdown.minutes, unit: "m")
                AgeUnit(value: breakdown.seconds, unit: "s")
            }
            .padding(.top, compact ? 2 : 8)
        }
    }
}

/// One small value+unit chip in the live-age row.
struct AgeUnit: View {
    let value: Int
    let unit: String
    var body: some View {
        VStack(spacing: 1) {
            Text("\(value)")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 40)
        .padding(.vertical, 8)
        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// A row on the milestone timeline: symbol, label/category, and the date + age-at-event.
struct TimelineRow: View {
    let milestone: Milestone
    let ageAtEvent: String?

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; return f
    }()

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.mileAccent.opacity(0.12)).frame(width: 40, height: 40)
                Image(systemName: milestone.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mileAccent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(milestone.label).font(.headline)
                HStack(spacing: 6) {
                    Text(Self.dateFmt.string(from: milestone.date))
                    if let ageAtEvent {
                        Text("·").foregroundStyle(.tertiary)
                        Text(ageAtEvent)
                    }
                }
                .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Text(milestone.category)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Color.mileField, in: Capsule())
        }
        .padding(.vertical, 6)
    }
}

/// A small labelled metric tile.
struct MetricTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mileAccent).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// A row showing an upcoming anniversary with the days remaining.
struct AnniversaryRow: View {
    let title: String
    let detail: String
    let daysAway: Int
    let symbol: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.mileAccent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                Text("\(daysAway)").font(.headline.weight(.bold)).monospacedDigit()
                    .foregroundStyle(Color.mileAccent)
                Text(daysAway == 1 ? "day" : "days").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}

/// Wraps UIActivityViewController so we can share a rendered life card image.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - Formatting helpers

enum Format {
    static let mediumDate: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; return f
    }()

    static func dayCount(_ n: Int) -> String {
        n.formatted(.number.grouping(.automatic))
    }
}
