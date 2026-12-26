import SwiftUI

struct PresentationSettingsView: View {
    @EnvironmentObject private var presentationState: PresentationState
    @EnvironmentObject private var userPreferences: UserPreferences
    @Environment(\.dismiss) private var dismiss

    @State private var showResetAlert = false
    @State private var showLayoutCustomization = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    // Layout Customization
                    layoutCustomizationSection

                    // Feature Toggles
                    featureTogglesSection

                    // UI Preferences
                    uiPreferencesSection

                    // Laser Pointer Settings
                    laserPointerSection

                    // Feedback Settings
                    feedbackSection

                    // Reset Section
                    resetSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Presentation Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .alert("Reset Settings", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                userPreferences.resetToDefaults()
            }
        } message: {
            Text("This will reset all presentation settings to their default values.")
        }
        .sheet(isPresented: $showLayoutCustomization) {
            LayoutCustomizationView()
        }
    }

    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 20) {
            // Modern animated icon
            Image(systemName: "gearshape.2.fill")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .symbolEffect(.pulse)

            VStack(spacing: 12) {
                Text("Presentation Settings")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)

                Text("Fine-tune your presentation experience with powerful customization options")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Quick stats
            HStack(spacing: 20) {
                QuickStatView(
                    icon: "checkmark.circle.fill",
                    value: "\(enabledFeaturesCount)",
                    label: "Features Enabled",
                    color: .green
                )

                QuickStatView(
                    icon: "paintbrush.fill",
                    value: "Modern",
                    label: "Theme",
                    color: .purple
                )

                QuickStatView(
                    icon: "target",
                    value: "\(Int(userPreferences.laserPointerSize))",
                    label: "Laser Size",
                    color: .red
                )
            }
        }
        .padding(.vertical, 24)
    }

    private var enabledFeaturesCount: Int {
        var count = 0
        if userPreferences.enableLaserPointer { count += 1 }
        if userPreferences.enableDrawingMode { count += 1 }
        if userPreferences.enableNotesPanel { count += 1 }
        if userPreferences.showNextSlidePreview { count += 1 }
        if userPreferences.showProgressIndicator { count += 1 }
        return count
    }

    // MARK: - Layout Customization Section
    private var layoutCustomizationSection: some View {
        SettingsSection(title: "Layout & Design", icon: "rectangle.3.group.fill", color: .purple) {
            VStack(spacing: 20) {
                // Layout Editor Button
                Button(action: {
                    showLayoutCustomization = true
                }) {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.purple.opacity(0.1))
                                .frame(width: 50, height: 50)

                            Image(systemName: "wand.and.stars")
                                .font(.title2)
                                .foregroundColor(.purple)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Advanced Layout Editor")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Drag, resize, and customize all presentation components")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.purple)
                    }
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.purple.opacity(0.05))
                        .stroke(.purple.opacity(0.2), lineWidth: 1)
                )

                Divider()

                // Quick Layout Toggles
                VStack(spacing: 12) {
                    Text("Quick Layout Options")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                        LayoutToggleCard(
                            icon: "sidebar.right",
                            title: "Notes Panel",
                            isOn: $userPreferences.enableNotesPanel
                        )

                        LayoutToggleCard(
                            icon: "eye.fill",
                            title: "Next Preview",
                            isOn: $userPreferences.showNextSlidePreview
                        )

                        LayoutToggleCard(
                            icon: "timer",
                            title: "Show Timer",
                            isOn: $userPreferences.showCurrentTime
                        )

                        LayoutToggleCard(
                            icon: "number.circle",
                            title: "Slide Numbers",
                            isOn: $userPreferences.showSlideNumbers
                        )
                    }
                }
            }
        }
    }

    // MARK: - Feature Toggles Section
    private var featureTogglesSection: some View {
        SettingsSection(title: "Features & Controls", icon: "togglepower", color: .green) {
            VStack(spacing: 20) {
                // Primary Features
                VStack(spacing: 16) {
                    Text("Core Features")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 12) {
                        EnhancedSettingsToggle(
                            title: "Laser Pointer",
                            subtitle: "Point and highlight content with precision",
                            icon: "target",
                            color: .red,
                            isOn: $userPreferences.enableLaserPointer
                        )

                        Divider()

                        EnhancedSettingsToggle(
                            title: "Drawing Mode",
                            subtitle: "Annotate slides with Apple Pencil or touch",
                            icon: "pencil.tip",
                            color: .orange,
                            isOn: $userPreferences.enableDrawingMode
                        )
                    }
                }

                Divider()

                // Interface Elements
                VStack(spacing: 16) {
                    Text("Interface Elements")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 12) {
                        EnhancedSettingsToggle(
                            title: "Welcome Hints",
                            subtitle: "Show helpful tips for new users",
                            icon: "lightbulb.fill",
                            color: .yellow,
                            isOn: $userPreferences.showWelcomeHints
                        )

                        Divider()

                        EnhancedSettingsToggle(
                            title: "Progress Indicator",
                            subtitle: "Display presentation progress bar",
                            icon: "chart.bar.fill",
                            color: .blue,
                            isOn: $userPreferences.showProgressIndicator
                        )
                    }
                }
            }
        }
    }

    // MARK: - UI Preferences Section
    private var uiPreferencesSection: some View {
        SettingsSection(title: "Display & Interface", icon: "tv.fill", color: .blue) {
            VStack(spacing: 20) {
                // Display Elements Grid
                VStack(spacing: 16) {
                    Text("Display Elements")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                        DisplayToggleCard(
                            icon: "clock.fill",
                            title: "Current Time",
                            description: "Show live time",
                            isOn: $userPreferences.showCurrentTime
                        )

                        DisplayToggleCard(
                            icon: "number.circle.fill",
                            title: "Slide Numbers",
                            description: "Display slide count",
                            isOn: $userPreferences.showSlideNumbers
                        )
                    }
                }
            }
        }
    }

    // MARK: - Laser Pointer Section
    private var laserPointerSection: some View {
        SettingsSection(title: "Laser Pointer", icon: "target", color: .red) {
            VStack(spacing: 20) {
                // Laser Pointer Preview
                VStack(spacing: 16) {
                    Text("Preview")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.black.opacity(0.05))
                            .frame(height: 120)

                        Circle()
                            .fill(Color(userPreferences.laserPointerColor))
                            .frame(width: userPreferences.laserPointerSize * 2, height: userPreferences.laserPointerSize * 2)
                            .shadow(color: Color(userPreferences.laserPointerColor).opacity(0.6), radius: 8)
                            .pulse()
                    }
                }

                Divider()

                // Size Control
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Size")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        Spacer()

                        Text("\(Int(userPreferences.laserPointerSize))px")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.red.opacity(0.1))
                            .cornerRadius(6)
                    }

                    Slider(
                        value: $userPreferences.laserPointerSize,
                        in: 10...40,
                        step: 2
                    ) {
                        Text("Size")
                    } minimumValueLabel: {
                        Image(systemName: "circle.fill")
                            .font(.caption2)
                            .foregroundColor(.red)
                    } maximumValueLabel: {
                        Image(systemName: "circle.fill")
                            .font(.title3)
                            .foregroundColor(.red)
                    }
                    .tint(.red)
                }

                Divider()

                // Color Selection
                VStack(alignment: .leading, spacing: 12) {
                    Text("Color")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(["red", "blue", "green", "orange", "purple"], id: \.self) { color in
                            Button(action: {
                                userPreferences.laserPointerColor = color
                                // Add haptic feedback
                                HapticFeedback.selection()
                            }) {
                                ZStack {
                                    Circle()
                                        .fill(Color(color))
                                        .frame(width: 44, height: 44)

                                    if userPreferences.laserPointerColor == color {
                                        Circle()
                                            .stroke(.white, lineWidth: 3)
                                            .frame(width: 44, height: 44)

                                        Image(systemName: "checkmark")
                                            .font(.headline)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                    }
                                }
                                .scaleEffect(userPreferences.laserPointerColor == color ? 1.1 : 1.0)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: userPreferences.laserPointerColor)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Feedback Section
    private var feedbackSection: some View {
        SettingsSection(title: "Feedback & Interaction", icon: "speaker.wave.3.fill", color: .orange) {
            VStack(spacing: 16) {
                EnhancedSettingsToggle(
                    title: "Haptic Feedback",
                    subtitle: "Feel vibrations for button presses and gestures",
                    icon: "iphone.radiowaves.left.and.right",
                    color: .orange,
                    isOn: $userPreferences.enableHapticFeedback
                )

                Divider()

                EnhancedSettingsToggle(
                    title: "Sound Effects",
                    subtitle: "Hear audio cues for interactions and transitions",
                    icon: "speaker.2.fill",
                    color: .mint,
                    isOn: $userPreferences.enableSoundEffects
                )

                // Auto-hide controls with enhanced UI
                if userPreferences.enableHapticFeedback || userPreferences.enableSoundEffects {
                    Divider()

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Auto-hide Controls")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            Spacer()

                            Text("\(Int(userPreferences.autoHideControlsDelay))s")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.orange.opacity(0.1))
                                .cornerRadius(6)
                        }

                        Slider(
                            value: $userPreferences.autoHideControlsDelay,
                            in: 2...10,
                            step: 1
                        ) {
                            Text("Delay")
                        } minimumValueLabel: {
                            Text("2s")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        } maximumValueLabel: {
                            Text("10s")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                        .tint(.orange)
                    }
                }
            }
        }
    }

    // MARK: - Reset Section
    private var resetSection: some View {
        SettingsSection(title: "Reset & Recovery", icon: "arrow.clockwise.circle.fill", color: .red) {
            VStack(spacing: 16) {
                // Warning box
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundColor(.orange)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Danger Zone")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)

                        Text("These actions cannot be undone")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }
                .padding(16)
                .background(.orange.opacity(0.1))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.orange.opacity(0.3), lineWidth: 1)
                )

                Button(action: {
                    showResetAlert = true
                }) {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.red.opacity(0.1))
                                .frame(width: 40, height: 40)

                            Image(systemName: "arrow.clockwise")
                                .font(.title3)
                                .foregroundColor(.red)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Reset All Settings")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Restore all preferences to factory defaults")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.red)
                    }
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Settings Components

struct SettingsSection<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    let content: Content

    init(title: String, icon: String, color: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.color = color
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36, height: 36)

                    Image(systemName: icon)
                        .font(.system(.title3, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text(title)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundColor(.primary)

                Spacer()
            }

            content
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.regularMaterial)
                .stroke(.quaternary, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 2)
    }
}

struct SettingsToggle: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.body, weight: .medium))
                    .foregroundColor(.primary)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .scaleEffect(0.9)
                .onChange(of: isOn) { _, newValue in
                    HapticFeedback.selection()
                }
        }
    }
}

struct QuickStatView: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 44, height: 44)

                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
            }

            Text(value)
                .font(.system(.headline, weight: .bold))
                .foregroundColor(.primary)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct EnhancedSettingsToggle: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isOn ? color.opacity(0.15) : .gray.opacity(0.1))
                    .frame(width: 40, height: 40)

                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(isOn ? color : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.body, weight: .medium))
                    .foregroundColor(.primary)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(color)
                .onChange(of: isOn) { _, newValue in
                    HapticFeedback.selection()
                }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isOn)
    }
}

struct DisplayToggleCard: View {
    let icon: String
    let title: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isOn ? .blue : .secondary)

            VStack(spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isOn ? .primary : .secondary)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .multilineTextAlignment(.center)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .scaleEffect(0.8)
                .tint(.blue)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isOn ? .blue.opacity(0.08) : .gray.opacity(0.05))
                .stroke(isOn ? .blue.opacity(0.2) : .clear, lineWidth: 1)
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isOn)
    }
}

struct LayoutToggleCard: View {
    let icon: String
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isOn ? .purple : .secondary)

            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(isOn ? .primary : .secondary)
                .multilineTextAlignment(.center)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .scaleEffect(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isOn ? .purple.opacity(0.1) : .gray.opacity(0.05))
                .stroke(isOn ? .purple.opacity(0.3) : .clear, lineWidth: 1)
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isOn)
    }
}

// MARK: - View Extensions
extension View {
    func pulse() -> some View {
        self
            .scaleEffect(1.0)
            .animation(
                .easeInOut(duration: 1.5)
                .repeatForever(autoreverses: true),
                value: true
            )
    }
}

#Preview {
    PresentationSettingsView()
}
