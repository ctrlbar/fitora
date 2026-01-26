import Foundation

struct TutorialData {
    static let allSteps: [TutorialStep] = [
        // SECTION 1: Introduction (Home tab)
        TutorialStep(
            id: "intro_welcome",
            section: .introduction,
            title: "Welcome to Fitora!",
            message: "Let's take a quick tour to help you get started with your fitness journey. Tap the ✕ button at any time to exit the tutorial.",
            targetViewID: "home_header",
            tooltipPosition: .bottom,
            showArrow: false
        ),

        // SECTION 2: Programs
        TutorialStep(
            id: "programs_my_programs",
            section: .programs,
            title: "Your Routines",
            message: "Your custom routine plans live here. Routines organize your training into days and exercises.",
            targetViewID: "my_programs_text",
            tooltipPosition: .top
        ),
        TutorialStep(
            id: "programs_sample",
            section: .programs,
            title: "Sample Routines",
            message: "Browse professionally designed sample routines to get started. Explore the different ones and choose one that you like.",
            targetViewID: "sample_programs_button",
            tooltipPosition: .bottom,
            showNextButton: false,
            requiresAction: true
        ),
        TutorialStep(
            id: "programs_sample_add",
            section: .programs,
            title: "Sample Routines",
            message: "Once you've decided on a routine, press the '+' button to add it to your routines.",
            targetViewID: "sample_programs_list",
            tooltipPosition: .bottom,
            showArrow: true,
            showNextButton: false
        ),
        TutorialStep(
            id: "programs_create",
            section: .programs,
            title: "Create Your Own",
            message: "After the tutorial, you'll be able to create your own custom routine using the \"New Routine\" button. For now, let's continue with the walkthrough — press 'Next'.",
            targetViewID: "new_program_button",
            tooltipPosition: .bottom
        ),
        TutorialStep(
            id: "programs_active",
            section: .programs,
            title: "Set Active Routine",
            message: "Set a routine as 'Active' for quick access. Set a routine as Active by pressing the 'Set Active' button.",
            targetViewID: "active_program_text",
            tooltipPosition: .bottom,
            showArrow: false
        ),

        // SECTION 3: Exercises (switch to Exercises tab)
        TutorialStep(
            id: "exercises_intro",
            section: .exercises,
            title: "Exercise Database",
            message: "We've switched to the Exercises tab. Here you can access hundreds of exercises with detailed instructions!",
            targetViewID: "exercise_search",
            tooltipPosition: .bottom,
            showArrow: false
        ),
        TutorialStep(
            id: "exercises_search",
            section: .exercises,
            title: "Search Exercises",
            message: "Swipe down to show the search bar. Find exercises quickly. Try searching for your favorite exercise! Press next when ready.",
            targetViewID: "exercise_search",
            tooltipPosition: .bottom,
            showArrow: false
        ),
        TutorialStep(
            id: "exercises_custom",
            section: .exercises,
            title: "Custom Exercises",
            message: "Don't see an exercise you need? Create your own custom exercises with the + button.",
            targetViewID: "create_custom_exercise_button",
            tooltipPosition: .bottom
        ),

        // SECTION 4: Routine Flow (navigate back to a routine)
        TutorialStep(
            id: "workout_intro",
            section: .workoutFlow,
            title: "Starting Workouts",
            message: "Let's start a workout. Select a routine in 'My Routines' and choose the workout of your choice.",
            targetViewID: "my_programs_text", // Pointing to user's programs
            tooltipPosition: .bottom,
            showArrow: false,
            showNextButton: false,
            requiresAction: true
        ),
        TutorialStep(
            id: "workout_find_button",
            section: .workoutFlow,
            title: "Start Routine",
            message: "Nice! Now scroll down til you see 'Start Routine' and then press on it.",
            targetViewID: "start_workout_button",
            tooltipPosition: .bottom,
            showNextButton: false,
            requiresAction: true
        ),
        TutorialStep(
            id: "workout_started",
            section: .workoutFlow,
            title: "Routine Started!",
            message: "Great! Your routine has begun. Let's explore the features.",
            targetViewID: "workout_stopwatch",
            tooltipPosition: .bottom,
            showArrow: false,
            arrowDirection: .up
        ),
        TutorialStep(
            id: "workout_timer",
            section: .workoutFlow,
            title: "Automatic Timer",
            message: "Your routine duration is tracked automatically. The timer shows your total session time.",
            targetViewID: "workout_stopwatch",
            tooltipPosition: .bottom,
            showArrow: true,
            arrowDirection: .up
        ),
        TutorialStep(
            id: "workout_rest_timer",
            section: .workoutFlow,
            title: "Rest Timer",
            message: "Use the rest timer to track breaks between sets. Choose from preset times or set your own.",
            targetViewID: "rest_timer_button",
            tooltipPosition: .bottom,
            showArrow: true,
            arrowDirection: .up
        ),
        TutorialStep(
            id: "workout_sets",
            section: .workoutFlow,
            title: "Logging Sets",
            message: "Press on an exercise. Enter the weight and reps for each set. Repeat for all exercises in a certain routine. The app tracks your progress and also calculates estimated 1 Rep Max for failure sets.",
            targetViewID: "exercise_sets",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "workout_complete",
            section: .workoutFlow,
            title: "Mark Exercises Complete",
            message: "Once done with an exercise, tap on 'Finish Exercise' or the checkbox to mark it done.",
            targetViewID: "exercise_checkbox",
            tooltipPosition: .bottom,
            showArrow: false
        ),
        TutorialStep(
            id: "workout_finish",
            section: .workoutFlow,
            title: "Finish Routine",
            message: "When you're done training, tap 'Finish Routine' to save your session and view your summary.",
            targetViewID: "finish_workout_button",
            tooltipPosition: .top,
            showNextButton: false,
            requiresAction: true
        ),

        // SECTION 5: Routine Summary
        TutorialStep(
            id: "summary_overview",
            section: .workoutSummary,
            title: "Routine Summary",
            message: "After each routine, you'll see a detailed summary with stats, exercises performed, and any personal records!",
            targetViewID: "workout_summary",
            tooltipPosition: .center,
            showArrow: false
        ),
        TutorialStep(
            id: "summary_prs",
            section: .workoutSummary,
            title: "Personal Records",
            message: "The app automatically detects when you lift heavier than before. Celebrate your PRs and track your strength gains!",
            targetViewID: "pr_section",
            tooltipPosition: .top,
            showArrow: false
        ),

        // SECTION 6: Calendar/Log (switch to Log tab)
        TutorialStep(
            id: "log_intro",
            section: .calendar,
            title: "Routine Log",
            message: "We've switched to the Log tab. Your complete routine history is here to track your consistency!",
            targetViewID: "calendar_view",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "log_calendar",
            section: .calendar,
            title: "Calendar View",
            message: "Days with routines are highlighted with a green circle. Tap any day to see what you did that day. Press Next when ready.",
            targetViewID: "calendar_view",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "log_manual",
            section: .calendar,
            title: "Manual Entry",
            message: "Forgot to track a routine? Use the + button to manually log past sessions.",
            targetViewID: "add_manual_workout_button",
            tooltipPosition: .bottom
        ),

        // SECTION 7: Settings/Stats (switch to Settings tab)
        TutorialStep(
            id: "settings_intro",
            section: .settings,
            title: "Settings & Stats",
            message: "We've switched to the Settings tab. Here you can track your body measurements and set goals!",
            targetViewID: "update_stats_section",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "settings_stats",
            section: .settings,
            title: "Update Your Stats",
            message: "Regularly update your weight, body fat, and other measurements to track your transformation over time. Try it out!",
            targetViewID: "update_stats_section",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "settings_weight_graph",
            section: .settings,
            title: "Weight Progression",
            message: "Visualize your weight changes with interactive graphs. Set goals and watch your progress unfold!",
            targetViewID: "weight_graph",
            tooltipPosition: .top,
            showArrow: false
        ),
        TutorialStep(
            id: "settings_tutorial",
            section: .settings,
            title: "Replay Tutorial",
            message: "You can always replay this tutorial anytime from the App Maintenance section.",
            targetViewID: "app_maintenance_section",
            tooltipPosition: .top
        ),

        // Final step - back to home
        TutorialStep(
            id: "tutorial_complete",
            section: .settings,
            title: "You're All Set!",
            message: "That's everything you need to know! We'll take you back to the Home tab. Start building your custom routine or try a sample one. Let's get training!",
            targetViewID: "home_header",
            tooltipPosition: .center,
            showArrow: false
        )
    ]

    static func steps(for section: TutorialSection) -> [TutorialStep] {
        allSteps.filter { $0.section == section }
    }

    static func step(withID id: String) -> TutorialStep? {
        allSteps.first { $0.id == id }
    }
}
