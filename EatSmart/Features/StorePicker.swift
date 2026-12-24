import SwiftUI

/// The usual store, on the Shopping tab.
struct MyStoreRow: View {
    @EnvironmentObject private var store: AppStore
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text("🏪").font(.title).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.profile.shop?.name ?? "Find stores near you").font(.system(.headline, design: .rounded))
                    Text(store.profile.shop.map { $0.address.isEmpty ? "My store" : "My store · " + $0.address } ?? "Type your zip code and pick your usual store.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .foregroundStyle(Color.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(store.profile.shop == nil ? "" : "Changes your store")
    }
}

/// A zip code, then the grocery stores around it.
struct StorePickerSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var finder = StoreFinder()
    @State private var zip = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        TextField("Zip code", text: $zip)
                            .keyboardType(.numberPad)
                            .textContentType(.postalCode)
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .focused($typing)
                            .onChange(of: zip) { _, new in
                                let clean = String(new.filter { ("0"..."9").contains($0) }.prefix(5))
                                if clean != new { zip = clean }
                            }
                        Button("Find", action: find)
                            .font(.headline).foregroundStyle(.white)
                            .padding(.horizontal, 22).frame(minHeight: 44)
                            .background(Color.ink.opacity(ready ? 1 : 0.35), in: Capsule())
                            .buttonStyle(.plain)
                            .disabled(!ready)
                    }
                    if let problem = finder.problem {
                        Label(problem.message, systemImage: "exclamationmark.circle.fill").font(.subheadline).foregroundStyle(Color.danger)
                    }
                } footer: {
                    Text("Your zip code goes to Apple Maps to find the stores. We don't receive it, and the app never asks for your location.")
                }

                if finder.searching {
                    Section { HStack { Spacer(); ProgressView("Looking for stores…"); Spacer() }.padding(.vertical, 20) }
                }
                if !finder.stores.isEmpty {
                    Section {
                        ForEach(finder.stores) { shop in
                            Button { pick(shop) } label: { row(shop) }.buttonStyle(.plain)
                                .accessibilityAddTraits(shop.id == store.profile.shop?.id ? .isSelected : [])
                        }
                    } header: { Text("Pick your usual store") } footer: {
                        Text("Distances are from the middle of \(finder.found). Prices in the app are US averages, not this store's prices.")
                    }
                }
                if store.profile.shop != nil || store.profile.zip != nil {
                    Section {
                        Button("Remove my store and zip code", role: .destructive) {
                            store.profile.shop = nil
                            store.profile.zip = nil
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .joyBackground(.mint)
            .navigationTitle("Stores near you")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .task {
            if let saved = store.profile.zip { zip = saved; await finder.look(near: saved) } else { typing = true }
        }
    }

    private var ready: Bool { StoreFinder.isZip(zip) && !finder.searching }

    private func find() {
        typing = false
        Task { await finder.look(near: zip) }
    }

    private func pick(_ shop: GroceryStore) {
        store.profile.zip = finder.found
        store.profile.shop = shop
        dismiss()
    }

    private func row(_ shop: GroceryStore) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(shop.name).font(.system(.headline, design: .rounded))
                if !shop.address.isEmpty { Text(shop.address).font(.footnote).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
            Text(store.profile.unit.distance(shop.meters)).font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
            Image(systemName: shop.id == store.profile.shop?.id ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(Color.brand).accessibilityHidden(true)
        }
        .foregroundStyle(Color.ink)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
