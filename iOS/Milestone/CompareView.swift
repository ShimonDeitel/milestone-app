import SwiftUI

struct CompareView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var now = Date()
    @State private var selectedOther: Person?
    @State private var showAddPerson = false
    @State private var showPaywall = false
    @State private var newName = ""
    @State private var newBirthdate = Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                if store.isPro {
                    proContent
                } else {
                    locked
                }
            }
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                if store.isPro {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showAddPerson = true } label: { Image(systemName: "plus") }
                            .accessibilityIdentifier("compare-add-person")
                    }
                }
            }
            .onReceive(tick) { now = $0 }
            .onAppear { if selectedOther == nil { selectedOther = appModel.others.first } }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showAddPerson) { addPersonSheet }
        }
    }

    // MARK: Pro content

    @ViewBuilder private var proContent: some View {
        if let me = appModel.me {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 12) {
                        personColumn(me)
                        Divider().frame(height: 150)
                        if let other = selectedOther {
                            personColumn(other)
                        } else {
                            addPrompt
                        }
                    }
                    .padding(18)
                    .background(Color.mileCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    if let other = selectedOther {
                        gapCard(me: me, other: other)
                    }

                    if appModel.others.count > 1 {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Compare with").font(.headline)
                            ForEach(appModel.others) { p in
                                Button {
                                    selectedOther = p; Haptics.tap()
                                } label: {
                                    HStack {
                                        Text(p.name.isEmpty ? "Person" : p.name)
                                        Spacer()
                                        if p.id == selectedOther?.id {
                                            Image(systemName: "checkmark").foregroundStyle(Color.mileAccent)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                                .padding(.vertical, 6)
                                if p.id != appModel.others.last?.id { Divider() }
                            }
                        }
                        .mileCard()
                    }
                }
                .padding()
            }
        } else {
            Text("Add your own birthdate first.").foregroundStyle(.secondary)
        }
    }

    private func personColumn(_ p: Person) -> some View {
        let b = AgeMath.breakdown(from: p.birthdate, to: now, calendar: cal)
        return VStack(spacing: 6) {
            Text(p.name.isEmpty ? (p.isMe ? "You" : "Person") : p.name)
                .font(.subheadline.weight(.semibold)).lineLimit(1)
            Text("\(b.years)")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mileAccent).monospacedDigit()
            Text(b.shortString).font(.caption).foregroundStyle(.secondary)
            Text("\(Format.dayCount(AgeMath.totalDays(from: p.birthdate, to: now, calendar: cal))) days")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var addPrompt: some View {
        Button { showAddPerson = true } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus.circle.fill").font(.system(size: 36))
                    .foregroundStyle(Color.mileAccent)
                Text("Add a person").font(.subheadline)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func gapCard(me: Person, other: Person) -> some View {
        let gap = AgeMath.ageGapBreakdown(me.birthdate, other.birthdate, calendar: cal)
        let days = AgeMath.ageGapInDays(me.birthdate, other.birthdate, calendar: cal)
        let older = me.birthdate < other.birthdate ? me : other
        let olderName = (older.name.isEmpty ? (older.isMe ? "You" : "They") : older.name)
        return VStack(spacing: 6) {
            Text("Age gap").font(.headline)
            Text(gap.shortString)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mileAccent)
            Text("\(olderName) \(olderIsOlderVerb(older)) older · \(Format.dayCount(days)) days apart")
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .mileCard()
    }

    private func olderIsOlderVerb(_ older: Person) -> String { older.isMe ? "are" : "is" }

    // MARK: Add person sheet

    private var addPersonSheet: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                Form {
                    Section("Person") {
                        TextField("Name", text: $newName)
                            .accessibilityIdentifier("person-name")
                        DatePicker("Birthdate", selection: $newBirthdate, in: ...Date(),
                                   displayedComponents: .date)
                            .tint(Color.mileAccent)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Add person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddPerson = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let p = appModel.addPerson(name: newName.trimmingCharacters(in: .whitespaces),
                                                   birthdate: newBirthdate)
                        selectedOther = p
                        newName = ""
                        Haptics.success()
                        showAddPerson = false
                    }
                    .accessibilityIdentifier("person-save")
                }
            }
        }
    }

    // MARK: Locked (free)

    private var locked: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Color.mileAccent)
                    .padding(.top, 30)
                Text("Compare ages")
                    .font(.title2.weight(.bold))
                Text("See exactly how far apart two people are — to the day. A Milestone Pro feature.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button { showPaywall = true } label: {
                    Text("Unlock Milestone Pro").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .prominentButton()
                .accessibilityIdentifier("compare-unlock")
            }
            .padding()
        }
    }
}
