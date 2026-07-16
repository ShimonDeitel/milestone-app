import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("milestone.theme") private var themeRaw = AppTheme.system.rawValue

    @State private var showPaywall = false
    @State private var showEditOwner = false
    @State private var confirmDelete = false
    @State private var editName = ""
    @State private var editBirthdate = Date()

    private let cal = Calendar.current

    private var theme: AppTheme {
        get { AppTheme(rawValue: themeRaw) ?? .system }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                Form {
                    proSection
                    if store.isPro { projectionsSection }
                    ownerSection
                    appearanceSection
                    dataSection
                    aboutSection
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showEditOwner) { editOwnerSheet }
            .alert("Delete all data?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive) {
                    appModel.deleteAllData()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes your milestones and people from this device. This can't be undone.")
            }
        }
    }

    // MARK: Sections

    @ViewBuilder private var proSection: some View {
        Section {
            if store.isPro {
                Label("Milestone Pro unlocked", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(Color.mileAccent)
            } else {
                Button {
                    showPaywall = true
                } label: {
                    HStack {
                        Label("Unlock Milestone Pro", systemImage: "sparkles")
                        Spacer()
                        Text(store.displayPrice).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("settings-unlock")
                Button("Restore Purchase") { Task { await store.restore() } }
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var projectionsSection: some View {
        if let me = appModel.me {
            Section("Projections") {
                projectionRow(title: "10,000 days old", date: projectedDay(me, days: 10_000))
                projectionRow(title: "Turn 50", date: AgeMath.dateReachingAge(50, birth: me.birthdate, calendar: cal))
                projectionRow(title: "Turn 100", date: AgeMath.dateReachingAge(100, birth: me.birthdate, calendar: cal))
            }
        }
    }

    private func projectionRow(title: String, date: Date?) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(date.map { Format.mediumDate.string(from: $0) } ?? "—")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var ownerSection: some View {
        if let me = appModel.me {
            Section("You") {
                Button {
                    editName = me.name
                    editBirthdate = me.birthdate
                    showEditOwner = true
                } label: {
                    HStack {
                        Text(me.name.isEmpty ? "Set name" : me.name)
                        Spacer()
                        Text(Format.mediumDate.string(from: me.birthdate)).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("settings-edit-owner")
            }
        }
    }

    private var appearanceSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: Binding(
                get: { themeRaw },
                set: { themeRaw = $0 })) {
                ForEach(AppTheme.allCases) { t in Text(t.label).tag(t.rawValue) }
            }
            .pickerStyle(.segmented)
        }
    }

    private var dataSection: some View {
        Section("Data") {
            Button("Delete all data", role: .destructive) { confirmDelete = true }
                .accessibilityIdentifier("settings-delete")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack { Text("Version"); Spacer(); Text("1.0").foregroundStyle(.secondary) }
            Text("Milestone keeps your dates on your device. No accounts, no ads, no tracking.")
                .font(.footnote).foregroundStyle(.secondary)
        } header: { Text("About") }
    }

    // MARK: Edit owner sheet

    private var editOwnerSheet: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                Form {
                    Section("You") {
                        TextField("Your name", text: $editName)
                        DatePicker("Birthdate", selection: $editBirthdate, in: ...Date(),
                                   displayedComponents: .date)
                            .tint(Color.mileAccent)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showEditOwner = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        appModel.setOwner(name: editName.trimmingCharacters(in: .whitespaces),
                                          birthdate: editBirthdate)
                        Haptics.success()
                        showEditOwner = false
                    }
                }
            }
        }
    }

    // MARK: Helpers

    private func projectedDay(_ me: Person, days: Int) -> Date? {
        cal.date(byAdding: .day, value: days, to: cal.startOfDay(for: me.birthdate))
    }
}
