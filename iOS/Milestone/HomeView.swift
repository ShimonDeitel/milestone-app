import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @State private var now = Date()
    @State private var showAdd = false
    @State private var showCompare = false
    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showShare = false
    @State private var setupName = ""
    @State private var setupBirthdate = Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now

    // 1 Hz ticking timer for the live age.
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                if appModel.hasOwner {
                    content
                } else {
                    setupOwner
                }
            }
            .navigationTitle("Milestone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showCompare = true } label: {
                        Image(systemName: "person.2.fill")
                    }
                    .accessibilityIdentifier("nav-compare")
                    .disabled(!appModel.hasOwner)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityIdentifier("nav-settings")
                }
            }
            .onReceive(tick) { now = $0 }
            .sheet(isPresented: $showAdd) { AddMilestoneView() }
            .sheet(isPresented: $showCompare) { CompareView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showShare) {
                if let me = appModel.me {
                    ShareCardView(person: me, breakdown: breakdown(for: me),
                                  totalDays: AgeMath.totalDays(from: me.birthdate, to: now, calendar: cal),
                                  milestoneCount: appModel.milestoneCount)
                }
            }
        }
    }

    // MARK: Owner setup (first run after sign-in)

    private var setupOwner: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(Color.mileAccent)
                    .padding(.top, 30)
                Text("When were you born?")
                    .font(.title2.weight(.bold))
                Text("We'll show your exact age, ticking, and build your timeline from it.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    TextField("Your name (optional)", text: $setupName)
                        .textFieldStyle(.plain)
                        .padding(14)
                        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityIdentifier("setup-name")
                    DatePicker("Birthdate", selection: $setupBirthdate,
                               in: ...Date(), displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .tint(Color.mileAccent)
                        .padding(8)
                        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Button {
                    appModel.setOwner(name: setupName.trimmingCharacters(in: .whitespaces),
                                      birthdate: setupBirthdate)
                    Haptics.success()
                } label: {
                    Text("Start my timeline").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .prominentButton()
                .accessibilityIdentifier("setup-start")
            }
            .padding()
        }
    }

    // MARK: Main content

    private var content: some View {
        ScrollView {
            VStack(spacing: 22) {
                if let me = appModel.me {
                    liveAgeCard(me)
                }
                anniversariesSection
                timelineSection
                Color.clear.frame(height: 8)
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            Button { addTapped() } label: {
                Label("Add milestone", systemImage: "plus")
                    .frame(maxWidth: .infinity).padding(.vertical, 4)
            }
            .prominentButton()
            .accessibilityIdentifier("add-milestone")
            .padding(.horizontal).padding(.bottom, 8)
        }
    }

    private func liveAgeCard(_ me: Person) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text(me.name.isEmpty ? "You" : me.name)
                    .font(.headline)
                Spacer()
                Button { showShare = true } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityIdentifier("share-card")
            }
            LiveAgeView(breakdown: breakdown(for: me))

            HStack(spacing: 10) {
                MetricTile(value: Format.dayCount(AgeMath.totalDays(from: me.birthdate, to: now, calendar: cal)),
                           label: "days lived")
                MetricTile(value: nextBirthdayDays(me), label: "to next birthday")
            }
        }
        .padding(18)
        .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var anniversariesSection: some View {
        let rows = appModel.upcomingAnniversaries(from: now, calendar: cal)
        return Group {
            if !rows.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Upcoming").font(.headline)
                    VStack(spacing: 0) {
                        ForEach(Array(rows.prefix(4)), id: \.milestone.id) { row in
                            AnniversaryRow(
                                title: row.milestone.label,
                                detail: ordinal(row.number) + " · " + Format.mediumDate.string(from: row.date),
                                daysAway: row.daysAway,
                                symbol: row.milestone.symbol)
                            if row.milestone.id != rows.prefix(4).last?.milestone.id {
                                Divider()
                            }
                        }
                    }
                    .mileCard()
                }
            }
        }
    }

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Timeline").font(.headline)
                Spacer()
                if !store.isPro {
                    Text("\(appModel.milestoneCount)/\(AppModel.freeMilestoneLimit)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if appModel.timeline.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "flag.slash")
                        .font(.title2).foregroundStyle(.secondary)
                    Text("No milestones yet").font(.subheadline).foregroundStyle(.secondary)
                    Text("Add your graduations, jobs, moves and more.")
                        .font(.caption).foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 24)
                .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(appModel.timeline) { m in
                        TimelineRow(milestone: m, ageAtEvent: ageAtEvent(m))
                            .swipeActions {
                                Button(role: .destructive) {
                                    appModel.deleteMilestone(m)
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                        if m.id != appModel.timeline.last?.id { Divider() }
                    }
                }
                .mileCard()
            }
        }
    }

    // MARK: Helpers

    private func addTapped() {
        if appModel.milestoneLimitReached { showPaywall = true } else { showAdd = true }
    }

    private func breakdown(for me: Person) -> AgeMath.AgeBreakdown {
        AgeMath.breakdown(from: me.birthdate, to: now, calendar: cal)
    }

    private func nextBirthdayDays(_ me: Person) -> String {
        guard let d = AgeMath.daysUntilNextAnniversary(of: me.birthdate, from: now, calendar: cal) else { return "—" }
        return "\(d)"
    }

    private func ageAtEvent(_ m: Milestone) -> String? {
        guard let me = appModel.me, m.date >= me.birthdate else { return nil }
        let years = AgeMath.ageInYears(from: me.birthdate, to: m.date, calendar: cal)
        return "age \(years)"
    }

    private func ordinal(_ n: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .ordinal
        return (f.string(from: NSNumber(value: n)) ?? "\(n)") + " year"
    }
}
