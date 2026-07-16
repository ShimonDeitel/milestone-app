import SwiftUI

/// A clean, shareable life card (Pro). Renders the person's age + a couple of headline numbers,
/// then exports a PNG via the system share sheet.
struct ShareCardView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let person: Person
    let breakdown: AgeMath.AgeBreakdown
    let totalDays: Int
    let milestoneCount: Int

    @State private var rendered: UIImage?
    @State private var showShare = false
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                VStack(spacing: 20) {
                    card
                        .frame(maxWidth: 360)
                        .padding(.top, 20)

                    if store.isPro {
                        Button { renderAndShare() } label: {
                            Label("Share card", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity).padding(.vertical, 4)
                        }
                        .prominentButton()
                        .accessibilityIdentifier("share-export")
                        .padding(.horizontal)
                    } else {
                        VStack(spacing: 10) {
                            Text("Sharing your life card is a Milestone Pro feature.")
                                .font(.footnote).foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button { showPaywall = true } label: {
                                Text("Unlock Milestone Pro").frame(maxWidth: .infinity).padding(.vertical, 4)
                            }
                            .prominentButton()
                            .accessibilityIdentifier("share-unlock")
                        }
                        .padding(.horizontal)
                    }
                    Spacer()
                }
            }
            .navigationTitle("Life card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $showShare) {
                if let rendered { ShareSheet(items: [rendered]) }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var card: some View {
        VStack(spacing: 14) {
            Image(systemName: "hourglass")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Color.mileAccent)
            Text(person.name.isEmpty ? "My life so far" : "\(person.name)'s life so far")
                .font(.headline)
            Text("\(breakdown.years)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mileAccent).monospacedDigit()
            Text("years · \(breakdown.months) months · \(breakdown.days) days")
                .font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                stat("\(Format.dayCount(totalDays))", "days lived")
                stat("\(milestoneCount)", "milestones")
            }
            Text("Made with Milestone")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(28)
        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.bold)).foregroundStyle(Color.mileAccent)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.mileCard2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @MainActor private func renderAndShare() {
        guard store.isPro else { showPaywall = true; return }
        let renderer = ImageRenderer(content:
            card.frame(width: 360).padding(20).background(Color(uiColor: .systemBackground)))
        renderer.scale = UIScreen.main.scale
        if let img = renderer.uiImage {
            rendered = img
            showShare = true
        }
    }
}
