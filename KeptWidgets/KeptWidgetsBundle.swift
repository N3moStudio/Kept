//
//  KeptWidgetsBundle.swift
//  KeptWidgets
//
//  Created by Sébastien Castiel on 18/04/2026.
//

import SwiftUI
import WidgetKit
import KeptCore

@main
struct KeptWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayGridSmallWidget()
        TodayProgressMediumWidget()
        WeeklyGridLargeWidget()
        LockRectangularWidget()
        LockCircularWidget()
        LockInlineWidget()
        LockDayProgressWidget()
    }
}
