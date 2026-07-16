import SwiftUI

struct AddMilestoneView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var label = ""
    @State private var date = Date()
    @State private var category = "Personal"
    @State private var symbol = "star.fill"
    @State private var showPaywall = false

    private var categories: [MilestoneCategory] { appModel.catalog.categories }
    private var suggestions: [MilestoneSuggestion] { appModel.catalog.suggestions }

    var body: some View {
        NavigationStack {
            ZStack {
                MileBackground()
                Form {
                    if !suggestions.isEmpty {
                        Section("Quick add") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(suggestions) { s in
                                        Button {
                                            label = s.label
                                            category = s.category
                                            symbol = s.symbol
                                            Haptics.tap()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: s.symbol)
                                                Text(s.label).lineLimit(1)
                                            }
                                            .font(.subheadline)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(Color.mileField, in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                        }
                    }

                    Section("Milestone") {
                        TextField("What happened?", text: $label)
                            .accessibilityIdentifier("milestone-label")
                        DatePicker("Date", selection: $date, in: ...Date().addingTimeInterval(60*60*24*365*120),
                                   displayedComponents: .date)
                            .tint(Color.mileAccent)
                    }

                    Section("Category") {
                        Picker("Category", selection: $category) {
                            ForEach(categories) { c in
                                Label(c.name, systemImage: c.symbol).tag(c.name)
                            }
                        }
                        .pickerStyle(.navigationLink)
                        .onChange(of: category) { _, newValue in
                            symbol = appModel.catalog.symbol(for: newValue)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Add milestone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .accessibilityIdentifier("milestone-save")
                        .disabled(label.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private func save() {
        let ok = appModel.addMilestone(
            label: label.trimmingCharacters(in: .whitespaces),
            date: date, category: category, symbol: symbol)
        if ok {
            Haptics.success()
            dismiss()
        } else {
            // Free cap reached between opening and saving — offer Pro.
            showPaywall = true
        }
    }
}
