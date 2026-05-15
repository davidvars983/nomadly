import SwiftUI

// Heads-up display overlaid on the live map
struct RideHUDView: View {
    @ObservedObject var vm: RideMapViewModel
    let onEnd: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // ── Top bar ──────────────────────────────────────
            topBar

            Spacer()

            // ── Bottom stats strip ───────────────────────────
            bottomStrip
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            // Ride name + connection indicator
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.ride?.name ?? "Ride")
                    .font(.headline)
                    .foregroundStyle(.white)

                HStack(spacing: 4) {
                    Circle()
                        .fill(vm.isConnected ? Color.green : Color.orange)
                        .frame(width: 7, height: 7)
                    Text(vm.isConnected ? "\(vm.riders.count) rider\(vm.riders.count == 1 ? "" : "s") live" : "Connecting…")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            Spacer()

            // Timer
            Text(vm.formattedElapsed)
                .font(.system(.title3, design: .monospaced).bold())
                .foregroundStyle(.white)

            // End ride button
            Button(action: onEnd) {
                Text("End")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.85), in: Capsule())
            }
            .padding(.leading, 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Bottom strip

    private var bottomStrip: some View {
        HStack(spacing: 0) {
            statCell(
                value: String(format: "%.0f", vm.mySpeedKmh),
                unit: "km/h",
                label: "Speed"
            )
            Divider().frame(height: 36).opacity(0.3)
            statCell(
                value: String(format: "%.2f", vm.distanceTravelledKm),
                unit: "km",
                label: "Distance"
            )
            Divider().frame(height: 36).opacity(0.3)
            statCell(
                value: "\(vm.riders.count)",
                unit: "",
                label: "Riders"
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func statCell(value: String, unit: String, label: String) -> some View {
        VStack(spacing: 1) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(.title2, design: .rounded).bold())
                    .foregroundStyle(.white)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
                .textCase(.uppercase)
                .kerning(0.5)
        }
        .frame(maxWidth: .infinity)
    }
}
