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

    @Test(arguments: [
        (
            DateComponents(year: 2026, month: 10, day: 18, hour: 15, minute: 30),
            ["2026-10-12", "2026-10-13", "2026-10-14", "2026-10-15",
             "2026-10-16", "2026-10-17", "2026-10-18"]
        ),
        (
            DateComponents(year: 2026, month: 11, day: 3, hour: 15, minute: 30),
            ["2026-10-28", "2026-10-29", "2026-10-30", "2026-10-31",
             "2026-11-01", "2026-11-02", "2026-11-03"]
        )
    ])
    func sevenDaysSequence(components: DateComponents, expectedDays: [String]) throws {
        var calendar: Calendar = .init(identifier: .gregorian)
        calendar.timeZone = try #require(
            TimeZone(identifier: "Europe/Stockholm")
        )
        let now = try #require(calendar.date(from: components))

        let dates = try HistorySummary.lastSevenDays(now: now, calendar: calendar)

        for date in dates {
            #expect(date == calendar.startOfDay(for: date))
        }

        #expect(dates.count == 7)

        let days = dates.map { date in
            DoseEngine.dayKey(date, calendar: calendar)
        }

        #expect(days == expectedDays)
    }

    @Test
    func sevenDaysFollowTheCalendarsTimeZone() throws {
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = try #require(TimeZone(identifier: "UTC"))

        var stockholmCalendar = Calendar(identifier: .gregorian)
        stockholmCalendar.timeZone = try #require(
            TimeZone(identifier: "Europe/Stockholm")
        )

        let now = try #require(
            utcCalendar.date(
                from: DateComponents(
                    year: 2026,
                    month: 10,
                    day: 18,
                    hour: 23,
                    minute: 30
                )
            )
        )

        let utcDates = try HistorySummary.lastSevenDays(
            now: now,
            calendar: utcCalendar
        )

        let stockholmDates = try HistorySummary.lastSevenDays(
            now: now,
            calendar: stockholmCalendar
        )

        let utcDays = utcDates.map {
            DoseEngine.dayKey($0, calendar: utcCalendar)
        }

        let stockholmDays = stockholmDates.map {
            DoseEngine.dayKey($0, calendar: stockholmCalendar)
        }

        for date in utcDates {
            #expect(date == utcCalendar.startOfDay(for: date))
        }

        for date in stockholmDates {
            #expect(date == stockholmCalendar.startOfDay(for: date))
        }

        #expect(utcDays == ["2026-10-12", "2026-10-13", "2026-10-14", "2026-10-15",
                            "2026-10-16", "2026-10-17", "2026-10-18"]
        )

        #expect(stockholmDays == ["2026-10-13", "2026-10-14", "2026-10-15", "2026-10-16",
                                  "2026-10-17", "2026-10-18", "2026-10-19"])
    }

    @Test
    func positionsMatchMedicationAndDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(
            TimeZone(identifier: "Europe/Stockholm")
        )

        let now = try #require(calendar.date(from: DateComponents(
            year: 2026, month: 10, day: 18, hour: 12
        )))

        let medicationA = UUID()
        let medicationB = UUID()

        let occurrences = [
            try makeOccurrence(
                medicationID: medicationA,
                day: "2026-10-12",
                hour: 8,
                outcome: .taken
            ),
            try makeOccurrence(
                medicationID: medicationA,
                day: "2026-10-14",
                hour: 8,
                outcome: .skipped
            ),
            try makeOccurrence(
                medicationID: medicationB,
                day: "2026-10-13",
                hour: 8,
                outcome: .taken
            )
        ]

        let positions = try HistorySummary.positions(
            for: medicationA,
            occurrences: occurrences,
            now: now,
            calendar: calendar
        )

        let days = positions.map {
            DoseEngine.dayKey($0.date, calendar: calendar)
        }

        #expect(days == [
            "2026-10-12", "2026-10-13", "2026-10-14", "2026-10-15",
            "2026-10-16", "2026-10-17", "2026-10-18"
        ])

        let monday = try #require(positions.first {
            DoseEngine.dayKey($0.date, calendar: calendar) == "2026-10-12"
        })

        let tuesday = try #require(positions.first {
            DoseEngine.dayKey($0.date, calendar: calendar) == "2026-10-13"
        })

        let wednesday = try #require(positions.first {
            DoseEngine.dayKey($0.date, calendar: calendar) == "2026-10-14"
        })

        let mondaySummary = try #require(monday.summary)
        let wednesdaySummary = try #require(wednesday.summary)


        #expect(mondaySummary.medicationID == medicationA)
        #expect(mondaySummary.takenCount == 1)
        #expect(mondaySummary.isFullyTaken)

        #expect(wednesdaySummary.isFullyTaken == false)
        #expect(wednesdaySummary.skippedCount == 1)

        #expect(tuesday.summary == nil)
    }
}
