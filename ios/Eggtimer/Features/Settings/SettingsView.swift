//
//  SettingsView.swift
//  Eggtimer
//
//  홈 우상단 기어에서 여는 앱 Settings 시트. 알림·효과음·진동·화면 꺼짐 방지 토글과
//  버전 정보를 담는다. 값은 @AppStorage(AppSettings 키)로 영속되며 HomeView가 같은
//  키를 읽어 실제 동작(알림 예약·시스템 사운드·햅틱)을 게이트한다.
//

import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ProAccess.self) private var pro

    /// 구매 복원 결과 문구(행 오른쪽). 빈 값 = 아직 안 누름.
    @State private var restoreStatus = ""
    @State private var restoring = false

    @AppStorage(AppSettings.notificationsKey) private var notificationsOn = AppSettings.defaultOn
    @AppStorage(AppSettings.hapticsKey) private var hapticsOn = AppSettings.defaultOn
    @AppStorage(AppSettings.soundEffectsKey) private var soundEffectsOn = AppSettings.soundEffectsDefault
    /// 집중 중에만 도는 음악. 켜고 끄는 실제 동작은 홈의 FocusMusicDriver가 이 값을 보고 한다.
    @AppStorage(AppSettings.focusMusicKey) private var focusMusicOn = AppSettings.focusMusicDefault
    /// 화면 꺼짐 방지(Feature 7). 세션 중 ScreenAwake가 참조.
    @AppStorage(ScreenAwake.settingKey) private var keepScreenAwake = true

    /// 알림이 시스템에서 거부돼 켤 수 없을 때 안내 알럿.
    @State private var showDeniedAlert = false

    #if DEBUG
    @State private var showReviewGallery = false
    #endif

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackground()

                ScrollView {
                    AppCard {
                        VStack(spacing: AppSpacing.element) {
                            SettingToggleRow(title: "Notifications", systemImage: "bell", isOn: $notificationsOn)
                            SettingDivider()
                            SettingToggleRow(title: "Sound effects", systemImage: "speaker.wave.2", isOn: $soundEffectsOn)
                            SettingDivider()
                            SettingToggleRow(title: "Focus music", systemImage: "music.note", isOn: $focusMusicOn)
                            SettingDivider()
                            SettingToggleRow(title: "Haptics", systemImage: "iphone.radiowaves.left.and.right", isOn: $hapticsOn)
                            SettingDivider()
                            SettingToggleRow(title: "Keep screen on", systemImage: "sun.max", isOn: $keepScreenAwake)
                            SettingDivider()
                            NavigationLink {
                                ThemePickerView()
                            } label: {
                                HStack {
                                    SettingInfoRow(title: "Theme", systemImage: "paintbrush.pointed", value: "")
                                    Image(systemName: "chevron.right")
                                        .font(.footnote)
                                        .foregroundStyle(AppColor.textSecondary)
                                }
                            }
                            .buttonStyle(.plain)
                            SettingDivider()
                            // 새 기기·재설치에서 산 월드 팩을 되찾는다(심사 3.1.1: 복원 수단 필수).
                            Button {
                                Task { await restorePurchases() }
                            } label: {
                                SettingInfoRow(title: "Restore purchases", systemImage: "arrow.clockwise", value: restoreStatus)
                            }
                            .buttonStyle(.plain)
                            .disabled(restoring)
                            SettingDivider()
                            SettingInfoRow(title: "Version", systemImage: "info.circle", value: appVersion)
                            #if DEBUG
                            SettingDivider()
                            Button {
                                showReviewGallery = true
                            } label: {
                                SettingInfoRow(title: "🛠 Screen Review Gallery(DEBUG)", systemImage: "wrench.and.screwdriver", value: "")
                            }
                            .buttonStyle(.plain)
                            #endif
                        }
                    }
                    // 넓은 창(아이패드 전체화면 시트 등)에서 행이 끝까지 늘어나지 않게.
                    .readableWidth()
                    .padding(.horizontal, AppSpacing.section)
                    .padding(.vertical, AppSpacing.section)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(AppColor.eggAccent)
                }
            }
            .onChange(of: notificationsOn) { _, on in
                guard on else { FocusNotifier.cancel(); return }   // 끄면 예약 Cancel
                // 켤 때: 미결정→시스템 프롬프트, 이미 거부됨→Settings 앱 안내(재프롬프트 불가).
                Task {
                    switch await FocusNotifier.authorizationStatus() {
                    case .notDetermined: await FocusNotifier.requestAuthorization()
                    case .denied:        showDeniedAlert = true
                    default:             break
                    }
                }
            }
            .alert("Notifications are off", isPresented: $showDeniedAlert) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Allow notifications in iOS Settings › Notifications.")
            }
            #if DEBUG
            .fullScreenCover(isPresented: $showReviewGallery) {
                ReviewGalleryView()
            }
            #endif
        }
    }

    private func restorePurchases() async {
        restoring = true
        restoreStatus = String(localized: "Restoring…")
        await pro.restore()
        let ownsAPack = World.allCases.contains { $0.productID != nil && pro.owns($0) }
        restoreStatus = ownsAPack ? String(localized: "Restored") : String(localized: "Nothing to restore")
        restoring = false
    }

    /// 번들 버전(CFBundleShortVersionString). 없으면 "1.0".
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}

#Preview {
    SettingsView()
        .environment(ProAccess())   // ThemePicker(하위) 네비게이션용
        .preferredColorScheme(.dark)
}
