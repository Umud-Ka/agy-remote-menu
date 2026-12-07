import Cocoa

enum CowIconState: Equatable {
    case running
    case stopped
    case busy
}

enum CowIconRenderer {
    private static let iconSize = NSSize(width: 22, height: 18)

    private static let cachedRunningImage = renderMenuBarImage(state: .running)
    private static let cachedStoppedImage = renderMenuBarImage(state: .stopped)
    private static let cachedBusyImage = renderMenuBarImage(state: .busy)

    /// Returns a cached native macOS menu bar template image (`isTemplate = true`).
    /// - `.running`: full-opacity black (white on dark menu bar) with wide surprised eyes.
    /// - `.stopped`: pale gray (`alpha = 0.36`) with closed sleeping eyes.
    /// - `.busy`: mid-opacity (`alpha = 0.65`) transitional look.
    static func makeMenuBarImage(state: CowIconState) -> NSImage {
        switch state {
        case .running: return cachedRunningImage
        case .stopped: return cachedStoppedImage
        case .busy:    return cachedBusyImage
        }
    }

    private static func renderMenuBarImage(state: CowIconState) -> NSImage {
        let image = NSImage(size: iconSize, flipped: true) { _ in
            drawCow(state: state)
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func drawCow(state: CowIconState) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        let alpha: CGFloat
        switch state {
        case .running: alpha = 1.0
        case .stopped: alpha = 0.36
        case .busy:    alpha = 0.65
        }

        ctx.saveGState()
        // Transparency layer keeps knockouts (eyes, snout) crisp while applying uniform alpha.
        ctx.setAlpha(alpha)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        NSColor.black.setFill()
        NSColor.black.setStroke()

        // 1. Curved cow horns
        drawHorn(left: true).fill()
        drawHorn(left: false).fill()

        // 2. Floppy cow ears
        drawEar(left: true).fill()
        drawEar(left: false).fill()

        // 3. Main head + broad snout silhouette
        let headPath = NSBezierPath()
        headPath.move(to: NSPoint(x: 6.4, y: 4.3))
        headPath.curve(
            to: NSPoint(x: 15.6, y: 4.3),
            controlPoint1: NSPoint(x: 8.6, y: 3.1),
            controlPoint2: NSPoint(x: 13.4, y: 3.1)
        )
        headPath.curve(
            to: NSPoint(x: 16.5, y: 10.6),
            controlPoint1: NSPoint(x: 16.7, y: 5.7),
            controlPoint2: NSPoint(x: 16.6, y: 8.4)
        )
        headPath.curve(
            to: NSPoint(x: 15.3, y: 16.9),
            controlPoint1: NSPoint(x: 17.9, y: 12.6),
            controlPoint2: NSPoint(x: 17.4, y: 16.4)
        )
        headPath.curve(
            to: NSPoint(x: 6.7, y: 16.9),
            controlPoint1: NSPoint(x: 13.4, y: 17.4),
            controlPoint2: NSPoint(x: 8.6, y: 17.4)
        )
        headPath.curve(
            to: NSPoint(x: 5.5, y: 10.6),
            controlPoint1: NSPoint(x: 4.6, y: 16.4),
            controlPoint2: NSPoint(x: 4.1, y: 12.6)
        )
        headPath.curve(
            to: NSPoint(x: 6.4, y: 4.3),
            controlPoint1: NSPoint(x: 5.4, y: 8.4),
            controlPoint2: NSPoint(x: 5.3, y: 5.7)
        )
        headPath.close()
        headPath.fill()

        // 4. Cut out snout pill and eyes
        ctx.saveGState()
        ctx.setBlendMode(.clear)

        NSBezierPath(
            roundedRect: NSRect(x: 5.8, y: 11.4, width: 10.4, height: 4.5),
            xRadius: 2.25,
            yRadius: 2.25
        ).fill()

        switch state {
        case .running:
            NSBezierPath(ovalIn: NSRect(x: 6.45, y: 5.65, width: 3.9, height: 3.9)).fill()
            NSBezierPath(ovalIn: NSRect(x: 11.65, y: 5.65, width: 3.9, height: 3.9)).fill()

        case .stopped:
            for centerX in [8.4, 13.6] {
                let lid = NSBezierPath()
                lid.lineWidth = 1.05
                lid.lineCapStyle = .round
                lid.move(to: NSPoint(x: centerX - 1.65, y: 7.55))
                lid.curve(
                    to: NSPoint(x: centerX + 1.65, y: 7.55),
                    controlPoint1: NSPoint(x: centerX - 0.8, y: 8.85),
                    controlPoint2: NSPoint(x: centerX + 0.8, y: 8.85)
                )
                lid.stroke()
            }

        case .busy:
            for centerX in [8.4, 13.6] {
                NSBezierPath(
                    roundedRect: NSRect(x: centerX - 1.6, y: 6.8, width: 3.2, height: 1.7),
                    xRadius: 0.85,
                    yRadius: 0.85
                ).fill()
            }
        }
        ctx.restoreGState()

        // 5. Foreground details inside cutouts (pupils, nostrils, surprised mouth)
        NSColor.black.setFill()

        if state == .running {
            NSBezierPath(ovalIn: NSRect(x: 7.65, y: 6.85, width: 1.5, height: 1.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: 12.85, y: 6.85, width: 1.5, height: 1.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: 10.35, y: 14.35, width: 1.3, height: 1.15)).fill()
        }

        NSBezierPath(ovalIn: NSRect(x: 7.6, y: 12.65, width: 1.55, height: 1.95)).fill()
        NSBezierPath(ovalIn: NSRect(x: 12.85, y: 12.65, width: 1.55, height: 1.95)).fill()

        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    private static func drawHorn(left: Bool) -> NSBezierPath {
        func px(_ x: CGFloat) -> CGFloat { left ? x : 22.0 - x }
        let path = NSBezierPath()
        path.move(to: NSPoint(x: px(6.5), y: 4.8))
        path.curve(
            to: NSPoint(x: px(4.5), y: 0.8),
            controlPoint1: NSPoint(x: px(3.5), y: 4.3),
            controlPoint2: NSPoint(x: px(2.7), y: 2.0)
        )
        path.curve(
            to: NSPoint(x: px(5.4), y: 1.15),
            controlPoint1: NSPoint(x: px(4.85), y: 0.55),
            controlPoint2: NSPoint(x: px(5.25), y: 0.8)
        )
        path.curve(
            to: NSPoint(x: px(8.4), y: 3.7),
            controlPoint1: NSPoint(x: px(5.4), y: 2.35),
            controlPoint2: NSPoint(x: px(6.7), y: 3.3)
        )
        path.close()
        return path
    }

    private static func drawEar(left: Bool) -> NSBezierPath {
        func px(_ x: CGFloat) -> CGFloat { left ? x : 22.0 - x }
        let path = NSBezierPath()
        path.move(to: NSPoint(x: px(6.1), y: 5.5))
        path.curve(
            to: NSPoint(x: px(0.9), y: 6.4),
            controlPoint1: NSPoint(x: px(3.8), y: 4.9),
            controlPoint2: NSPoint(x: px(1.6), y: 5.3)
        )
        path.curve(
            to: NSPoint(x: px(1.4), y: 7.7),
            controlPoint1: NSPoint(x: px(0.55), y: 6.95),
            controlPoint2: NSPoint(x: px(0.8), y: 7.5)
        )
        path.curve(
            to: NSPoint(x: px(5.8), y: 8.2),
            controlPoint1: NSPoint(x: px(2.9), y: 8.25),
            controlPoint2: NSPoint(x: px(4.5), y: 8.4)
        )
        path.close()
        return path
    }
}
