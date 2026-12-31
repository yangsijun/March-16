//
//  CalendarView.swift
//  March16
//
//  Created by 양시준 on 12/2/25.
//

import SwiftUI
import SwiftData

struct CalendarView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var bookmarks: [Bookmark]

    var userSettings = UserSettings.shared
    var verseStore = VerseStore.shared

    @Binding var isPresented: Bool
    @Binding var date: Date
    @Binding var selectedDate: Date?
    /// Shown beside the verse, so it needs neither a dismiss button nor its own verse.
    var isPane: Bool = false

    @State private var isShareSheetPresented: Bool = false

    private var selectedDailyVerse: DailyVerse {
        // Access userSettings to trigger refresh when version changes.
        // VerseStore loads from CloudKit on a cache miss and refreshes the view
        // when the fetch completes.
        _ = userSettings.selectedVersion
        guard let selectedDate else { return .placeholder }
        return verseStore.verse(for: selectedDate)
    }

    private var isBookmarked: Bool {
        guard let selectedDate else { return false }
        let dateId = Bookmark.dateId(for: selectedDate)
        return bookmarks.contains { $0.dateId == dateId }
    }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 0) {
                    MonthView(date: date)
                    MonthCalendar(currentMonth: date, selectedDate: $selectedDate)
                        .gesture(
                            DragGesture(minimumDistance: 50)
                                .onEnded { value in
                                    if value.translation.width > 0 {
                                        goToPreviousMonth()
                                    } else {
                                        goToNextMonth()
                                    }
                                }
                        )
                    CalendarBottomBar(date: $date)
                    if !isPane {
                        MiniVerseView(dailyVerse: selectedDailyVerse)
                            .contextMenu {
                                Button {
                                    toggleBookmark()
                                } label: {
                                    Label(
                                        isBookmarked ? String(localized: "Remove Bookmark") : String(localized: "Add Bookmark"),
                                        systemImage: isBookmarked ? "bookmark.slash" : "bookmark"
                                    )
                                }
                                Divider()
                                Button {
                                    isShareSheetPresented = true
                                } label: {
                                    Label(String(localized: "Share"), systemImage: "square.and.arrow.up")
                                }
                                Button {
                                    UIPasteboard.general.string = "[\(selectedDailyVerse.referenceString)] \(selectedDailyVerse.content)"
                                } label: {
                                    Label(String(localized: "Copy"), systemImage: "doc.on.doc")
                                }
                            }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            if !isPane {
                CalendarTopBar(isCalendarPresented: $isPresented)
            }
        }
        .background(AppColor.background)
        .sheet(isPresented: $isShareSheetPresented) {
            if let selectedDate {
                ShareView(date: selectedDate, dailyVerse: selectedDailyVerse)
            }
        }
    }

    private func toggleBookmark() {
        guard let selectedDate else { return }
        let dateId = Bookmark.dateId(for: selectedDate)
        if let existingBookmark = bookmarks.first(where: { $0.dateId == dateId }) {
            modelContext.delete(existingBookmark)
        } else {
            modelContext.insert(Bookmark(dateId: dateId))
        }
    }

    private func goToPreviousMonth() {
        withAnimation {
            date = Calendar.current.date(byAdding: .month, value: -1, to: date) ?? date
        }
    }

    private func goToNextMonth() {
        withAnimation {
            date = Calendar.current.date(byAdding: .month, value: 1, to: date) ?? date
        }
    }
}

struct MonthView: View {
    var date: Date
    var yearString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }
    var monthString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.dateFormat = "MMM"
        return formatter.string(from: date).uppercased()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Text(yearString)
                .appFont(.dateYear)
                .frame(height: 28)
            Text(monthString)
                .appFont(.dateMonthLarge)
                .frame(height: 90)
        }
        .foregroundStyle(AppColor.primary)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 32)
        .padding(.top, 48)
        .padding(.bottom, 32)
    }
}

struct CalendarTopBar: View {
    @Binding var isCalendarPresented: Bool
    
    var body: some View {
        VStack {
            HStack(spacing: 12) {
                BottomBarButton {
                    withAnimation {
                        isCalendarPresented = false
                    }
                } label: {
                    Label(String(localized: "Dismiss"), systemImage: "xmark")
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            Spacer()
        }
    }
}

#Preview {
    @Previewable @State var date = Date()
    @Previewable @State var selectedDate: Date? = Date()
    CalendarView(isPresented: .constant(true), date: $date, selectedDate: $selectedDate)
        .modelContainer(for: Bookmark.self, inMemory: true)
}
