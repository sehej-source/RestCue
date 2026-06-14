//
//  PDFGenerator.swift
//  RestCue
//
//  Utility for rendering a SwiftUI view into a PDF document.
//

import SwiftUI

@MainActor
struct PDFGenerator {
    
    /// Renders the given view to a temporary PDF file and returns the file URL.
    static func render<Content: View>(view: Content, filename: String = "RestCue_Clinical_Report.pdf") -> URL? {
        // Create an ImageRenderer with the target view
        let renderer = ImageRenderer(content: view)
        
        // Ensure accurate PDF rendering sizes
        renderer.scale = 1.0
        
        let pdfURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        // Setup PDF context
        var box = CGRect(x: 0, y: 0, width: 612, height: 792) // 8.5x11
        
        guard let pdfContext = CGContext(pdfURL as CFURL, mediaBox: &box, nil) else {
            return nil
        }
        
        pdfContext.beginPDFPage(nil)
        
        // Render the SwiftUI view into the context
        renderer.render { size, context in
            // Translate the context to handle SwiftUI's coordinate system
            pdfContext.translateBy(x: 0, y: box.height)
            pdfContext.scaleBy(x: 1.0, y: -1.0)
            
            // Draw the content
            context(pdfContext)
        }
        
        pdfContext.endPDFPage()
        pdfContext.closePDF()
        
        return pdfURL
    }
}
