//
//  StatusBarController.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import AppKit
import SwiftUI

private enum StatusPopoverLayout {
    static let calculatorWidth: CGFloat = 360
    static let calculatorHeight: CGFloat = 580
}

@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let viewModel = CalculatorViewModel()
    private lazy var hostingController = NSHostingController(rootView: makeCalculatorView())
    private var configureStatusItemAttempts = 0
    private let templateIcon = StatusBarController.makeCalculatorStatusIcon(
        strokeColor: NSColor.black,
        isTemplate: true
    )

    private static let maxConfigureStatusItemAttempts = 5

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        popover = NSPopover()

        super.init()

        configureStatusItem()
        configurePopover()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            closePopover(sender)
            return
        }

        viewModel.refreshPasteboardAvailability()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func closePopover(_ sender: Any?) {
        popover.performClose(sender)
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            guard configureStatusItemAttempts < Self.maxConfigureStatusItemAttempts else {
                return
            }

            configureStatusItemAttempts += 1
            DispatchQueue.main.async { [weak self] in
                self?.configureStatusItem()
            }
            return
        }

        configureStatusItemAttempts = 0
        button.imageScaling = .scaleProportionallyDown
        button.imagePosition = .imageOnly
        button.action = #selector(togglePopover(_:))
        button.target = self
        button.image = templateIcon
        if button.image == nil {
            button.image = NSImage(
                systemSymbolName: "plus.forwardslash.minus",
                accessibilityDescription: "MenuCalc"
            )
            button.image?.isTemplate = true
        }
    }

    private func configurePopover() {
        popover.contentSize = NSSize(
            width: StatusPopoverLayout.calculatorWidth,
            height: StatusPopoverLayout.calculatorHeight
        )
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = hostingController

        hostingController.view.wantsLayer = true
        hostingController.view.layer?.backgroundColor = NSColor.clear.cgColor
    }

    private func makeCalculatorView() -> CalculatorView {
        CalculatorView(
            viewModel: viewModel,
            onClose: { [weak self] in
                self?.closePopover(nil)
            }
        )
    }

    func popoverWillShow(_ notification: Notification) {
        statusItem.button?.highlight(true)
    }

    func popoverDidClose(_ notification: Notification) {
        statusItem.button?.highlight(false)
    }

    private static func makeCalculatorStatusIcon(strokeColor: NSColor, isTemplate: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { bounds in
            guard let context = NSGraphicsContext.current?.cgContext else {
                return false
            }

            context.saveGState()
            let canvas: CGFloat = 16
            let glyphScale: CGFloat = 0.88
            let scale = min(bounds.width / canvas, bounds.height / canvas) * glyphScale
            let offsetX = (bounds.width - (canvas * scale)) / 2
            let offsetY = (bounds.height - (canvas * scale)) / 2

            context.translateBy(x: offsetX, y: offsetY)
            context.scaleBy(x: scale, y: scale)
            // SVG coordinates use top-left origin; flip to AppKit drawing coordinates.
            context.translateBy(x: 0, y: canvas)
            context.scaleBy(x: 1, y: -1)

            strokeColor.setFill()

            func fillRoundedRect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, radius: CGFloat) {
                let path = NSBezierPath(
                    roundedRect: NSRect(x: x, y: y, width: width, height: height),
                    xRadius: radius,
                    yRadius: radius
                )
                path.fill()
            }

            let framePath = NSBezierPath()
            framePath.appendRoundedRect(NSRect(x: 2, y: 0, width: 12, height: 16), xRadius: 2, yRadius: 2)
            framePath.appendRoundedRect(NSRect(x: 3, y: 1, width: 10, height: 14), xRadius: 1, yRadius: 1)
            framePath.windingRule = .evenOdd
            framePath.fill()

            fillRoundedRect(x: 4, y: 2, width: 8, height: 3, radius: 0.5)
            fillRoundedRect(x: 4, y: 6, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 4, y: 9, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 4, y: 12, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 7, y: 6, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 7, y: 9, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 7, y: 12, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 10, y: 6, width: 2, height: 2, radius: 0.5)
            fillRoundedRect(x: 10, y: 9, width: 2, height: 5, radius: 0.5)

            context.restoreGState()
            return true
        }
        image.isTemplate = isTemplate
        return image
    }
}
