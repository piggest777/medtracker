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
}
