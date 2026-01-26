import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: FitoraViewModel
    @State private var showingCreateRoutine = false
    @State private var showingAIAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 30) { // Increased from 24 for a more open feel
                    // Header
                    HStack {
                        Image("AppLogo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 90)
                        Spacer()
                    }
                    .padding(.horizontal)
                    .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "home_header", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                    
                    // Quick Actions
                    HStack(spacing: 15) {
                        NavigationLink(destination: RoutineListView(viewModel: viewModel, filter: .sample)) {
                            QuickActionButton(title: "Sample Routines", icon: "list.bullet.clipboard", color: .orange)
                        }
                        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "sample_programs_button", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")

                        Button(action: { showingCreateRoutine = true }) {
                            QuickActionButton(title: "New Routine", icon: "plus", color: .blue)
                        }
                        .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "new_program_button", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                    }
                    .padding(.horizontal)
                    
                    // Active Routine
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Active Routine")
                                .font(.title3)
                                .fontWeight(.bold)
                                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "active_program_text", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                            Spacer()
                        }

                        if let active = viewModel.activeRoutine {
                            RoutineDisclosureGroup(viewModel: viewModel, routine: active)
                                .padding(.vertical, 4)
                            HStack {
                                Spacer()
                                Button(action: { viewModel.setActiveRoutine(nil) }) {
                                    Text("Remove Active")
                                        .font(.caption2)
                                        .padding(6)
                                        .background(Color.red.opacity(0.12))
                                        .cornerRadius(8)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        } else {
                            Text("No active routine selected.")
                                .foregroundColor(.secondary)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)

                    // My Routines (Programs) Section
                    VStack(alignment: .leading, spacing: 15) { // Increased from 10
                        HStack {
                            Text("My Routines")
                                .font(.title2)
                                .fontWeight(.bold)
                                .tutorialBeacon(isCurrentStep: viewModel.currentTutorialStep?.targetViewID == "my_programs_text", showArrow: viewModel.currentTutorialStep?.showArrow ?? true, stepId: viewModel.currentTutorialStep?.id ?? "")
                            Spacer()
                            NavigationLink(destination: RoutineListView(viewModel: viewModel, filter: .custom)) {
                                Text("Manage")
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                            }
                        }

                        let customRoutines = viewModel.routines.filter { $0.isCustom }

                        if customRoutines.isEmpty {
                            EmptyRoutinesView()
                        } else {
                            ForEach(customRoutines) { routine in
                                RoutineDisclosureGroup(viewModel: viewModel, routine: routine, showSetActive: true)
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

struct EmptyRoutinesView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 40))
                .foregroundColor(.gray)
                            Text("No routines created.")
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(20)
    }
}

struct RoutineDisclosureGroup: View {
    @ObservedObject var viewModel: FitoraViewModel
    let routine: Routine
    var showSetActive: Bool = false
    @State private var isExpanded = false
    
    var body: some View {
        DisclosureGroup(
            isExpanded: $isExpanded,
            content: {
                if routine.days.isEmpty {
                    Text("No days added yet.")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .padding(.vertical, 8)
                } else {
                    VStack(spacing: 2) { // Reduced from 4
                        ForEach(routine.days) { day in
                            NavigationLink(destination: RoutineDetailView(viewModel: viewModel, routineID: routine.id, dayID: day.id)) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.blue.opacity(0.05))
                                    
                                    HStack(spacing: 12) {
                                        // Day Icon
                                        ZStack {
                                            Circle()
                                                .fill(Color.blue.opacity(0.1))
                                                .frame(width: 28, height: 28)
                                            Image(systemName: "bolt.fill")
                                                .foregroundColor(.blue)
                                                .font(.system(size: 12))
                                        }
                                        
                                        Text(day.name)
                                            .font(.system(.subheadline, design: .rounded).bold())
                                            .foregroundColor(.primary)
                                        
                                        Spacer()
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            },
            label: {
                HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(routine.name)
                                .font(.system(.headline, design: .rounded).bold())
                                .foregroundColor(.primary)
                            if !routine.description.isEmpty {
                                Text(routine.description)
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    Spacer()
                    if showSetActive {
                        if viewModel.activeRoutine?.id == routine.id {
                            Text("Active")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                                .padding(6)
                                .background(Color.green.opacity(0.12))
                                .cornerRadius(8)
                        } else {
                            Button(action: {
                                viewModel.setActiveRoutine(routine)
                            }) {
                                Text("Set Active")
                                    .font(.caption2)
                                    .padding(6)
                                    .background(Color.blue.opacity(0.12))
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
        )
        .padding(.horizontal)
        .padding(.vertical, 8) // Reduced from default padding
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(15)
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
        .frame(maxWidth: .infinity, minHeight: 96)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(24)
        .foregroundColor(color)
    }
}
