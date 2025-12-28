import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TrainrViewModel()
    @State private var isActive = false
    @State private var opacity = 0.5
    @State private var size = 0.8
    @State private var showOnboarding = false
    
    var body: some View {
        if isActive {
            if showOnboarding {
                OnboardingView(viewModel: viewModel, isPresented: $showOnboarding)
            } else {
                TabView {
                    HomeView(viewModel: viewModel)
                        .tabItem {
                            Label("Home", systemImage: "house.fill")
                        }
                    
                    StatsView(viewModel: viewModel)
                        .tabItem {
                            Label("Stats", systemImage: "chart.xyaxis.line")
                        }
                    
                    TimerView()
                        .tabItem {
                            Label("Timer", systemImage: "timer")
                        }
                    
                    SettingsView(viewModel: viewModel)
                        .tabItem {
                            Label("Settings", systemImage: "gearshape.fill")
                        }
                }
                .accentColor(.blue)
                .preferredColorScheme(.dark)
            }
        } else {
            ZStack {
                Color.black.edgesIgnoringSafeArea(.all)
                
                VStack {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    Text("Trainr")
                        .font(.custom("AvenirNext-Bold", size: 40))
                        .foregroundColor(.white)
                }
                .scaleEffect(size)
                .opacity(opacity)
                .onAppear {
                    withAnimation(.easeIn(duration: 1.2)) {
                        self.size = 1.0
                        self.opacity = 1.0
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation {
                        self.isActive = true
                        if !viewModel.userProfile.hasOnboarded {
                            self.showOnboarding = true
                        }
                    }
                }
            }
        }
    }
}

struct OnboardingView: View {
    @ObservedObject var viewModel: TrainrViewModel
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(spacing: 40) {
            Text("Welcome to Trainr")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Choose your preferred unit system")
                .font(.headline)
            
            HStack(spacing: 20) {
                Button(action: {
                    viewModel.setUnitSystem(.metric)
                    viewModel.completeOnboarding()
                    isPresented = false
                }) {
                    VStack {
                        Text("Metric")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("kg / cm")
                            .font(.caption)
                    }
                    .frame(width: 120, height: 120)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.blue, lineWidth: 2)
                    )
                }
                
                Button(action: {
                    viewModel.setUnitSystem(.imperial)
                    viewModel.completeOnboarding()
                    isPresented = false
                }) {
                    VStack {
                        Text("Imperial")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("lbs / in")
                            .font(.caption)
                    }
                    .frame(width: 120, height: 120)
                    .background(Color.orange.opacity(0.2))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.orange, lineWidth: 2)
                    )
                }
            }
        }
        .padding()
    }
}
