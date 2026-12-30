//
//  MedicationDaySummary.swift
//  MedTrackerCore
//
//  Created by Denis Rakitin on 2026-12-27.
//


import Foundation

struct MedicationDaySummary: Equatable {
    let medicationID: UUID
    let day: String

    var takenCount = 0
    var skippedCount = 0
    var missedCount = 0
    var pendingCount = 0

    var scheduledCount: Int {
         takenCount + skippedCount + missedCount + pendingCount
    }

    var isFullyTaken: Bool {
        scheduledCount > 0 && takenCount == scheduledCount
    }
}

struct MedicationDayPosition {
    let date: Date
    let summary: MedicationDaySummary?
}
