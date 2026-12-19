import XCTest
@testable import Fitora

/// Regression tests for issue H2: sample routines must keep the same IDs when
/// they are regenerated, so references to them (like the active routine) survive.
final class SampleRoutineTests: FitoraTestCase {

    func testSampleRoutineIDsAreStableAcrossGenerations() {
        XCTAssertEqual(ExerciseData.sampleRoutines, ExerciseData.sampleRoutines)
    }

    func testSampleIDsAreUnique() {
        var ids: [UUID] = []
        for routine in ExerciseData.sampleRoutines {
            ids.append(routine.id)
            for day in routine.days {
                ids.append(day.id)
                for exercise in day.exercises {
                    ids.append(exercise.id)
                    ids.append(contentsOf: exercise.sets.map(\.id))
                }
            }
        }
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    func testActiveSampleRoutineSurvivesRefresh() async throws {
        let viewModel = try await makeLoadedViewModel()
        let sample = try XCTUnwrap(viewModel.routines.first { !$0.isCustom })
        viewModel.setActiveRoutine(sample)

        viewModel.refreshSamplePrograms()

        XCTAssertEqual(viewModel.activeRoutine?.id, sample.id)
    }

    func testRefreshKeepsCustomRoutines() async throws {
        let viewModel = try await makeLoadedViewModel()
        viewModel.addRoutine(name: "Mine")
        let custom = try XCTUnwrap(viewModel.routines.last)

        viewModel.refreshSamplePrograms()

        XCTAssertTrue(viewModel.routines.contains(custom))
    }

    /// Installs from before this fix stored samples with random IDs. They are
    /// replaced once with the bundled samples, and a saved active routine that
    /// pointed at an old sample is moved to its replacement.
    func testLegacySamplesWithRandomIDsAreMigratedAndActiveRoutineFollows() async throws {
        var legacySamples = ExerciseData.sampleRoutines
        for index in legacySamples.indices { legacySamples[index].id = UUID() }
        let legacyActive = legacySamples[1]
        let custom = Routine(name: "Mine", days: [], isCustom: true)
        defaults.set(try JSONEncoder().encode(legacySamples + [custom]), forKey: "saved_routines")
        defaults.set(71, forKey: "sampleProgramsVersion")
        defaults.set(legacyActive.id.uuidString, forKey: "active_routine_id")

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(viewModel.routines.filter { !$0.isCustom }.map(\.id),
                       ExerciseData.sampleRoutines.map(\.id))
        XCTAssertTrue(viewModel.routines.contains(custom))
        XCTAssertEqual(viewModel.activeRoutine?.name, legacyActive.name)
        XCTAssertEqual(defaults.string(forKey: "active_routine_id"),
                       viewModel.activeRoutine?.id.uuidString,
                       "The remapped active routine must be saved too")
    }

    func testNotesOnUpToDateSamplesAreNotWipedOnLaunch() async throws {
        var samples = ExerciseData.sampleRoutines
        samples[0].days[0].exercises[0].sets[0].notes = "felt strong"
        defaults.set(try JSONEncoder().encode(samples), forKey: "saved_routines")
        defaults.set(71, forKey: "sampleProgramsVersion")

        let viewModel = try await makeLoadedViewModel()

        XCTAssertEqual(viewModel.routines.first?.days.first?.exercises.first?.sets.first?.notes,
                       "felt strong")
    }
}
