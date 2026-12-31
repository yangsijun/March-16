//
//  March16App.swift
//  March16
//
//  Created by 양시준 on 12/1/25.
//

import SwiftUI
import WidgetKit
import SwiftData
import UserNotifications

@main
struct March16App: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var isInitialized = false

    @AppStorage("lastScheduledLanguage") private var lastScheduledLanguage: String = ""

    var userSettings = UserSettings.shared

    init() {
        requestNotificationPermission()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(userSettings.appearanceMode.colorScheme)
                .task {
                    guard !isInitialized else { return }
                    isInitialized = true
                    await initializeApp()
                }
        }
        .modelContainer(for: Bookmark.self)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await rescheduleNotificationsIfLanguageChanged() }
            }
        }
    }

    private func initializeApp() async {
        // Prefetch today's verse and upcoming week from CloudKit
        await prefetchVersesFromCloudKit()

        // Schedule notifications
        await scheduleNotificationsIfAuthorized()
    }

    private func prefetchVersesFromCloudKit() async {
        let repository = CloudKitVerseRepository.shared
        let versionCode = BibleVersion.current.code

        // Prefetch today's verse first (highest priority)
        _ = try? await repository.fetchDailyVerseAsync(date: Date(), versionCode: versionCode)

        // Prefetch next 7 days for notifications and widget
        var dates: [Date] = []
        for i in 1...7 {
            if let date = Calendar.current.date(byAdding: .day, value: i, to: Date()) {
                dates.append(date)
            }
        }
        await repository.prefetchVerses(for: dates, versionCode: versionCode)

        // The widget only reads this cache, so refresh it once the verses are saved.
        WidgetCenter.shared.reloadTimelines(ofKind: "March16Widget")

        print("[March16] CloudKit prefetch completed")
    }

    private func requestNotificationPermission() {
        NotificationManager.shared.requestAuthorization()
    }

    private func scheduleNotificationsIfAuthorized() async {
        let language = currentLanguageCode
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
        await NotificationManager.shared.scheduleDailyNotification()
        lastScheduledLanguage = language
    }

    private func rescheduleNotificationsIfLanguageChanged() async {
        let currentLanguage = currentLanguageCode
        guard lastScheduledLanguage != currentLanguage else { return }
        await scheduleNotificationsIfAuthorized()
    }

    private var currentLanguageCode: String {
        Locale.current.language.languageCode?.identifier ?? "en"
    }
}
