import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @State private var showingCreateRoutine = false
    @State private var showingAIAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Header
                    HStack {
                        Text("Trainr")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Spacer()
                    }
                    .padding(.horizontal)
                    
                    // Quick Actions
                    HStack(spacing: 15) {
                        NavigationLink(destination: RoutineListView(viewModel: viewModel, filter: .sample)) {
                            QuickActionButton(title: "Sample Programs", icon: "list.bullet.clipboard", color: .orange)
                        }
                        
                        Button(action: { showingCreateRoutine = true }) {
                            QuickActionButton(title: "New Program", icon: "plus", color: .blue)
                        }
                    }
                    .padding(.horizontal)
                    
                    // My Routines (Programs) Section
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text("My Programs")
                                .font(.title2)
                                .fontWeight(.bold)
                            Spacer()
                            NavigationLink(destination: RoutineListView(viewModel: viewModel, filter: .custom)) {
                                Text("Manage")
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                            }
                        }
                        
                        let customRoutines = viewModel.routines.filter { $0.isCustom }
                        
                        if customRoutines.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "figure.strengthtraining.traditional")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("No programs created.")
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(20)
                        } else {
                            // Inline list of programs
                            ForEach(customRoutines) { routine in
                                DisclosureGroup(
                                    content: {
                                        if routine.days.isEmpty {
                                            Text("No days added yet.")
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        } else {
                                            ForEach(routine.days) { day in
                                                NavigationLink(destination: RoutineDetailView(viewModel: viewModel, routine: routine, day: day)) {
                                                    HStack {
                                                        Text(day.name)
                                                        Spacer()
                                                        Image(systemName: "chevron.right")
                                                            .font(.caption)
                                                            .foregroundColor(.gray)
                                                    }
                                                    .padding(.vertical, 5)
                                                    .padding(.leading)
                                                }
                                            }
                                        }
                                    },
                                    label: {
                                        HStack {
                                            VStack(alignment: .leading) {
                                                Text(routine.name)
                                                    .font(.headline)
                                                    .foregroundColor(.primary)
                                                if !routine.description.isEmpty {
                                                    Text(routine.description)
                                                        .font(.caption)
                                                        .foregroundColor(.gray)
                                                        .lineLimit(1)
                                                }
                                            }
                                            Spacer()
                                        }
                                    }
                                )
                                .padding()
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(15)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // AI Section
                    Button(action: {
                        showingAIAlert = true
                    }) {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("Personalized Plan")
                            Spacer()
                            Text("PRO")
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(5)
                                .background(Color.yellow)
                                .foregroundColor(.black)
                                .cornerRadius(5)
                        }
                        .padding()
                        .background(LinearGradient(gradient: Gradient(colors: [Color.purple, Color.blue]), startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .cornerRadius(20)
                    }
                    .padding(.horizontal)
                    .alert(isPresented: $showingAIAlert) {
                        Alert(title: Text("Coming Soon"), message: Text("AI Personalized Plans are coming in a future update!"), dismissButton: .default(Text("OK")))
                    }
                }
                .padding(.vertical)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingCreateRoutine) {
                NewRoutineView(viewModel: viewModel, isPresented: $showingCreateRoutine)
            }
        }
    }
}

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack {
            Image(systemName: icon)
                .font(.title2)
                .padding(10)
                .background(color.opacity(0.2))
                .clipShape(Circle())
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(20)
        .foregroundColor(color)
    }
}
