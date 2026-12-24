import StoreKit
import SwiftUI

@main
struct EatSmartApp: App {
    @StateObject private var store: AppStore
    @StateObject private var subscription = Subscription()
    @StateObject private var cloud = Self.makeCloud()
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var community = CommunityServer()
    @StateObject private var remote = RemoteConfigServer()
    private let recipes = RecipeServer()

    init() {
        SampleData.use(recipes.catalog)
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

    private static func makeCloud() -> CloudBackup {
        #if DEBUG
        // Test storage never touches the real iCloud. Two suites with the same EATSMART_CLOUD act as two phones.
        let env = ProcessInfo.processInfo.environment
        if let suite = env["EATSMART_SUITE"], let settings = UserDefaults(suiteName: suite), let shelf = UserDefaults(suiteName: env["EATSMART_CLOUD"] ?? suite + ".cloud") {
            return CloudBackup(shelf: DefaultsShelf(shelf), settings: settings)
        }
        #endif
        return CloudBackup()
    }

    private func updateRecipes() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return } // tests use their own recipes
        #endif
        if let catalog = await recipes.refresh() { store.useRecipes(catalog) }
    }

    /// Only setup shows it.
    private func updateCommunity() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        if !store.onboarded { await community.refresh() }
    }

    /// Maintenance, the oldest supported version and feature switches, set in the admin dashboard.
    private func updateRemote() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        await remote.refresh()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modifier(SplashOverlay(drawing: store.onboarded ? store.profile.persona.splashDrawing : SproutMoves.Scene.couch.still))
                .environmentObject(store)
                .environmentObject(subscription)
                .environmentObject(cloud)
                .environmentObject(community)
                .environmentObject(remote)
                // Asks again every few minutes while the app stays open, so maintenance reaches people who are already in it.
                .task { while !Task.isCancelled { await updateRemote(); try? await Task.sleep(for: .seconds(RemoteConfigServer.pause)) } }
                .tint(.brand)
                .onChange(of: scenePhase) {
                    if scenePhase == .active { cloud.look(); store.openNewDays(); store.checkIn(); Task { await subscription.refresh() }; Task { await updateRecipes() }; Task { await updateCommunity() }; Task { await updateRemote() } }
                    if scenePhase == .background { store.checkOut(); cloud.backUp(store) }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification).receive(on: RunLoop.main)) { cloud.changed($0) }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in store.openNewDays() }
                .onChange(of: store.upcomingReminders, initial: true) { ReminderCenter.update(store.upcomingReminders) }
                .preferredColorScheme(.light) // the palette is designed for light only
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var subscription: Subscription
    @EnvironmentObject private var remote: RemoteConfigServer
    @State private var noticeSeen = false

    private var open: Bool { subscription.access == .open }
    /// Maintenance or a forced update: shown over everything else.
    private var block: RemoteConfig.Block? { remote.block(premium: open) }

    var body: some View {
        Group {
            if !store.onboarded {
                WelcomeView()
            } else {
                // Hard paywall: nothing past this point without a trial or a subscription.
                switch subscription.access {
                case .open: MainTabView()
                case .locked: PaywallView()
                case .checking: Color("SplashBackground").ignoresSafeArea()
                }
            }
        }
        .accessibilityHidden(block != nil || (open && (store.hello != nil || store.dayWon != nil)))
        .overlay {
            if let block {
                ServiceScreen(block: block).transition(.opacity)
            } else if !open {
                EmptyView()
            } else if let day = store.dayWon {
                DayWonScreen(day: day).transition(.opacity)
            } else if let buddy = store.hello {
                BuddyScreen(buddy: buddy).transition(.opacity)
            }
        }
        .animation(.default, value: store.onboarded)
        .animation(.default, value: subscription.access)
        .animation(.default, value: block)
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
    @EnvironmentObject private var remote: RemoteConfigServer
    @Environment(\.requestReview) private var requestReview
    @State private var rating = RatingRequest()

    // Two whole tabs can be switched off from the dashboard. This view is only shown to subscribers.
    private var planOn: Bool { remote.isOn("meal_planner", premium: true) }
    private var shoppingOn: Bool { remote.isOn("shopping_lists", premium: true) }

    var body: some View {
        TabView(selection: $store.tab) {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }.tag(AppTab.home)
            RecipesView().tabItem { Label("Recipes", systemImage: "fork.knife") }.tag(AppTab.recipes)
            if planOn { PlanView().tabItem { Label("My Plan", systemImage: "calendar") }.tag(AppTab.plan) }
            if shoppingOn { ShoppingView().tabItem { Label("Shopping", systemImage: "cart.fill") }.tag(AppTab.shopping) }
            ProfileView().tabItem { Label("Profile", systemImage: "person.fill") }.tag(AppTab.profile)
        }
        // Someone standing on a tab that has just been switched off goes home.
        .onChange(of: [planOn, shoppingOn], initial: true) {
            if (store.tab == .plan && !planOn) || (store.tab == .shopping && !shoppingOn) { store.tab = .home }
        }
        .onChange(of: store.goodMoments) {
            guard rating.goodMoment(planDay: store.todayIndex) else { return }
            Task {
                try? await Task.sleep(for: .seconds(1.2)) // let the celebration close first
                guard UIApplication.shared.applicationState == .active, store.hello == nil, store.dayWon == nil else { return }
                rating.asked()
                requestReview()
            }
        }
    }
}
