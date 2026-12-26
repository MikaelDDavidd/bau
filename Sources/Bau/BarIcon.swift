import AppKit

/// O ícone na barra: pilha de fotos parado, anel com seta enviando. Monocromático, para seguir a barra clara ou escura.
struct BarIcon: Equatable {
    private static let steps = 24
    private enum Shape: Equatable { case symbol(String), ring(Int) }

    private let shape: Shape
    let label: String

    init(_ state: Engine.State) {
        label = StatusText(state).title
        shape = switch state {
        case .sending(let progress): .ring(Int(progress.overall * Double(Self.steps)))
        case .scanning: .ring(0)
        case .waiting(.key), .waiting(.photosDenied), .waiting(.someFailed), .needsLogin: .symbol("exclamationmark.triangle")
        case .paused, .waiting: .symbol("pause.rectangle")
        case .ready, .saved: .symbol("photo.stack")
        }
    }

    func image() -> NSImage? {
        switch shape {
        case .symbol(let name): NSImage(systemSymbolName: name, accessibilityDescription: label)
        case .ring(let step): Self.ring(Double(step) / Double(Self.steps))
        }
    }

    private static func ring(_ fraction: Double) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: 7, startAngle: 0, endAngle: 360)
            track.lineWidth = 1.8
            NSColor.black.withAlphaComponent(0.3).setStroke()
            track.stroke()
            let done = NSBezierPath()
            done.appendArc(withCenter: center, radius: 7, startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
            done.lineWidth = 1.8
            done.lineCapStyle = .round
            NSColor.black.setStroke()
            if fraction > 0 { done.stroke() }
            let arrow = NSBezierPath()
            arrow.move(to: NSPoint(x: 9, y: 5.8))
            arrow.line(to: NSPoint(x: 9, y: 12))
            arrow.move(to: NSPoint(x: 6.5, y: 9.6))
            arrow.line(to: NSPoint(x: 9, y: 12.1))
            arrow.line(to: NSPoint(x: 11.5, y: 9.6))
            arrow.lineWidth = 1.5
            arrow.lineCapStyle = .round
            arrow.lineJoinStyle = .round
            arrow.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
