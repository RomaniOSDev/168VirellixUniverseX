import SwiftUI
import StoreKit
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @State private var showResetConfirm = false
    @State private var tapTolerance: Double = 20
    @State private var timingTolerance: Double = 0.2
    @State private var largeTargets = false
    @State private var highContrast = false
    @State private var reduceMotion = false
    @State private var theme: ThemeVariant = .ocean

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        return short ?? "1.0"
    }

    var body: some View {
        ScrollableContainer {
            VStack(spacing: 18) {
                AppSectionCard(title: "Statistics", subtitle: "Your rhythm performance summary.") {
                    HStack {
                        statBlock(title: "Activities", value: "\(progress.totalActivitiesPlayed)")
                        statBlock(title: "STARS ⭐", value: "\(progress.totalStarsEarned)")
                    }
                    HStack {
                        statBlock(title: "Play time", value: progress.formattedPlayTime())
                    }
                }

                AppSectionCard(title: "Legal & App Store", subtitle: "Ratings and policy links open system dialogs or Safari.") {
                    settingsRow(title: "Rate Us", symbol: "star.circle.fill") {
                        HapticKit.buttonTap()
                        rateApp()
                    }
                    settingsRow(title: "Privacy Policy", symbol: "hand.raised.fill") {
                        HapticKit.buttonTap()
                        AppLegalLink.privacyPolicy.openExternally()
                    }
                    settingsRow(title: "Terms of Use", symbol: "doc.text.fill") {
                        HapticKit.buttonTap()
                        AppLegalLink.termsOfUse.openExternally()
                    }
                }

                tuningSection
                accessibilitySection
                themeSection
                dailyChallengesSection
                leaderboardSection

                Button {
                    HapticKit.buttonTap()
                    showResetConfirm = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Reset All Progress")
                        Spacer()
                    }
                    .font(.headline)
                    .foregroundStyle(Color.red)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.appSurface.opacity(0.85)))
                }
                .buttonStyle(PrimaryButtonStyle())

                Text("Version \(version)")
                    .font(.footnote)
                    .foregroundStyle(Color.appTextSecondary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                Spacer(minLength: 32)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Settings")
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
        .onAppear {
            tapTolerance = progress.calibrationTapTolerance
            timingTolerance = progress.calibrationTimingTolerance
            largeTargets = progress.accessibilityLargeTargets
            highContrast = progress.accessibilityHighContrast
            reduceMotion = progress.accessibilityReduceMotion
            theme = progress.themeVariant
        }
        .alert("Reset All Progress", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) {
                HapticKit.buttonTap()
            }
            Button("Reset", role: .destructive) {
                HapticKit.majorAction()
                progress.resetAllProgress()
            }
        } message: {
            Text("This removes all saved results, stars, and statistics on this device.")
        }
    }

    private var tuningSection: some View {
        AppSectionCard(title: "Calibrations", subtitle: "Tune input sensitivity.") {
            Text("Tap Window ±\(Int(tapTolerance)) px")
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
            Slider(value: $tapTolerance, in: 10 ... 44, step: 1) { _ in
                progress.updateCalibration(tapTolerance: tapTolerance, timingTolerance: timingTolerance)
            }
            Text("Timing Window ±\(String(format: "%.2f", timingTolerance)) s")
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
            Slider(value: $timingTolerance, in: 0.08 ... 0.45, step: 0.01) { _ in
                progress.updateCalibration(tapTolerance: tapTolerance, timingTolerance: timingTolerance)
            }
        }
    }

    private var accessibilitySection: some View {
        AppSectionCard(title: "Accessibility", subtitle: "Comfort and visibility options.") {
            Toggle("Large Targets", isOn: $largeTargets)
            Toggle("High Contrast", isOn: $highContrast)
            Toggle("Reduce Motion", isOn: $reduceMotion)
        }
        .toggleStyle(.switch)
        .foregroundStyle(Color.appTextSecondary)
        .onChange(of: largeTargets) { _ in
            progress.setAccessibility(largeTargets: largeTargets, highContrast: highContrast, reduceMotion: reduceMotion)
        }
        .onChange(of: highContrast) { _ in
            progress.setAccessibility(largeTargets: largeTargets, highContrast: highContrast, reduceMotion: reduceMotion)
        }
        .onChange(of: reduceMotion) { _ in
            progress.setAccessibility(largeTargets: largeTargets, highContrast: highContrast, reduceMotion: reduceMotion)
        }
    }

    private var themeSection: some View {
        AppSectionCard(title: "Theme Variants", subtitle: "Switch visual style instantly.") {
            Picker("Theme", selection: $theme) {
                Text("Ocean").tag(ThemeVariant.ocean)
                Text("Dusk").tag(ThemeVariant.dusk)
                Text("Pulse").tag(ThemeVariant.pulse)
            }
            .pickerStyle(.segmented)
        }
        .onChange(of: theme) { value in
            progress.setThemeVariant(value)
        }
    }

    private var dailyChallengesSection: some View {
        AppSectionCard(title: "Daily Challenges", subtitle: "Claim rewards after completion.") {
            ForEach(progress.dailyChallenges) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(item.description)
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                    ProgressView(value: min(Double(item.progress), Double(item.target)), total: Double(item.target))
                        .tint(Color.appAccent)
                    HStack {
                        Text("\(item.progress)/\(item.target)")
                            .font(.caption2)
                            .foregroundStyle(Color.appTextSecondary)
                        Spacer()
                        Button(item.claimed ? "Claimed" : "Claim +\(item.rewardStars)⭐") {
                            HapticKit.buttonTap()
                            let reward = progress.claimChallenge(id: item.id)
                            if reward > 0 {
                                HapticKit.starEarned()
                            }
                        }
                        .disabled(item.claimed || !item.isComplete)
                        .appSecondaryButton()
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.appSurface.opacity(0.82)))
            }
        }
    }

    private var leaderboardSection: some View {
        AppSectionCard(title: "Local Leaderboards", subtitle: "Best local runs by activity.") {
            ForEach(ActivityId.allCases) { activity in
                let rows = progress.topLeaderboard(for: activity, difficulty: .normal)
                VStack(alignment: .leading, spacing: 4) {
                    Text(activity.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.appTextPrimary)
                    if rows.isEmpty {
                        Text("No scores yet")
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    } else {
                        ForEach(rows.prefix(3), id: \.id) { item in
                            Text("⭐\(item.stars) • \(item.accuracyPercent)% • combo \(item.bestCombo)")
                                .font(.caption2)
                                .foregroundStyle(Color.appTextSecondary)
                        }
                    }
                }
            }
        }
    }

    private func statBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.appTextPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func settingsRow(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AppActionRowCell(
                title: title,
                subtitle: nil,
                symbol: symbol,
                trailing: nil
            )
        }
        .buttonStyle(PrimaryButtonStyle())
    }

    private func rateApp() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: windowScene)
        }
    }
}
