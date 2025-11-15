import SwiftUI

struct CalendarDayView: View {
    let date: Date
    let items: [CalendarItem]
    @ObservedObject var viewModel: CalendarViewModel
    @State private var selectedItem: CalendarItem?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Date header
                HStack {
                    Text(date, style: .date)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Spacer()
                    
                    Text("\(items.count) \(items.count == 1 ? "item" : "items")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.top)
                
                if items.isEmpty {
                    emptyStateView
                } else {
                    itemsListView
                }
            }
        }
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No items scheduled")
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private var itemsListView: some View {
        VStack(spacing: 12) {
            ForEach(items) { item in
                CalendarItemRow(item: item)
                    .onTapGesture {
                        selectedItem = item
                    }
            }
        }
        .padding(.horizontal)
        .sheet(item: $selectedItem) { item in
            CalendarItemDetailView(item: item, viewModel: viewModel)
        }
    }
}

// MARK: - Calendar Item Row

struct CalendarItemRow: View {
    let item: CalendarItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Time indicator
            VStack(alignment: .leading, spacing: 2) {
                Text(item.startTime, style: .time)
                    .font(.headline)
                
                Text(item.endTime, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 60)
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.title)
                        .font(.headline)
                    
                    Spacer()
                    
                    // Type indicator
                    Image(systemName: item.type == .booking ? "calendar" : "figure.strengthtraining.traditional")
                        .font(.caption)
                        .foregroundColor(item.type == .booking ? .blue : .orange)
                }
                
                Text(item.type == .booking ? "Booking" : "Workout Session")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Calendar Item Detail View

struct CalendarItemDetailView: View {
    let item: CalendarItem
    @ObservedObject var viewModel: CalendarViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var booking: Booking?
    @State private var workoutSession: WorkoutSession?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let booking = booking {
                        BookingDetailContent(booking: booking)
                    } else if let session = workoutSession {
                        WorkoutSessionDetailContent(session: session)
                    } else {
                        ProgressView("Loading...")
                    }
                }
                .padding()
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            await loadItem()
        }
    }
    
    private func loadItem() async {
        switch item.type {
        case .booking:
            // Load booking details
            // In a real implementation, you'd fetch the booking by ID
            break
        case .workoutSession:
            // Load workout session details
            // In a real implementation, you'd fetch the session by ID
            break
        }
    }
}

struct BookingDetailContent: View {
    let booking: Booking
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailRow(label: "Time", value: "\(booking.startDate, style: .time) - \(booking.endDate, style: .time)")
            DetailRow(label: "Date", value: booking.startDate, style: .date)
            if let location = booking.location {
                DetailRow(label: "Location", value: location)
            }
            if let description = booking.description {
                DetailRow(label: "Description", value: description)
            }
            DetailRow(label: "Status", value: booking.bookingStatus.rawValue)
        }
    }
}

struct WorkoutSessionDetailContent: View {
    let session: WorkoutSession
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailRow(label: "Time", value: Date(timeIntervalSince1970: session.startTime), style: .time)
            DetailRow(label: "Date", value: Date(timeIntervalSince1970: session.startTime), style: .date)
            DetailRow(label: "Status", value: session.sessionStatus.rawValue)
            if let notes = session.notes {
                DetailRow(label: "Notes", value: notes)
            }
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    var style: Date.FormatStyle?
    
    init(label: String, value: String) {
        self.label = label
        self.value = value
        self.style = nil
    }
    
    init(label: String, value: Date, style: Date.FormatStyle) {
        self.label = label
        self.value = value.formatted(style)
        self.style = style
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.body)
        }
    }
}

// MARK: - Preview

struct CalendarDayView_Previews: PreviewProvider {
    static var previews: some View {
        CalendarDayView(
            date: Date(),
            items: [],
            viewModel: CalendarViewModel()
        )
    }
}

