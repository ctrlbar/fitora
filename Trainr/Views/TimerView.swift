import SwiftUI
import UserNotifications

struct TimerView: View {
    @State private var timeRemaining = 0
    @State private var timerActive = false
    @State private var timer: Timer?
    @State private var customTimeInput = ""
    
    @State private var showingCompletionAlert = false
    
    let presets = [30, 60, 90, 120, 180]
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Rest Timer")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            ZStack {
                Circle()
                    .stroke(lineWidth: 20)
                    .opacity(0.3)
                    .foregroundColor(.blue)
                
                Circle()
                    .trim(from: 0.0, to: CGFloat(min(Double(timeRemaining) / 60.0, 1.0)))
                    .stroke(style: StrokeStyle(lineWidth: 20, lineCap: .round, lineJoin: .round))
                    .foregroundColor(.blue)
                    .rotationEffect(Angle(degrees: 270.0))
                    .animation(.linear, value: timeRemaining)
                
                Text(formatTime(timeRemaining))
                    .font(.system(size: 60, weight: .bold, design: .rounded))
            }
            .frame(width: 250, height: 250)
            .padding()
            
            // Presets
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    ForEach(presets, id: \.self) { seconds in
                        Button(action: {
                            startTimer(seconds: seconds)
                        }) {
                            Text("\(seconds)s")
                                .fontWeight(.semibold)
                                .frame(minWidth: 50)
                                .padding()
                                .background(Color.blue.opacity(0.2))
                                .foregroundColor(.blue)
                                .cornerRadius(15)
                        }
                    }
                }
                .padding(.horizontal)
            }
            
            // Custom Input
            HStack {
                TextField("Custom (sec)", text: $customTimeInput)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 100)
                
                Button("Start") {
                    if let seconds = Int(customTimeInput), seconds > 0 {
                        startTimer(seconds: seconds)
                        customTimeInput = ""
                        hideKeyboard()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            Button(action: {
                stopTimer()
            }) {
                Text("Stop")
                    .font(.title2)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(20)
            }
            .padding(.horizontal)
            .opacity(timerActive ? 1 : 0)
        }
        .padding()
        .onTapGesture {
            hideKeyboard()
        }
        .onAppear {
            requestNotificationPermission()
        }
        .alert(isPresented: $showingCompletionAlert) {
            Alert(
                title: Text("Timer Finished"),
                message: Text("Your rest time is over!"),
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    func startTimer(seconds: Int) {
        stopTimer()
        timeRemaining = seconds
        timerActive = true
        
        scheduleNotification(seconds: seconds)
        
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                stopTimer()
                showingCompletionAlert = true
            }
        }
    }
    
    func stopTimer() {
        timer?.invalidate()
        timer = nil
        timerActive = false
        timeRemaining = 0
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    func formatTime(_ totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            }
        }
    }
    
    func scheduleNotification(seconds: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Rest Timer Finished"
        content.body = "Your rest time is over! Get back to it."
        content.sound = UNNotificationSound.default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "TimerFinished", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling notification: \(error)")
            }
        }
    }
}
