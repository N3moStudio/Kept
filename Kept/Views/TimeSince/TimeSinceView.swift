import SwiftUI
import SwiftData
import KeptCore

struct TimeSinceView: View {
    @Environment(\.studioSize) private var scale
    @Environment(\.modelContext) private var context
    @Environment(\.habitTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Query(filter: #Predicate<TimeSinceRecord> { $0.archivedAt == nil }, sort: \TimeSinceRecord.startedAt) private var records: [TimeSinceRecord]
    @State private var showsNew = false
    @State private var selectedTracker: UUID?
    @State private var undoAction: TimeSinceUndoAction?
    @State private var error: String?
    @State private var feedback = 0
    @State private var reorder = ReorderSession()
    @Environment(\.scenePhase) private var scenePhase

    private var trackers: [TimeSinceTracker] { reorder.ordered(ItemOrdering.trackers(records.map { $0.snapshot })) }

    var body: some View {
        NavigationStack {
            Group {
                if records.isEmpty {
                    ContentUnavailableView {
                        FirstUseTitle(title: "No trackers yet", symbol: "stopwatch")
                    } description: {
                        Text("Choose a start time to see how long it’s been. Each reset stays in your history.")
                    } actions: {
                        Button { showsNew = true } label: { Label("Start a tracker", systemImage: "plus") }
                            .buttonStyle(StudioAction()).frame(maxWidth: 340)
                    }
                } else {
                    let displayedTrackers = trackers
                    List {
                        ForEach(Array(displayedTrackers.enumerated()), id: \.element.id) { index, tracker in
                            card(tracker, index: index, trackerCount: displayedTrackers.count)
                                .frame(maxWidth: 620)
                                .frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                        }

                    }
                    .listStyle(.plain)
                    .onDisappear { reorder.cancel() }
                    .onChange(of: scenePhase) { _, phase in if phase != .active { reorder.cancel() } }
                    .onChange(of: records.map(\.id)) { _, _ in reorder.cancel() }
                    .scrollContentBackground(.hidden)
                    .transaction { if reduceMotion { $0.animation = nil } }

                }
            }
            .background(Color.keptBackground.ignoresSafeArea())
            .timeSinceUndo($undoAction, perform: undo)
            .navigationTitle("Trackers")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { undoAction = nil; showsNew = true } label: { Label("New tracker", systemImage: "plus") }
                        .accessibilityIdentifier("timeSince.new")
                }
            }
            .sheet(isPresented: $showsNew) { TimeSinceEditor(tracker: nil) }
            .navigationDestination(item: $selectedTracker) { id in TimeSinceDetailView(trackerID: id) }
            .sensoryFeedback(.impact(weight: .light), trigger: feedback)
            .alert("Couldn't update tracker", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("Close", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private func card(_ tracker: TimeSinceTracker, index: Int, trackerCount: Int) -> some View {
        TimeSinceStartGate(start: tracker.currentStart) { now in
            ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: scale.metric(regular: 16, compact: 14, accessibility: typeSize.isAccessibilitySize)) {
                Button { selectedTracker = tracker.id } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Image(systemName: tracker.displayIcon)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(tracker.color.color(in: theme))
                                .frame(width: 32, height: 32)
                                .background(tracker.color.color(in: theme).opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                                .accessibilityHidden(true)
                            Text(tracker.name).font(.headline).foregroundStyle(Color.keptForeground)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Color.keptForegroundSecondary)
                                .accessibilityHidden(true)
                        }
                        if now >= tracker.currentStart {
                            Text(tracker.resets.isEmpty ? "Since start" : "Since last reset")
                                .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
                        }
                        ElapsedTimeLabel(start: tracker.currentStart)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(StudioPress())
                .padding(.trailing, 44)
                .accessibilityIdentifier("timeSince.detail.\(tracker.id)")
                HStack {
                    Button { reset(tracker.id) } label: {
                        if typeSize.isAccessibilitySize {
                            Text("Log a reset")
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Label("Log a reset", systemImage: "arrow.counterclockwise")
                                .foregroundStyle(tracker.color.onTint(in: theme))
                        }
                    }
                        .buttonStyle(.bordered).tint(tracker.color.color(in: theme))
                        .frame(minHeight: 44)
                        .accessibilityHint("Records an occurrence and starts counting again. You can undo it.")
                        .accessibilityIdentifier("timeSince.reset.\(tracker.id)")
                        .disabled(now < tracker.currentStart)
                    Spacer(minLength: 8)
                }
            }
            .padding(scale.metric(regular: 18, compact: 17, accessibility: typeSize.isAccessibilitySize))
            .background(Color.keptBackgroundSecondary, in: RoundedRectangle(cornerRadius: 20))
            .contextMenu {
                Button("Archive", systemImage: "archivebox") { archive(tracker.id) }
                    .accessibilityIdentifier("tracker.archive")
                Button("Delete", systemImage: "trash", role: .destructive) { moveToRecentlyDeleted(tracker.id) }
                    .accessibilityIdentifier("tracker.delete")
            }
            .accessibilityAction(named: "Archive") { archive(tracker.id) }
            .accessibilityAction(named: "Delete") { moveToRecentlyDeleted(tracker.id) }
            ReorderGrip(name: tracker.name, identifier: "reorder.tracker.\(tracker.id)",
                id: tracker.id,
                begin: { reorder.begin(tracker.id, among: trackers.map(\.id), reduceMotion: reduceMotion) },
                session: reorder,
                commit: saveTrackerOrder,
                moveUp: index > 0 ? { moveTrackers(from: IndexSet(integer: index), to: index - 1) } : nil,
                moveDown: index + 1 < trackerCount ? { moveTrackers(from: IndexSet(integer: index), to: index + 2) } : nil)
                .padding(10)
            }
        }
    }

    private func archive(_ id: UUID) {
        do {
            try TimeSinceStore().setArchived(true, id: id, in: context)
            undoAction = nil
            feedback += 1
        } catch { self.error = error.localizedDescription }
    }

    private func moveTrackers(from source: IndexSet, to destination: Int) {
        var ids = trackers.map(\.id)
        ids.move(fromOffsets: source, toOffset: destination)
        _ = saveTrackerOrder(ids)
    }

    private func saveTrackerOrder(_ ids: [UUID]) -> Bool {
        do {
            try ItemOrderStore().trackers(ids, in: context)
            feedback += 1
            return true
        } catch { self.error = error.localizedDescription; return false }
    }

    private func moveToRecentlyDeleted(_ id: UUID) {
        do {
            undoAction = nil
            try RecentlyDeletedStore().moveTracker(id: id, in: context)
            WidgetReloader.reloadAll(using: context)
        } catch { self.error = error.localizedDescription }
    }

    private func reset(_ id: UUID) {
        guard var value = records.first(where: { $0.id == id })?.snapshot else { return }
        do {
            let change = try value.reset(at: .now)
            try TimeSinceStore().save(value, in: context)
            undoAction = TimeSinceUndoAction(trackerID: id, change: .added(change),
                lifetime: .seconds(voiceOverEnabled ? 20 : 6))
            feedback += 1
        } catch { self.error = String(localized: "The reset wasn't saved. Check the device time and try again.") }
    }

    private func undo() {
        guard let action = undoAction,
              var value = records.first(where: { $0.id == action.trackerID })?.snapshot else { return }
        do {
            guard try action.undo(in: &value) else { undoAction = nil; return }
            try TimeSinceStore().save(value, in: context)
            undoAction = nil
            feedback += 1
        }
        catch { self.error = error.localizedDescription }
    }
}

#Preview("Dark") {
    TimeSinceView().modelContainer(for: [TimeSinceRecord.self, TimeSinceResetRecord.self], inMemory: true)
        .keptTheme().preferredColorScheme(.dark)
}
