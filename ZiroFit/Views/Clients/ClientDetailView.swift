import SwiftUI
import PhotosUI
import WatermelonDB

struct ClientDetailView: View {
    @StateObject private var viewModel: ClientDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEditView = false
    @State private var selectedTab = 0
    
    init(client: Client) {
        _viewModel = StateObject(wrappedValue: ClientDetailViewModel(client: client))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with profile and stats
            headerView
                .padding()
                .background(Color(.systemGroupedBackground))
            
            // Stats cards
            statsView
                .padding(.horizontal)
                .offset(y: -20)
                .padding(.bottom, -20)
            
            // Tab View
            TabView(selection: $selectedTab) {
                // Overview Tab
                OverviewTabView(viewModel: viewModel)
                    .tag(0)
                    .tabItem {
                        Label("Overview", systemImage: "person.fill")
                    }
                
                // Measurements Tab
                MeasurementsTabView(client: viewModel.client)
                    .tag(1)
                    .tabItem {
                        Label("Measurements", systemImage: "ruler")
                    }
                
                // Photos Tab
                PhotosTabView(client: viewModel.client)
                    .tag(2)
                    .tabItem {
                        Label("Photos", systemImage: "photo")
                    }
                
                // Workouts Tab
                WorkoutsTabView(client: viewModel.client)
                    .tag(3)
                    .tabItem {
                        Label("Workouts", systemImage: "dumbbell.fill")
                    }
            }
        }
        .navigationTitle("Client Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { showEditView = true }) {
                        Label("Edit Client", systemImage: "pencil")
                    }
                    
                    Button(role: .destructive) {
                        viewModel.showDeleteConfirmation = true
                    } label: {
                        Label("Delete Client", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Delete Client", isPresented: $viewModel.showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    if await viewModel.deleteClient() {
                        dismiss()
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this client? This action cannot be undone.")
        }
        .alert("Error", isPresented: .constant(viewModel.error != nil)) {
            Button("OK", role: .cancel) {
                viewModel.error = nil
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? "An unknown error occurred")
        }
        .task {
            await viewModel.loadData()
        }
        .sheet(isPresented: $showEditView) {
            NavigationView {
                EditClientView(viewModel: viewModel)
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: 16) {
            // Profile image
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Text(initials)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                
                // Status indicator
                Circle()
                    .fill(viewModel.statusColor)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Circle()
                            .stroke(Color(.systemBackground), lineWidth: 2)
                    )
                    .offset(x: 10, y: 10)
            }
            
            // Name and email
            VStack(spacing: 4) {
                if let user = viewModel.user {
                    Text(user.fullName)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text(user.email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else {
                    ProgressView()
                        .padding()
                }
            }
            
            // Status badge
            Text(viewModel.statusDisplayName.uppercased())
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(viewModel.statusColor.opacity(0.2))
                .foregroundColor(viewModel.statusColor)
                .cornerRadius(12)
        }
    }
    
    private var statsView: some View {
        HStack(spacing: 16) {
            // Workouts count
            StatCard(
                value: "\(viewModel.workoutCount)",
                label: "Workouts",
                icon: "flame.fill",
                color: .red
            )
            
            // Last workout
            StatCard(
                value: viewModel.lastWorkoutDate ?? "Never",
                label: "Last Workout",
                icon: "clock.fill",
                color: .blue
            )
        }
    }
    
    
    private var initials: String {
        guard let name = viewModel.user?.fullName else { return "?" }
        let formatter = PersonNameComponentsFormatter()
        if let components = formatter.personNameComponents(from: name) {
            formatter.style = .abbreviated
            return formatter.string(from: components)
        }
        return String(name.prefix(2)).uppercased()
    }
}

// MARK: - Tab Views

private struct OverviewTabView: View {
    @ObservedObject var viewModel: ClientDetailViewModel
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Client Info
                VStack(spacing: 12) {
                    if let user = viewModel.user {
                        DetailRow(icon: "envelope", label: "Email", value: user.email)
                    }
                    
                    if !viewModel.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Notes", systemImage: "note.text")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Text(viewModel.notes)
                                .font(.body)
                                .padding(.leading, 24)
                                .padding(.top, 4)
                        }
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
                
                // Recent Workouts
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recent Workouts")
                        .font(.headline)
                    
                    if viewModel.workoutSessions.isEmpty {
                        emptyStateView(
                            icon: "dumbbell",
                            message: "No workouts yet"
                        )
                    } else {
                        ForEach(viewModel.workoutSessions.prefix(3)) { session in
                            WorkoutSessionRowSimple(session: session)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

private struct MeasurementsTabView: View {
    let client: Client
    @State private var measurements: [ClientMeasurement] = []
    @State private var showAddMeasurement = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack {
            if isLoading && measurements.isEmpty {
                ProgressView("Loading measurements...")
            } else if measurements.isEmpty {
                emptyStateView(
                    icon: "ruler",
                    message: "No measurements recorded",
                    actionTitle: "Add Measurement"
                ) {
                    showAddMeasurement = true
                }
            } else {
                List {
                    ForEach(measurements) { measurement in
                        MeasurementRow(measurement: measurement)
                    }
                    .onDelete(perform: deleteMeasurement)
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await loadMeasurements()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showAddMeasurement = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddMeasurement) {
            AddMeasurementView(client: client) { measurement in
                measurements.insert(measurement, at: 0)
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .task {
            await loadMeasurements()
        }
    }
    
    private func loadMeasurements() async {
        isLoading = true
        defer { isLoading = false }
        do {
            measurements = try await ClientMeasurement.findByClient(client.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func deleteMeasurement(at offsets: IndexSet) {
        Task {
            for index in offsets {
                let measurement = measurements[index]
                do {
                    try await measurement.delete()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            measurements.remove(atOffsets: offsets)
        }
    }
}

private struct PhotosTabView: View {
    let client: Client
    @State private var photos: [ClientProgressPhoto] = []
    @State private var showAddPhoto = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        VStack {
            if isLoading && photos.isEmpty {
                ProgressView("Loading photos...")
            } else if photos.isEmpty {
                emptyStateView(
                    icon: "photo",
                    message: "No progress photos",
                    actionTitle: "Add Photo"
                ) {
                    showAddPhoto = true
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(photos) { photo in
                            PhotoCard(photo: photo)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        delete(photo)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await loadPhotos()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showAddPhoto = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddPhoto) {
            AddProgressPhotoView(client: client) { photo in
                photos.insert(photo, at: 0)
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .task {
            await loadPhotos()
        }
    }
    
    private func loadPhotos() async {
        isLoading = true
        defer { isLoading = false }
        do {
            photos = try await ClientProgressPhoto.findByClient(client.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func delete(_ photo: ClientProgressPhoto) {
        Task {
            do {
                try await photo.delete()
                photos.removeAll { $0.id == photo.id }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

private struct WorkoutsTabView: View {
    let client: Client
    @State private var workouts: [WorkoutSession] = []
    @State private var isLoading = false
    
    var body: some View {
        VStack {
            if isLoading && workouts.isEmpty {
                ProgressView("Loading workouts...")
            } else if workouts.isEmpty {
                emptyStateView(
                    icon: "dumbbell.fill",
                    message: "No workout sessions"
                )
            } else {
                List {
                    ForEach(workouts) { session in
                        NavigationLink(destination: WorkoutSessionView(session: session)) {
                            WorkoutSessionRowSimple(session: session)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .task {
            await loadWorkouts()
        }
    }
    
    private func loadWorkouts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            workouts = try await WorkoutSession.findByClient(client.id)
        } catch {
            print("Error loading workouts: \(error)")
        }
    }
}

// MARK: - Helper Views

private func emptyStateView(
    icon: String,
    message: String,
    actionTitle: String? = nil,
    action: (() -> Void)? = nil
) -> some View {
    VStack(spacing: 16) {
        Image(systemName: icon)
            .font(.system(size: 50))
            .foregroundColor(.secondary)
            .opacity(0.5)
        
        Text(message)
            .font(.subheadline)
            .foregroundColor(.secondary)
        
        if let actionTitle = actionTitle, let action = action {
            Button(action: action) {
                Text(actionTitle)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
}

private struct WorkoutSessionRowSimple: View {
    let session: WorkoutSession
    @State private var template: WorkoutTemplate?
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(template?.name ?? "Workout Session")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(formatDate(session.startTime))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text(session.status.capitalized)
                .font(.caption2)
                .fontWeight(.semibold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.2))
                .foregroundColor(statusColor)
                .cornerRadius(6)
        }
        .padding(.vertical, 4)
        .task {
            template = try? await session.workoutTemplate?.fetch()
        }
    }
    
    private var statusColor: Color {
        switch session.status.lowercased() {
        case "completed": return .green
        case "in_progress": return .orange
        case "planned": return .blue
        default: return .gray
        }
    }
    
    private func formatDate(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

private struct MeasurementRow: View {
    let measurement: ClientMeasurement
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(measurement.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let notes = measurement.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                if let weight = measurement.weightKg {
                    Text("\(weight, specifier: "%.1f") kg")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                
                if let bodyFat = measurement.bodyFatPercentage {
                    Text("\(bodyFat, specifier: "%.1f")% BF")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

private struct PhotoCard: View {
    let photo: ClientProgressPhoto
    @State private var thumbnail: UIImage?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                if let thumbnail = thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color.gray.opacity(0.2)
                        .overlay(
                            ProgressView()
                        )
                }
            }
            .aspectRatio(3/4, contentMode: .fit)
            .cornerRadius(8)
            .clipped()
            
            Text(photo.date.formatted(date: .abbreviated, time: .omitted))
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let caption = photo.caption, !caption.isEmpty {
                Text(caption)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .onAppear {
            loadThumbnail()
        }
    }
    
    private func loadThumbnail() {
        guard thumbnail == nil else { return }
        let path = photo.imagePath
        if let image = UIImage(contentsOfFile: path) {
            thumbnail = image
        }
    }
}

private struct AddMeasurementView: View {
    let client: Client
    var onSave: (ClientMeasurement) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var weight: String = ""
    @State private var bodyFat: String = ""
    @State private var notes: String = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Measurement")) {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    
                    HStack {
                        Text("Weight")
                        Spacer()
                        TextField("0.0", text: $weight)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("kg")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Body Fat")
                        Spacer()
                        TextField("0.0", text: $bodyFat)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("%")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section(header: Text("Notes")) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle("Add Measurement")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            Task { await save() }
                        }
                        .disabled(!formIsValid)
                    }
                }
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
    
    private var formIsValid: Bool {
        !(weight.isEmpty && bodyFat.isEmpty)
    }
    
    private func save() async {
        guard formIsValid else { return }
        isSaving = true
        defer { isSaving = false }
        
        do {
            let measurement = try await ClientMeasurement.create(
                clientId: client.id,
                date: date,
                weightKg: Double(weight),
                bodyFatPercentage: Double(bodyFat),
                notes: notes.isEmpty ? nil : notes
            )
            onSave(measurement)
            HapticFeedback.success.generate()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct AddProgressPhotoView: View {
    let client: Client
    var onSave: (ClientProgressPhoto) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var date = Date()
    @State private var caption = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Photo")) {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        HStack {
                            Image(systemName: "photo")
                            Text(selectedImageData == nil ? "Choose Photo" : "Change Photo")
                        }
                    }
                    
                    if let data = selectedImageData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(12)
                            .padding(.vertical, 8)
                    }
                    
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                
                Section(header: Text("Caption")) {
                    TextEditor(text: $caption)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Add Progress Photo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            Task { await savePhoto() }
                        }
                        .disabled(selectedImageData == nil)
                    }
                }
            }
            .onChange(of: selectedItem) { newValue in
                guard let item = newValue else {
                    selectedImageData = nil
                    return
                }
                Task {
                    do {
                        if let data = try await item.loadTransferable(type: Data.self) {
                            selectedImageData = data
                        }
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
    
    private func savePhoto() async {
        guard let data = selectedImageData else { return }
        isSaving = true
        defer { isSaving = false }
        
        do {
            let path = try saveImageToDisk(data: data)
            let photo = try await ClientProgressPhoto.create(
                clientId: client.id,
                date: date,
                imagePath: path,
                caption: caption.isEmpty ? nil : caption
            )
            onSave(photo)
            HapticFeedback.success.generate()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func saveImageToDisk(data: Data) throws -> String {
        let fileName = UUID().uuidString + ".jpg"
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let url = directory.appendingPathComponent(fileName)
        try data.write(to: url, options: .atomic)
        return url.path
    }
}

// MARK: - Subcomponents

private struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .imageScale(.small)
                
                Text(label.uppercased())
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
            }
            
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

private struct DetailRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
            }
            
            Spacer()
        }
    }
}


// MARK: - Preview

struct ClientDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let client = Client(
            userId: "user123",
            trainerId: "trainer456",
            status: "active",
            notes: "Prefers morning workouts. Has a knee injury to be mindful of.",
            createdAt: Date().timeIntervalSince1970 - 86400 * 30,
            updatedAt: Date().timeIntervalSince1970
        )
        
        return NavigationView {
            ClientDetailView(client: client)
        }
    }
}
