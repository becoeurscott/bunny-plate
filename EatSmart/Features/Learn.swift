import SwiftUI

extension Lesson.Shelf {
    var tint: Color {
        switch self {
        case .basics: .mint
        case .goals: .peach
        case .supplements: .lilac
        }
    }
}

struct LearnView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 6) {
                    SproutView(size: 100)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("One minute each").font(.system(.title3, design: .rounded, weight: .heavy))
                        Text("\(Lessons.all.filter { store.lessonsRead.contains($0.id) }.count) of \(Lessons.all.count) read")
                            .font(.subheadline)
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(Color.ink)
                .joyCard(.butter, padding: 12)

                ForEach(Lesson.Shelf.allCases, id: \.self) { shelf in
                    SectionTitle(shelf.title).padding(.top, 10)
                    ForEach(Lessons.onShelf(shelf, goal: store.profile.goal)) { lesson in
                        NavigationLink { LessonView(lesson: lesson) } label: { row(lesson) }.buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .joyBackground(.mint)
        .navigationTitle("Learn")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ lesson: Lesson) -> some View {
        HStack(spacing: 12) {
            Text(lesson.emoji).font(.title2).frame(width: 46, height: 46)
                .background(.white.opacity(0.7), in: Circle()).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).font(.system(.headline, design: .rounded))
                Text(lesson.short).font(.subheadline).opacity(0.75)
            }
            Spacer(minLength: 0)
            let read = store.lessonsRead.contains(lesson.id)
            Image(systemName: read ? "checkmark.circle.fill" : "chevron.right")
                .foregroundStyle(read ? Color.brand : Color.ink)
                .accessibilityLabel(read ? "Read" : "")
        }
        .foregroundStyle(Color.ink)
        .joyCard(lesson.shelf.tint, padding: 12)
    }
}

struct LessonView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson
    @State private var finished = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(lesson.emoji).font(.system(size: 64)).accessibilityHidden(true)
                Text(lesson.title)
                    .font(.system(.title, design: .rounded, weight: .heavy))
                    .multilineTextAlignment(.center)
                if let yours = Lessons.yours(lesson.id, store.targets) {
                    Text(yours).font(.headline).multilineTextAlignment(.center)
                        .joyCard(lesson.shelf.tint)
                }
                ForEach(lesson.parts, id: \.self) { part in
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(part.title).font(.system(.headline, design: .rounded, weight: .bold))
                            Text(part.text).font(.body).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Where this comes from").font(.subheadline.weight(.semibold))
                    ForEach(lesson.sources, id: \.self) { source in
                        if let url = URL(string: source.url) {
                            Link(destination: url) { Label(source.name, systemImage: "arrow.up.right.square").font(.subheadline) }
                        }
                    }
                    Text("General information, not medical advice.").font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
                Button("Got it") { finished = true; dismiss() }.buttonStyle(.primary)
            }
            .foregroundStyle(Color.ink)
            .padding(16)
        }
        .joyBackground(lesson.shelf.tint)
        .navigationBarTitleDisplayMode(.inline)
        // Marked once closed, so the card behind doesn't change to the next lesson while this one is open.
        .onDisappear { if finished { store.markRead(lesson.id) } }
    }
}

/// One unread lesson at a time on Home. It goes away when everything is read.
struct LearnCard: View {
    @EnvironmentObject private var store: AppStore

    private var next: Lesson? {
        let order = Lessons.onShelf(.goals, goal: store.profile.goal).prefix(1) + Lessons.all
        return order.first { !store.lessonsRead.contains($0.id) && $0.shelf != .supplements }
    }

    var body: some View {
        if let next {
            NavigationLink { LessonView(lesson: next) } label: {
                HStack(spacing: 12) {
                    Text(next.emoji).font(.title2).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(next.title).font(.system(.headline, design: .rounded))
                        Text("One-minute lesson").font(.subheadline).opacity(0.7)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color.ink)
                .joyCard(.mint)
            }
            .buttonStyle(.plain)
        }
    }
}
