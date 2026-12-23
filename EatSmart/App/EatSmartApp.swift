import SwiftUI

@main
struct EatSmartApp: App {
    @StateObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let store = Self.makeStore()
        store.checkIn()
        _store = StateObject(wrappedValue: store)

        // Rounded navigation titles, to match the rest of the app.
        func rounded(_ style: UIFont.TextStyle, _ weight: UIFont.Weight) -> UIFont {
            let size = UIFont.preferredFont(forTextStyle: style).pointSize
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        }
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: rounded(.largeTitle, .heavy)]
        UINavigationBar.appearance().titleTextAttributes = [.font: rounded(.headline, .bold)]
    }

    private static func makeStore() -> AppStore {
        #if DEBUG
        // For testing: separate storage, and a date moved forward to see later days open.
        let env = ProcessInfo.processInfo.environment
        if let suite = env["EATSMART_SUITE"], let defaults = UserDefaults(suiteName: suite) {
            let days = Double(env["EATSMART_DAYS"] ?? "") ?? 0
            let store = AppStore(storage: DefaultsBox(defaults), now: { Date().addingTimeInterval(days * 86_400) })
            if let who = env["EATSMART_PERSONA"].flatMap(Persona.init), !store.onboarded {
                store.profile.name = "Sam"
                store.profile.persona = who
                store.profile.cookStyle = who.defaultStyle
                if let goal = env["EATSMART_GOAL"].flatMap(Goal.init) {
                    store.profile.goal = goal
                    if goal == .fatLoss { store.profile.targetWeightKg = 70 }
                }
                store.generatePlan()
                store.onboarded = true
            }
            return store
        }
        #endif
        return AppStore()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modifier(SplashOverlay(persona: store.onboarded ? store.profile.persona : nil))
                .environmentObject(store)
                .tint(.brand)
                .onChange(of: scenePhase) {
                    if scenePhase == .active { store.openNewDays(); store.checkIn() }
                    if scenePhase == .background { store.checkOut() }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in store.openNewDays() }
                .onChange(of: store.upcomingReminders, initial: true) { ReminderCenter.update(store.upcomingReminders) }
                .preferredColorScheme(.light) // the palette is designed for light only
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @State private var noticeSeen = false

    var body: some View {
        Group {
            if store.onboarded {
                MainTabView()
            } else {
                WelcomeView()
            }
        }
        .accessibilityHidden(store.hello != nil || store.dayWon != nil)
        .overlay {
            if let day = store.dayWon {
                DayWonScreen(day: day).transition(.opacity)
            } else if let buddy = store.hello {
                BuddyScreen(buddy: buddy).transition(.opacity)
            }
        }
        .animation(.default, value: store.onboarded)
        .animation(.easeInOut(duration: 0.3), value: store.hello)
        .animation(.easeInOut(duration: 0.3), value: store.dayWon)
        .alert("About your data", isPresented: Binding(get: { store.storageProblem != nil && !noticeSeen }, set: { if !$0 { noticeSeen = true } })) {
            Button("OK") { noticeSeen = true }
        } message: {
            Text(store.storageProblem?.message ?? "")
        }
        .onChange(of: store.storageProblem) { noticeSeen = false }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        TabView(selection: $store.tab) {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }.tag(AppTab.home)
            RecipesView().tabItem { Label("Recipes", systemImage: "fork.knife") }.tag(AppTab.recipes)
            PlanView().tabItem { Label("My Plan", systemImage: "calendar") }.tag(AppTab.plan)
            ShoppingView().tabItem { Label("Shopping", systemImage: "cart.fill") }.tag(AppTab.shopping)
            ProfileView().tabItem { Label("Profile", systemImage: "person.fill") }.tag(AppTab.profile)
        }
    }
}
