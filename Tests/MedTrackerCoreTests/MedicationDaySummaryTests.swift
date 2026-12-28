
//
//  MedicationDaySummaryTests.swift
//  MedTrackerCore
//
//  Created by Denis Rakitin on 2026-12-27.
//

import Foundation
import Testing
@testable import MedTrackerCore

struct MedicationDaySummaryTests {

    @Test(arguments:[
        (2, 0, 0, 0,  2, true),
        (1, 1, 0, 0,  2, false),
        (1, 0, 1, 0,  2, false),
        (1, 0, 0, 1,  2, false),
        (0, 0, 0, 0,  0, false),
        (1, 2, 3, 4, 10, false)
    ])
    func countsDetermineDotState(
        taken: Int,
        skipped: Int,
        missed: Int,
        pending: Int,
        expectedScheduled: Int,
        expectedFullyTaken: Bool
    ){
        let summary = MedicationDaySummary(
            medicationID: UUID(),
            day: "2026-10-12",
            takenCount: taken,
            skippedCount: skipped,
            missedCount: missed,
            pendingCount: pending
        )


        #expect(summary.scheduledCount == expectedScheduled)
        #expect(summary.isFullyTaken == expectedFullyTaken)
    }
}
