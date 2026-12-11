//
//  File.swift
//  
//
//  Created by Miguel de Icaza on 4/29/20.
//

import Foundation
import XCTest

@testable import SwiftTerm

final class SelectionTests: XCTestCase, TerminalDelegate {
    func send(source: Terminal, data: ArraySlice<UInt8>) {
        print ("here")
    }
    
    func testDoesNotCrashWhenSelectingWordOrExpressionOutsideColumnRange ()
    {
        let terminal = Terminal(delegate: self, options: TerminalOptions (cols: 10, rows: 10))
        let selection = SelectionService(terminal: terminal)
        terminal.feed (text: "1234567890")
        
        // depending on the size of terminal view, there might be a space near the margin where the user
        // clicks which might result in a col or row outside the bounds of terminal,
        selection.selectWordOrExpression(at: Position(col: -1, row: 0), in: terminal.buffer)
        selection.selectWordOrExpression(at: Position(col: 11, row: 0), in: terminal.buffer)
    }
    
    func testDoesNotCrashWhenSelectingWordOrExpressionOutsideRowRange ()
    {
        let terminal = Terminal(delegate: self, options: TerminalOptions (cols: 10, rows: 10))
        let selection = SelectionService(terminal: terminal)
        terminal.feed (text: "1234567890")

        // depending on the size of terminal view, there might be a space near the margin where the user
        // clicks which might result in a col or row outside the bounds of terminal,
        selection.selectWordOrExpression(at: Position (col: 0, row: -1), in: terminal.buffer)

    }

    func testSelectedTextForwardAndBackward ()
    {
        let terminal = Terminal(delegate: self, options: TerminalOptions (cols: 20, rows: 5))
        let selection = SelectionService(terminal: terminal)
        terminal.feed (text: "hello world")

        // Dragging left to right
        selection.startSelection(row: 0, col: 0)
        selection.dragExtend(row: 0, col: 5)
        XCTAssertEqual(selection.getSelectedText(), "hello")

        // Dragging right to left
        selection.startSelection(row: 0, col: 11)
        selection.dragExtend(row: 0, col: 6)
        XCTAssertEqual(selection.getSelectedText(), "world")
    }

#if os(macOS)
    // Test only on macOS due to differences in how frames are handled on mac and iOS
    func testMouseHitCorrectWhenScrolled()
    {
        let view = TerminalView(frame: CGRect(origin: .zero, size: .init(width: 10, height: 10)))

        for _ in 0..<100 {
            view.terminal.feed (text: "12345")
        }

        // Scroll all the way down, check the bottom-left corner
        view.scrollTo(row: 100)
        XCTAssertEqual(view.calculateMouseHit(at: CGPoint(x: 0, y: 0)).grid.row, 100)

        // Scroll all the way back up, check the top-left corner
        view.scrollTo(row: 1)
        XCTAssertEqual(view.calculateMouseHit(at: CGPoint(x: 0, y: 10)).grid.row, 1)
    }

    // Dragging in a terminal that has scrolled must select the lines under the
    // pointer: the hit row already includes yDisp, so adding it again selected
    // lines far below the pointer (off screen) and copying gave nothing.
    func testDragSelectsUnderPointerWhenScrolled()
    {
        let view = TerminalView(frame: CGRect(origin: .zero, size: .init(width: 400, height: 200)))
        let cell = view.cellDimension!
        for i in 0..<60 {
            view.terminal.feed (text: "line\(i)\r\n")
        }
        XCTAssertGreaterThan(view.terminal.buffer.yDisp, 0)

        func event(_ type: NSEvent.EventType, row: Int, col: Int) -> NSEvent {
            let point = CGPoint(x: (CGFloat(col) + 0.5) * cell.width,
                                y: view.frame.height - (CGFloat(row) + 0.5) * cell.height)
            return NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                                      windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        // Drag across the first word of the top visible row
        let topLine = view.terminal.buffer.yDisp
        let expected = view.terminal.getText(start: Position(col: 0, row: topLine), end: Position(col: 4, row: topLine))
        XCTAssertEqual(expected, "line")
        view.mouseDown(with: event(.leftMouseDown, row: 0, col: 0))
        view.mouseDragged(with: event(.leftMouseDragged, row: 0, col: 0))
        view.mouseDragged(with: event(.leftMouseDragged, row: 0, col: 4))
        view.mouseUp(with: event(.leftMouseUp, row: 0, col: 4))
        XCTAssertEqual(view.selection.start.row, topLine)
        XCTAssertEqual(view.selection.getSelectedText(), expected)
    }
#endif
}
