//
//  HistorySummaryTests.swift
//  MedTrackerCore
//
//  Created by Denis Rakitin on 2026-12-27.
//


import Foundation
import Testing
@testable import MedTrackerCore

struct HistorySummaryTests {
    private func makeOccurrence(
        medicationID: UUID,
        day: String,
        hour: Int,
        outcome: DoseOutcome?,
        name: String = "Example"
    ) throws -> DoseOccurrence {
        let hourText = String(format: "%02d", hour)
        let scheduledAt = try #require(
            ISO8601DateFormatter().date(
                from: "\(day)T\(hourText):00:00Z"
            )
        )
        let time = DailyTime(hour: hour, minute: 0)

        return DoseOccurrence(
            id: "\(medicationID.uuidString)|\(day)|\(time.id)",
            medicationID: medicationID,
            medicationName: name,
            dose: "One tablet",
            day: day,
            time: time,
            scheduledAt: scheduledAt,
            outcome: outcome,
            reportedAt: nil
        )
    }

    @Test
    func mixedOutcomesProduceOneSummary() throws {
        let medicationID = UUID()
        let day = "2026-10-12"

        let occurrences = [
            try makeOccurrence(
                medicationID: medicationID, day: day,
                hour: 8, outcome: .taken
            ),
            try makeOccurrence(
                medicationID: medicationID, day: day,
                hour: 10, outcome: .taken
            ),
            try makeOccurrence(
                medicationID: medicationID, day: day,
                hour: 12, outcome: .skipped
            ),
            try makeOccurrence(
                medicationID: medicationID, day: day,
                hour: 14, outcome: .missed
            ),
            try makeOccurrence(
                medicationID: medicationID, day: day,
                hour: 18, outcome: nil
            )
        ]

        let summaries = HistorySummary.summarize(occurrences)

        #expect(summaries.count == 1)
        let summary = try #require(summaries.first)

        #expect(summary.medicationID == medicationID)
        #expect(summary.day == day)
        #expect(summary.takenCount == 2)
        #expect(summary.skippedCount == 1)
        #expect(summary.missedCount == 1)
        #expect(summary.pendingCount == 1)
        #expect(summary.scheduledCount == 5)
    }


    @Test
    func mixedOutcomesProduceTwoSummary() throws {
        let medicationIDFirst = UUID()
        let medicationIDSecond = UUID()
        let day = "2026-10-12"
        let firstOccurrence = try makeOccurrence(
            medicationID: medicationIDFirst, day: day,
            hour: 8, outcome: .taken
        )
        let secondOccurrence = try makeOccurrence(
            medicationID: medicationIDSecond, day: day,
            hour: 8, outcome: .taken
        )

        let occurrences = [
            firstOccurrence,
            secondOccurrence,
            try makeOccurrence(
                medicationID: medicationIDFirst, day: day,
                hour: 12, outcome: .skipped
            ),
            try makeOccurrence(
                medicationID: medicationIDFirst, day: day,
                hour: 14, outcome: .missed
            ),
            try makeOccurrence(
                medicationID: medicationIDSecond, day: day,
                hour: 18, outcome: nil
            )
        ]

        let summaries = HistorySummary.summarize(occurrences)

        #expect(summaries.count == 2)

        #expect(firstOccurrence.medicationName == secondOccurrence.medicationName)

        let firstSummary = try #require(summaries.first {
            $0.medicationID == medicationIDFirst && $0.day == day
        })

        let secondSummary = try #require(summaries.first {
            $0.medicationID == medicationIDSecond && $0.day == day
        })

        #expect(firstSummary.takenCount == 1)
        #expect(firstSummary.pendingCount == 0)
        #expect(firstSummary.scheduledCount == 3)
        #expect(firstSummary.skippedCount == 1)
        #expect(firstSummary.missedCount == 1)

        #expect(secondSummary.takenCount == 1)
        #expect(secondSummary.pendingCount == 1)
        #expect(secondSummary.scheduledCount == 2)
        #expect(secondSummary.skippedCount == 0)
        #expect(secondSummary.missedCount == 0)

    }
    @Test
    func sameMedicationOnDifferentDaysProducesSeparateSummaries() throws {
        let medicationID = UUID()
        let monday = "2026-10-12"
        let tuesday = "2026-10-13"

        let occurrences = [
            try makeOccurrence(
                medicationID: medicationID,
                day: monday,
                hour: 8,
                outcome: .taken
            ),
            try makeOccurrence(
                medicationID: medicationID,
                day: tuesday,
                hour: 8,
                outcome: .skipped
            )
        ]

        let summaries = HistorySummary.summarize(occurrences)

        let mondaySummary = try #require(summaries.first {
            $0.medicationID == medicationID && $0.day == monday
        })

        let tuesdaySummary = try #require(summaries.first {
            $0.medicationID == medicationID && $0.day == tuesday
        })

        #expect(summaries.count == 2)

        #expect(mondaySummary.takenCount == 1)
        #expect(mondaySummary.skippedCount == 0)
        #expect(mondaySummary.scheduledCount == 1)
        #expect(mondaySummary.isFullyTaken)

        #expect(tuesdaySummary.takenCount == 0)
        #expect(tuesdaySummary.skippedCount == 1)
        #expect(tuesdaySummary.scheduledCount == 1)
        #expect(!tuesdaySummary.isFullyTaken)
    }

    @Test
    func emptyInputProducesNoSummaries() {
        let result = HistorySummary.summarize([])
        #expect(result.isEmpty)
    }
}
