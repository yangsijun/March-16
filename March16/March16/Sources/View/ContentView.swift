//
//  ContentView.swift
//  March16
//
//  Created by 양시준 on 12/1/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sideBarEdge) private var sideBarEdge
    @Environment(\.fitsCalendarPane) private var fitsCalendarPane
    @AppStorage("isCalendarPaneVisible") private var isCalendarPaneVisible: Bool = true
    @Query private var bookmarks: [Bookmark]

    var userSettings = UserSettings.shared
    var verseStore = VerseStore.shared

    @State private var isCalendarPresented: Bool = false
    @State private var isShareSheetPresented: Bool = false
    @State private var isSettingsPresented: Bool = false
    @State private var calendarDate: Date = Date()
    @State private var selectedDate: Date? = Date()
    @State private var displayedDate: Date = Date()

    var dailyVerse: DailyVerse {
        // Access userSettings to trigger refresh when version changes.
        // VerseStore loads from CloudKit on a cache miss and refreshes the view
        // when the fetch completes.
        _ = userSettings.selectedVersion
        return verseStore.verse(for: displayedDate)
    }

    private var canGoToNextDay: Bool {
        let calendar = Calendar.current
        return !calendar.isDateInToday(displayedDate)
    }

    var isBookmarked: Bool {
        let dateId = Bookmark.dateId(for: displayedDate)
        return bookmarks.contains { $0.dateId == dateId }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if fitsCalendarPane {
                    splitPanes
                } else {
                    versePane()
                }
                BottomBar(
                    isCalendarPresented: $isCalendarPresented,
                    isBookmarked: isBookmarked,
                    isShareSheetPresented: $isShareSheetPresented,
                    isSettingsPresented: $isSettingsPresented,
                    calendarDate: $calendarDate,
                    selectedDate: $selectedDate,
                    isToday: Calendar.current.isDateInToday(displayedDate),
                    onBookmarkTapped: toggleBookmark,
                    onTodayTapped: goToToday
                )
                if !fitsCalendarPane {
                    CalendarView(isPresented: $isCalendarPresented, date: $calendarDate, selectedDate: $selectedDate)
                        .opacity(isCalendarPresented ? 1 : 0)
                }
            }
            .background(AppColor.background)
        }
        .sheet(isPresented: $isShareSheetPresented) {
            ShareView(date: displayedDate, dailyVerse: dailyVerse)
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
        }
        .onChange(of: fitsCalendarPane) { _, fits in
            // Otherwise a calendar opened before unfolding covers the verse again after folding.
            if fits { isCalendarPresented = false }
        }
        .onChange(of: selectedDate) { _, newDate in
            if let date = newDate {
                displayedDate = date
            }
        }
    }

    private var splitPanes: some View {
        GeometryReader { proxy in
            let fold = proxy.foldFrame
            let calendarX = fold?.maxX ?? proxy.size.width / 2
            let verseWidth = isCalendarPaneVisible ? fold?.minX ?? calendarX : proxy.size.width

            ZStack(alignment: .topLeading) {
                versePane(width: verseWidth)
                    .frame(width: verseWidth)
                // Stays mounted while hidden: its lazy rows would shift around if inserted mid-animation.
                CalendarView(isPresented: $isCalendarPresented, date: $calendarDate, selectedDate: $selectedDate, isPane: true)
                    .frame(width: proxy.size.width - calendarX)
                    .offset(x: isCalendarPaneVisible ? calendarX : calendarX + 32)
                    .opacity(isCalendarPaneVisible ? 1 : 0)
                    .allowsHitTesting(isCalendarPaneVisible)
                    .accessibilityHidden(!isCalendarPaneVisible)
            }
        }
        // withAnimation doesn't carry over: BottomBar writes this through AppStorage.
        .animation(.smooth(duration: 0.4), value: isCalendarPaneVisible)
    }

    /// `width` is the final width of the pane. Changing it fades the verse over to its new line breaks
    /// instead of rewrapping the text on every frame.
    private func versePane(width: CGFloat? = nil) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                DateView(date: displayedDate)
                ZStack(alignment: .topLeading) {
                    VerseView(dailyVerse: dailyVerse)
                        .contextMenu {
                            Button {
                                UIPasteboard.general.string = "[\(dailyVerse.referenceString)] \(dailyVerse.content)"
                            } label: {
                                Label(String(localized: "Copy"), systemImage: "doc.on.doc")
                            }
                        }
                        .frame(width: width)
                        .id(width)
                        // The old lines leave before the new ones arrive, so the two never overlap.
                        .transition(.asymmetric(
                            insertion: .opacity.animation(.easeOut(duration: 0.25).delay(0.15)),
                            removal: .opacity.animation(.easeOut(duration: 0.12))
                        ))
                }
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        // Lets a long verse scroll clear of the bottom bar.
        .contentMargins(.bottom, sideBarEdge != nil ? 0 : 80, for: .scrollContent)
        .background(AppColor.background)
        .simultaneousGesture(
            DragGesture(minimumDistance: 50)
                .onEnded { value in
                    let horizontal = value.translation.width
                    let vertical = value.translation.height

                    // Only handle horizontal swipes
                    guard abs(horizontal) > abs(vertical) else { return }

                    if horizontal > 0 {
                        // Swipe right -> previous day
                        goToPreviousDay()
                    } else {
                        // Swipe left -> next day
                        goToNextDay()
                    }
                }
        )
    }

    private func toggleBookmark() {
        let dateId = Bookmark.dateId(for: displayedDate)
        if let existingBookmark = bookmarks.first(where: { $0.dateId == dateId }) {
            modelContext.delete(existingBookmark)
        } else {
            modelContext.insert(Bookmark(dateId: dateId))
        }
    }

    private func goToPreviousDay() {
        if let newDate = Calendar.current.date(byAdding: .day, value: -1, to: displayedDate) {
            withAnimation(.easeInOut(duration: 0.2)) {
                displayedDate = newDate
                selectedDate = newDate
                calendarDate = newDate
            }
        }
    }

    private func goToNextDay() {
        guard canGoToNextDay else { return }
        if let newDate = Calendar.current.date(byAdding: .day, value: 1, to: displayedDate) {
            withAnimation(.easeInOut(duration: 0.2)) {
                displayedDate = newDate
                selectedDate = newDate
                calendarDate = newDate
            }
        }
    }

    private func goToToday() {
        let today = Date()
        guard !Calendar.current.isDateInToday(displayedDate) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            displayedDate = today
            selectedDate = today
            calendarDate = today
        }
    }
}

struct DateView: View {
    var date: Date
    var monthString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.dateFormat = "MMM"
        return formatter.string(from: date).uppercased()
    }
    var dayString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Text(monthString)
                .appFont(.dateMonthSmall)
                .frame(height: 32)
            Text(dayString)
                .appFont(.dateDayLarge)
                .frame(height: 128)
        }
        .foregroundStyle(AppColor.primary)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 32)
        .padding(.top, 48)
        .padding(.bottom, 32)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Bookmark.self, inMemory: true)
}
