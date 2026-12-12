import Foundation

/// Quantitative HCI keystroke-dynamics telemetry for a generated schedule.
public struct CadenceReport: Codable, Sendable {
    public let overallScore: Double
    public let rating: String
    public let dwellVarianceScore: Double
    public let flightFitScore: Double
    public let timingEntropyScore: Double
    public let correctionRatioScore: Double
    public let burstRegularityScore: Double
    public let rolloverScore: Double
    public let dwellCV: Double
    public let ikiCV: Double

    public init(
        overallScore: Double,
        rating: String,
        dwellVarianceScore: Double,
        flightFitScore: Double,
        timingEntropyScore: Double,
        correctionRatioScore: Double,
        burstRegularityScore: Double,
        rolloverScore: Double,
        dwellCV: Double,
        ikiCV: Double
    ) {
        self.overallScore = overallScore
        self.rating = rating
        self.dwellVarianceScore = dwellVarianceScore
        self.flightFitScore = flightFitScore
        self.timingEntropyScore = timingEntropyScore
        self.correctionRatioScore = correctionRatioScore
        self.burstRegularityScore = burstRegularityScore
        self.rolloverScore = rolloverScore
        self.dwellCV = dwellCV
        self.ikiCV = ikiCV
    }
}

public enum CadenceAnalyzer {
    public static func analyze(
        dwells: [Double],
        ikis: [Double],
        rolloverCount: Int,
        typoCount: Int,
        keystrokeCount: Int
    ) -> CadenceReport {
        guard keystrokeCount >= 5, !dwells.isEmpty, !ikis.isEmpty else {
            return CadenceReport(
                overallScore: 0.0,
                rating: "Insufficient Data",
                dwellVarianceScore: 0,
                flightFitScore: 0,
                timingEntropyScore: 0,
                correctionRatioScore: 0,
                burstRegularityScore: 0,
                rolloverScore: 0,
                dwellCV: 0,
                ikiCV: 0
            )
        }

        let dwellCV = coeffOfVariation(dwells)
        let ikiCV = coeffOfVariation(ikis)

        // 1. Dwell Variance: natural human CV sits around 0.16..0.32 (peak ~0.22)
        let dwellScore = bellScore(value: dwellCV, ideal: 0.22, tolerance: 0.16)

        // 2. Flight Fit: log-normal right-skewed IKI distribution (ideal CV ~0.45..0.85 + positive skew)
        let skew = skewness(ikis)
        let cvPart = bellScore(value: ikiCV, ideal: 0.62, tolerance: 0.45)
        let skewPart = skew > 0 ? min(1.0, 0.55 + min(skew, 1.5) * 0.3) : 0.25
        let flightScore = clamp01(0.65 * cvPart + 0.35 * skewPart)

        // 3. Timing Entropy: normalized Shannon entropy across 25ms IKI bins
        let entropyScore = normalizedEntropy(ikis, binWidth: 25.0)

        // 4. Correction Ratio: humans typically correct ~1.5%..6% of characters in free typing
        let corrRatio = Double(typoCount) / Double(max(keystrokeCount, 1))
        let correctionScore: Double
        if keystrokeCount < 25 {
            correctionScore = typoCount > 0 ? 0.90 : 0.65
        } else if corrRatio == 0 {
            correctionScore = 0.40
        } else {
            correctionScore = bellScore(value: corrRatio, ideal: 0.03, tolerance: 0.04)
        }

        // 5. Burst Regularity: ratio of p90/p50 IKI captures natural bursts + pauses
        let sortedIKI = ikis.sorted()
        let p50 = sortedIKI[sortedIKI.count / 2]
        let p90 = sortedIKI[min(sortedIKI.count - 1, Int(Double(sortedIKI.count) * 0.90))]
        let burstRatio = p50 > 0 ? p90 / p50 : 1.0
        let burstScore = bellScore(value: burstRatio, ideal: 1.95, tolerance: 1.15)

        // 6. Rollover Score: presence of realistic overlapping keypresses (3%..45%)
        let rolloverRatio = Double(rolloverCount) / Double(max(keystrokeCount, 1))
        let rolloverScore: Double
        if rolloverRatio <= 0.0 {
            rolloverScore = 0.25
        } else if rolloverRatio < 0.03 {
            rolloverScore = 0.55 + (rolloverRatio / 0.03) * 0.30
        } else if rolloverRatio <= 0.50 {
            rolloverScore = min(1.0, 0.85 + (rolloverRatio / 0.30) * 0.15)
        } else {
            rolloverScore = max(0.45, 1.0 - (rolloverRatio - 0.50) * 1.1)
        }

        let overall = clamp01(
            dwellScore * 0.18 +
            flightScore * 0.22 +
            entropyScore * 0.20 +
            correctionScore * 0.12 +
            burstScore * 0.14 +
            rolloverScore * 0.14
        )

        let rating: String
        if overall >= 0.72 {
            rating = "Natural"
        } else if overall >= 0.52 {
            rating = "Plausible"
        } else {
            rating = "Mechanical"
        }

        func r2(_ v: Double) -> Double { (v * 100.0).rounded() / 100.0 }
        func r3(_ v: Double) -> Double { (v * 1000.0).rounded() / 1000.0 }

        return CadenceReport(
            overallScore: r2(overall),
            rating: rating,
            dwellVarianceScore: r2(dwellScore),
            flightFitScore: r2(flightScore),
            timingEntropyScore: r2(entropyScore),
            correctionRatioScore: r2(correctionScore),
            burstRegularityScore: r2(burstScore),
            rolloverScore: r2(rolloverScore),
            dwellCV: r3(dwellCV),
            ikiCV: r3(ikiCV)
        )
    }

    private static func coeffOfVariation(_ xs: [Double]) -> Double {
        guard xs.count > 1 else { return 0 }
        let mean = xs.reduce(0, +) / Double(xs.count)
        guard mean > 0 else { return 0 }
        let variance = xs.reduce(0.0) { $0 + ($1 - mean) * ($1 - mean) } / Double(xs.count - 1)
        return sqrt(variance) / mean
    }

    private static func skewness(_ xs: [Double]) -> Double {
        guard xs.count > 2 else { return 0 }
        let n = Double(xs.count)
        let mean = xs.reduce(0, +) / n
        let m2 = xs.reduce(0.0) { $0 + pow($1 - mean, 2) } / n
        let sd = sqrt(m2)
        guard sd > 1e-9 else { return 0 }
        let m3 = xs.reduce(0.0) { $0 + pow($1 - mean, 3) } / n
        return m3 / pow(sd, 3)
    }

    private static func normalizedEntropy(_ xs: [Double], binWidth: Double) -> Double {
        guard xs.count >= 4 else { return 0 }
        var counts: [Int: Int] = [:]
        for x in xs {
            let bin = min(Int(max(x, 0) / binWidth), 40)
            counts[bin, default: 0] += 1
        }
        let n = Double(xs.count)
        var h = 0.0
        for c in counts.values {
            let p = Double(c) / n
            if p > 0 { h -= p * log2(p) }
        }
        let maxH = log2(Double(min(xs.count, 16)))
        guard maxH > 0 else { return 0 }
        return clamp01(h / maxH)
    }

    private static func bellScore(value: Double, ideal: Double, tolerance: Double) -> Double {
        let diff = abs(value - ideal) / max(tolerance, 1e-6)
        return clamp01(exp(-0.65 * diff * diff))
    }

    private static func clamp01(_ v: Double) -> Double {
        min(max(v, 0.0), 1.0)
    }
}
