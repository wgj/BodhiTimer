// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import Foundation

/// A clock-independent state machine. Dates are supplied by the caller and survive relaunches.
struct TimerEngine: Codable, Equatable {
    struct Stage: Codable, Equatable {
        var id = UUID()
        var seconds: Int
        var sound: String
        var isPreparation = false
    }

    struct Alarm: Equatable {
        var id: String
        var date: Date
        var sound: String
        var isPreparation: Bool
        var isFinal: Bool
    }

    private(set) var sessionID = UUID()
    private(set) var stages: [Stage] = []
    private(set) var index = 0
    private(set) var cycle = 0
    private(set) var deadline: Date?
    private(set) var pausedRemaining: TimeInterval?
    private(set) var status: TimerStatus = .stopped
    var autoRestart = false

    var currentStage: Stage? { stages.indices.contains(index) ? stages[index] : nil }
    var currentDuration: Int { currentStage?.seconds ?? 0 }
    var isActive: Bool { status == .running || status == .preparing }
    var isValid: Bool {
        guard stages.count <= 100, stages.allSatisfy({ (1...359999).contains($0.seconds) }),
              (0...1_000_000_000_000).contains(cycle), index >= 0 else { return false }
        if status == .stopped { return stages.isEmpty && deadline == nil }
        guard stages.indices.contains(index) else { return false }
        if isActive {
            guard let timestamp = deadline?.timeIntervalSince1970 else { return false }
            return timestamp.isFinite && (-62_135_596_800...253_402_300_799).contains(timestamp)
        }
        if status == .paused {
            guard let remaining = pausedRemaining else { return false }
            return remaining.isFinite && remaining > 0 && remaining <= Double(currentDuration)
        }
        return status == .finished
    }

    mutating func start(stages: [Stage], autoRestart: Bool, at now: Date) {
        clear()
        self.stages = Array(stages.filter { (1...359999).contains($0.seconds) }.prefix(100))
        guard let first = self.stages.first else { return }
        self.autoRestart = autoRestart
        deadline = now.addingTimeInterval(Double(first.seconds))
        status = first.isPreparation ? .preparing : .running
    }

    mutating func clear() { self = TimerEngine() }

    func remaining(at now: Date) -> Int {
        Int(ceil(remainingTime(at: now)))
    }

    func remainingTime(at now: Date) -> TimeInterval {
        if status == .paused { return pausedRemaining ?? 0 }
        guard isActive, let deadline else { return 0 }
        return max(0, min(Double(currentDuration), deadline.timeIntervalSince(now)))
    }

    /// Returns the most recent elapsed boundary. It never emits a burst of old alarms.
    @discardableResult
    mutating func advance(to now: Date) -> Alarm? {
        guard isActive, let initialDeadline = deadline, now >= initialDeadline else { return nil }
        var lastAlarm: Alarm?

        // Skip complete repeat cycles arithmetically, including after a long suspension.
        if autoRestart {
            let cycleDuration = Double(stages.reduce(0) { $0 + $1.seconds })
            let tailDuration = Double(stages.dropFirst(index + 1).reduce(0) { $0 + $1.seconds })
            let cycleEnd = initialDeadline.addingTimeInterval(tailDuration)
            if now >= cycleEnd, cycleDuration > 0 {
                let skipped = Int(floor(now.timeIntervalSince(cycleEnd) / cycleDuration))
                let lastEnd = cycleEnd.addingTimeInterval(Double(skipped) * cycleDuration)
                let final = stages[stages.count - 1]
                lastAlarm = alarm(index: stages.count - 1, cycle: cycle + skipped, date: lastEnd, stage: final)
                cycle += skipped + 1
                index = 0
                deadline = lastEnd.addingTimeInterval(Double(stages[0].seconds))
                status = stages[0].isPreparation ? .preparing : .running
            }
        }

        while isActive, let end = deadline, now >= end, let stage = currentStage {
            lastAlarm = alarm(index: index, cycle: cycle, date: end, stage: stage)
            if index + 1 < stages.count {
                index += 1
                deadline = end.addingTimeInterval(Double(stages[index].seconds))
                status = stages[index].isPreparation ? .preparing : .running
            } else if autoRestart {
                cycle += 1
                index = 0
                deadline = end.addingTimeInterval(Double(stages[0].seconds))
                status = stages[0].isPreparation ? .preparing : .running
            } else {
                deadline = nil
                status = .finished
            }
        }
        return lastAlarm
    }

    @discardableResult
    mutating func pause(at now: Date) -> Alarm? {
        let event = advance(to: now)
        guard isActive, let deadline else { return event }
        pausedRemaining = max(0, deadline.timeIntervalSince(now))
        self.deadline = nil
        status = .paused
        return event
    }

    mutating func resume(at now: Date) {
        guard status == .paused, let pausedRemaining, let stage = currentStage else { return }
        deadline = now.addingTimeInterval(pausedRemaining)
        self.pausedRemaining = nil
        status = stage.isPreparation ? .preparing : .running
    }

    /// Forecast notification boundaries without mutating the live session.
    func alarms(limit: Int = 60) -> [Alarm] {
        guard isActive, var end = deadline else { return [] }
        var result: [Alarm] = []
        var nextIndex = index
        var nextCycle = cycle
        for _ in 0..<max(0, min(60, limit)) {
            let stage = stages[nextIndex]
            result.append(alarm(index: nextIndex, cycle: nextCycle, date: end, stage: stage))
            if nextIndex + 1 < stages.count {
                nextIndex += 1
            } else if autoRestart {
                nextIndex = 0
                nextCycle += 1
            } else { break }
            end = end.addingTimeInterval(Double(stages[nextIndex].seconds))
        }
        return result
    }

    private func alarm(index: Int, cycle: Int, date: Date, stage: Stage) -> Alarm {
        Alarm(id: "bodhi.\(sessionID.uuidString).\(cycle).\(index)", date: date,
              sound: stage.sound, isPreparation: stage.isPreparation, isFinal: index == stages.count - 1)
    }
}
