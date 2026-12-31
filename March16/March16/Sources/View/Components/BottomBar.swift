//
//  BottomBar.swift
//  March16
//
//  Created by 양시준 on 12/2/25.
//

import SwiftUI

struct BottomBar: View {
    @Environment(\.sideBarEdge) private var sideBarEdge
    @Environment(\.fitsCalendarPane) private var fitsCalendarPane
    @AppStorage("isCalendarPaneVisible") private var isCalendarPaneVisible: Bool = true
    @Binding var isCalendarPresented: Bool
    var isBookmarked: Bool
    @Binding var isShareSheetPresented: Bool
    @Binding var isSettingsPresented: Bool
    @Binding var calendarDate: Date
    @Binding var selectedDate: Date?
    var isToday: Bool
    var onBookmarkTapped: () -> Void
    var onTodayTapped: () -> Void

    var body: some View {
        if let sideBarEdge {
            // Sits in the column iPhone Duo reserves beside the content.
            GeometryReader { proxy in
                let insets = proxy.safeAreaInsets
                VStack(spacing: 8) {
                    Spacer()
                    navigationButtons
                    actionButtons
                }
                .frame(width: sideBarEdge == .leading ? insets.leading : insets.trailing)
                .frame(maxWidth: .infinity, alignment: sideBarEdge == .leading ? .leading : .trailing)
                .padding(.bottom, 16)
                .ignoresSafeArea(edges: .horizontal)
            }
        } else {
            VStack {
                Spacer()
                HStack(spacing: 12) {
                    navigationButtons
                    Spacer()
                    actionButtons
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
    }

    @ViewBuilder
    private var navigationButtons: some View {
        BottomBarButton {
            if fitsCalendarPane {
                if !isCalendarPaneVisible {
                    calendarDate = selectedDate ?? Date()
                }
                isCalendarPaneVisible.toggle()
            } else {
                withAnimation {
                    calendarDate = Date()
                    selectedDate = Date()
                    isCalendarPresented = true
                }
            }
        } label: {
            Label("Calendar", systemImage: "calendar")
        }
        .accessibilityAddTraits(fitsCalendarPane && isCalendarPaneVisible ? .isSelected : [])

        if !isToday {
            BottomBarButton {
                withAnimation {
                    onTodayTapped()
                }
            } label: {
                Label("Today", systemImage: "arrow.uturn.backward")
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        BottomBarButton {
            withAnimation {
                onBookmarkTapped()
            }
        } label: {
            Label("Bookmark", systemImage: isBookmarked ? "bookmark.fill" : "bookmark")
        }
        BottomBarButton {
            withAnimation {
                isShareSheetPresented = true
            }
        } label: {
            Label("Share", systemImage: "square.and.arrow.up")
        }
        BottomBarButton {
            isSettingsPresented = true
        } label: {
            Label("Settings", systemImage: "gearshape")
        }
    }
}

struct BottomBarButton<Label: View>: View {
    var action: () -> Void
    var label: Label
    
    init(action: @escaping () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }
    
    var body: some View {
        Button {
            action()
        } label: {
            Circle()
                .fill(AppColor.background)
                .frame(width: 48, height: 48)
                .overlay(
                    label
                        .labelStyle(.iconOnly)
                        .appFont(.bottomBarIcon)
                )
        }
        .foregroundStyle(AppColor.primary)
    }
}

#Preview {
    @Previewable @State var isCalendarPresented: Bool = false
    @Previewable @State var isBookmarked: Bool = false
    @Previewable @State var isShareSheetPresented: Bool = false
    @Previewable @State var isSettingsPresented: Bool = false
    @Previewable @State var calendarDate: Date = Date()
    @Previewable @State var selectedDate: Date? = Date()

    VStack {
        Spacer()
        BottomBar(
            isCalendarPresented: $isCalendarPresented,
            isBookmarked: isBookmarked,
            isShareSheetPresented: $isShareSheetPresented,
            isSettingsPresented: $isSettingsPresented,
            calendarDate: $calendarDate,
            selectedDate: $selectedDate,
            isToday: false,
            onBookmarkTapped: { isBookmarked.toggle() },
            onTodayTapped: {}
        )
    }
}
