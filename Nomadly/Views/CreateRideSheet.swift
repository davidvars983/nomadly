import SwiftUI
import MapKit

struct CreateRideSheet: View {
    let onCreated: (Ride) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var address = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.midnight.ignoresSafeArea()

                Form {
                    Section {
                        TextField("e.g. Saturday Sunset Ride", text: $name)
                            .autocorrectionDisabled()
                    } header: {
                        Text("Ride Name")
                    }

                    Section {
                        TextField("e.g. Bondi Pavilion car park", text: $address)
                            .autocorrectionDisabled()
                    } header: {
                        Text("Meeting Point")
                    }

                    if let error = errorMessage {
                        Section {
                            Text(error)
                                .foregroundStyle(.red)
                                .font(.callout)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("New Ride Out")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { Task { await createRide() } }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                        .bold()
                }
            }
        }
    }

    private func createRide() async {
        isSaving = true
        defer { isSaving = false }

        guard let userId = try? await supabase.auth.session.user.id else {
            errorMessage = "You need to be signed in to create a ride."
            return
        }

        // Geocode the address so we can drop a pin on the map
        var lat: Double? = nil
        var lng: Double? = nil
        if !address.isEmpty {
            let geocoder = CLGeocoder()
            if let placemark = try? await geocoder.geocodeAddressString(address).first,
               let loc = placemark.location {
                lat = loc.coordinate.latitude
                lng = loc.coordinate.longitude
            }
        }

        let payload: [String: AnyJSON] = [
            "name":         .string(name),
            "created_by":   .string(userId.uuidString.lowercased()),
            "status":       .string("waiting"),
            "meet_lat":     lat.map { .double($0) } ?? .null,
            "meet_lng":     lng.map { .double($0) } ?? .null,
            "meet_address": address.isEmpty ? .null : .string(address)
        ]

        do {
            let ride: Ride = try await supabase
                .from("rides")
                .insert(payload)
                .select()
                .single()
                .execute()
                .value
            onCreated(ride)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
