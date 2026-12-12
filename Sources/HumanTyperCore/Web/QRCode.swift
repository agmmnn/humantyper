import CoreGraphics
import CoreImage
import Foundation

/// Generates scannable terminal QR codes using macOS built-in CoreImage (`CIQRCodeGenerator`).
public enum QRCode {
    /// Returns a 2D boolean matrix (`true` = dark module) including a 1-module quiet zone.
    public static func matrix(for text: String, correctionLevel: String = "L") -> [[Bool]]? {
        guard let data = text.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else {
            return nil
        }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue(correctionLevel, forKey: "inputCorrectionLevel")

        guard let outputImage = filter.outputImage else { return nil }
        let extent = outputImage.extent.integral
        let width = Int(extent.width)
        let height = Int(extent.height)
        guard width > 0, height > 0 else { return nil }

        let context = CIContext(options: [.useSoftwareRenderer: true])
        var pixels = [UInt8](repeating: 255, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        context.render(
            outputImage,
            toBitmap: &pixels,
            rowBytes: width,
            bounds: extent,
            format: .L8,
            colorSpace: colorSpace
        )

        var grid: [[Bool]] = []
        grid.reserveCapacity(height + 2)
        let quietRow = Array(repeating: false, count: width + 2)
        grid.append(quietRow)
        for y in 0..<height {
            var row = [Bool]()
            row.reserveCapacity(width + 2)
            row.append(false)
            for x in 0..<width {
                row.append(pixels[y * width + x] < 128)
            }
            row.append(false)
            grid.append(row)
        }
        grid.append(quietRow)
        return grid
    }

    /// Renders a compact, scannable QR code using Unicode half-blocks (`▀`, `▄`, `█`, ` `)
    /// with inverted polarity suited for dark terminals (white quiet zone, dark modules).
    public static func renderTerminal(for text: String) -> String? {
        guard let grid = matrix(for: text) else { return nil }
        let rows = grid.count
        let cols = grid[0].count
        var lines: [String] = []

        var y = 0
        while y < rows {
            var line = ""
            line.reserveCapacity(cols)
            for x in 0..<cols {
                // Dark terminal inversion: light module = filled block, dark module = empty space
                let topLight = !grid[y][x]
                let botLight = (y + 1 < rows) ? !grid[y + 1][x] : true
                switch (topLight, botLight) {
                case (true, true): line.append("█")
                case (true, false): line.append("▀")
                case (false, true): line.append("▄")
                case (false, false): line.append(" ")
                }
            }
            lines.append("  " + line)
            y += 2
        }
        return lines.joined(separator: "\n")
    }
}
