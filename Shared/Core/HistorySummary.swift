//
//  HistorySummary.swift
//  MedTrackerCore
//
//  Created by Denis Rakitin on 2026-12-27.
//


import Foundation

enum HistorySummary {
    private struct Key: Hashable {
        let medicationID: UUID
        let day: String
    }

    static func summarize(
        _ occurrences: [DoseOccurrence]
    ) -> [MedicationDaySummary] {
        let groups = Dictionary(grouping: occurrences) { occurrence in
            Key(
                medicationID: occurrence.medicationID,
                day: occurrence.day
            )
        }

        return groups.map { key, doses in
            var summary = MedicationDaySummary(
                medicationID: key.medicationID,
                day: key.day
            )

            for dose in doses {
                switch dose.outcome {
                case .taken:
                    summary.takenCount += 1
                case .skipped:
                    summary.skippedCount += 1
                case .missed:
                    summary.missedCount += 1
                case nil:
                    summary.pendingCount += 1
                }
            }

            return summary
        }
    }

    static func lastSevenDays(
        now: Date,
        calendar: Calendar = .current
    ) throws -> [Date] {

        let today = calendar.startOfDay(for: now)
        var dates = [Date]()

        for offset in -6...0  {
            guard let date = calendar.date(
                byAdding: .day,
                value: offset,
                to: today
            ) else {
                throw CalendarError.invalidDate
            }

            dates.append(calendar.startOfDay(for: date))
        }
        return dates
    }

    static func positions(
        for medicationID: UUID,
        occurrences: [DoseOccurrence],
        now: Date,
        calendar: Calendar = .current
    ) throws -> [MedicationDayPosition] {

        let dates = try lastSevenDays(now: now, calendar: calendar)
        let summaries = summarize(occurrences)

        return dates.map {
            let dayKey = DoseEngine.dayKey($0, calendar: calendar)

            let summary = summaries.first { summary in
                summary.medicationID == medicationID && summary.day == dayKey
            }

            return MedicationDayPosition(
                date: $0,
                summary: summary
            )
        }
    }
}


enum CalendarError: Error {
    case invalidDate
}
