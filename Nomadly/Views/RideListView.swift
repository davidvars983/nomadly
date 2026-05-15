import SwiftUI

// Entry screen: see open rides nearby, or create one
struct RideListView: View {
    // TODO: replace with real auth session
    let mockUserId = UUID()
    let mockDisplayName = "Rider"

    @State private var rides: [Ride] = []
    @State private var isLoading = false
    @State private var showCreate = false
    @State private var selectedRide: Ride?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.midnight.ignoresSafeArea()

                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if rides.isEmpty {
                    emptyState
                } else {
                    rideList
                }
            }
            .navigationTitle("Ride Outs")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showCreate = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color.accent)
                    }
                }
            }
            .task { await loadRides() }
            .sheet(isPresented: $showCreate) {
                CreateRideSheet { newRide in
                    rides.insert(newRide, at: 0)
                }
            }
            .navigationDestination(item: $selectedRide) { ride in
                RideMapView(ride: ride, userId: mockUserId, displayName: mockDisplayName)
            }
        }
    }

    // MARK: - Sub-views

    private var rideList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(rides) { ride in
                    RideCard(ride: ride)
                        .onTapGesture { selectedRide = ride }
                }
            }
            .padding()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bicycle")
                .font(.system(size: 52))
                .foregroundStyle(Color.accent)
            Text("No open rides yet")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("Tap + to start one")
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: - Data

    private func loadRides() async {
        isLoading = true
        defer { isLoading = false }
        do {
            rides = try await supabase
                .from("rides")
                .select()
                .eq("status", value: "waiting")
                .order("created_at", ascending: false)
                .limit(30)
                .execute()
                .value
        } catch {
            // Show empty state on error
        }
    }
}

// MARK: - Ride Card

struct RideCard: View {
    let ride: Ride

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.riderBlue.opacity(0.2))
                    .frame(width: 50, height: 50)
                Image(systemName: "bicycle")
                    .font(.title3)
                    .foregroundStyle(Color.riderBlue)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(ride.name)
                    .font(.headline)
                    .foregroundStyle(.white)
                if let address = ride.meetAddress {
                    Label(address, systemImage: "mappin")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }

            Spacer()

            StatusBadge(status: ride.status)
        }
        .padding()
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct StatusBadge: View {
    let status: RideStatus
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor, in: Capsule())
    }
    private var statusColor: Color {
        switch status {
        case .waiting: return .orange
        case .active:  return .green
        case .ended:   return .gray
        }
    }
}
