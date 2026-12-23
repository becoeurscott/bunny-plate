import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var slide = 0
    @State private var showOnboarding = false
    @State private var showRestore = false

    private let slides: [(String, String)] = [
        ("Eat better. Spend smarter. Get stronger.", "Personal nutrition targets, beginner-friendly recipes and a grocery list that respects your budget."),
        ("Know exactly what to eat.", "A weekly plan built around your goal, your tastes and the food you can't eat."),
        ("Cook it, step by step.", "One clear instruction at a time, with timers, so anyone can make a good meal."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Brand card: logo, mascot ring, pager. Measured from the design at 390 pt wide.
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x3FAE7E))
                    Text("Bunny Plate")
                        .font(.system(size: 25, weight: .bold))
                        .tracking(-0.4)
                        .foregroundStyle(Color.ink)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                ZStack {
                    Circle().fill(Color.canvas)
                    Circle().strokeBorder(Color.ink.opacity(0.05), lineWidth: 1)
                    Circle().fill(.background).padding(24)
                    Circle().strokeBorder(Color.ink.opacity(0.05), lineWidth: 1).padding(24)
                    SproutView(size: 156)
                }
                .frame(width: 174, height: 174)
                .padding(.top, 44)

                HStack(spacing: 8) {
                    ForEach(slides.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == slide ? Color.ink : Color(hex: 0xD9D9DE))
                            .frame(width: i == slide ? 18 : 6, height: 6)
                    }
                }
                .padding(.top, 42)
                .animation(.snappy, value: slide)
                .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.background, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 3, y: 1)
            .padding(.horizontal, 16)
            .padding(.top, 4)

            TabView(selection: $slide) {
                ForEach(slides.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(slides[i].0)
                            .font(.system(size: 31, weight: .heavy))
                            .tracking(-0.8)
                            .lineSpacing(-2)
                            .foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(slides[i].1)
                            .font(.system(size: 16))
                            .lineSpacing(3)
                            .foregroundStyle(Color(hex: 0x78787D))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.horizontal, 24)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 168)
            .padding(.top, 26)

            VStack(spacing: 8) {
                Button(store.onboardingStep > 0 ? "Continue setup" : "Get started") { showOnboarding = true }
                    .buttonStyle(.primary)
                Button("I have a backup") { showRestore = true }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .frame(minHeight: 48)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 4)
        }
        .background(Color.canvas)
        .fullScreenCover(isPresented: $showOnboarding) { OnboardingView() }
        .modifier(RestoreBackup(isPresented: $showRestore))
    }
}
