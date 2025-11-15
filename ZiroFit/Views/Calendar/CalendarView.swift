import SwiftUI
import UIKit

struct CalendarView: View {
    @EnvironmentObject private var authService: AuthService
    @StateObject private var viewModel = CalendarViewModel()
    @State private var selectedDate = Date()
    @State private var showingCreateBooking = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Calendar
                CalendarWrapper(selectedDate: $selectedDate)
                    .frame(height: 400)
                    .padding()
                
                Divider()
                
                // Day view with items
                CalendarDayView(
                    date: selectedDate,
                    items: viewModel.itemsForDate(selectedDate),
                    viewModel: viewModel
                )
                .frame(maxHeight: .infinity)
            }
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingCreateBooking = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .refreshable {
                await viewModel.refresh()
            }
            .sheet(isPresented: $showingCreateBooking) {
                CreateBookingView(viewModel: viewModel, selectedDate: selectedDate)
            }
            .alert("Error", isPresented: .constant(viewModel.error != nil), actions: {
                Button("OK", role: .cancel) {
                    viewModel.error = nil
                }
            }, message: {
                Text(viewModel.error?.localizedDescription ?? "")
            })
        }
        .task {
            await viewModel.setup(authService: authService)
        }
        .onChange(of: selectedDate) { newDate in
            Task {
                await viewModel.loadDataForDate(newDate)
            }
        }
    }
}

// MARK: - Calendar Wrapper (UIKit Integration)

struct CalendarWrapper: UIViewRepresentable {
    @Binding var selectedDate: Date
    
    func makeUIView(context: Context) -> UICalendarView {
        let calendarView = UICalendarView()
        calendarView.calendar = Calendar.current
        calendarView.locale = Locale.current
        calendarView.fontDesign = .rounded
        calendarView.delegate = context.coordinator
        
        // Set up date selection
        let dateSelection = UICalendarSelectionSingleDate(delegate: context.coordinator)
        calendarView.selectionBehavior = dateSelection
        
        return calendarView
    }
    
    func updateUIView(_ uiView: UICalendarView, context: Context) {
        // Update if needed
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(selectedDate: $selectedDate)
    }
    
    class Coordinator: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate {
        @Binding var selectedDate: Date
        
        init(selectedDate: Binding<Date>) {
            _selectedDate = selectedDate
        }
        
        func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
            if let dateComponents = dateComponents,
               let date = Calendar.current.date(from: dateComponents) {
                selectedDate = date
            }
        }
        
        func dateSelection(_ selection: UICalendarSelectionSingleDate, canSelectDate dateComponents: DateComponents?) -> Bool {
            return true
        }
    }
}

// MARK: - Preview

struct CalendarView_Previews: PreviewProvider {
    static var previews: some View {
        CalendarView()
            .environmentObject(AuthService.shared)
    }
}

