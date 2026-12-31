//
//  AdaptiveLayout.swift
//  March16
//

import SwiftUI

extension EnvironmentValues {
    /// The edge where iPhone Duo reserves a column for the status bar and controls,
    /// or nil when the bars run horizontally as on every other device.
    var sideBarEdge: HorizontalEdge? {
        if #available(iOS 27.1, *) {
            return toolbarVerticalEdge
        }
        return nil
    }

    /// True when the calendar can sit next to the verse: iPhone Duo opened in landscape.
    /// Opened in portrait it has no side column, and the panes would be too short.
    var fitsCalendarPane: Bool {
        sideBarEdge != nil && horizontalSizeClass == .regular
    }
}

extension GeometryProxy {
    /// The strip to keep clear while iPhone Duo is partially folded, or nil when it lies flat.
    var foldFrame: CGRect? {
        guard #available(iOS 27.1, *),
              let fold = reservedRegions(kind: .division).first(where: \.isActive) else { return nil }
        return CGRect(
            x: fold.frame.minX - fold.margins.leading,
            y: fold.frame.minY,
            width: fold.frame.width + fold.margins.leading + fold.margins.trailing,
            height: fold.frame.height
        )
    }
}
