import Foundation
import Combine
import CoreMotion
import AVFoundation

// MARK: - 计步（系统计步器）

final class Pedometer: ObservableObject {
    static let shared = Pedometer()

    private let pedo = CMPedometer()

    var available: Bool {
        return CMPedometer.isStepCountingAvailable()
    }

    /// 读今天的步数
    func refreshToday(_ store: Store) {
        guard available else { return }
        let start = Calendar.current.startOfDay(for: Date())
        pedo.queryPedometerData(from: start, to: Date()) { data, _ in
            guard let d = data else { return }
            let n = d.numberOfSteps.intValue
            guard n > 0 else { return }
            DispatchQueue.main.async {
                store.setSteps(DateUtil.today(), n)
            }
        }
    }

    /// 补最近几天的历史（系统一般只留 7 天）
    func backfill(_ store: Store, days: Int = 7) {
        guard available else { return }
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        for i in 1..<days {
            guard let s = cal.date(byAdding: .day, value: -i, to: todayStart),
                  let e = cal.date(byAdding: .day, value: 1, to: s) else { continue }
            let key = DateUtil.str(s)
            pedo.queryPedometerData(from: s, to: e) { data, _ in
                guard let d = data else { return }
                let n = d.numberOfSteps.intValue
                guard n > 0 else { return }
                DispatchQueue.main.async {
                    if (store.stepHistory[key] ?? 0) == 0 {
                        store.setSteps(key, n)
                    }
                }
            }
        }
    }
}

// MARK: - 心率（摄像头 PPG）

final class HeartRateSensor: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {

    @Published var running = false
    @Published var bpm = 0
    @Published var progress = 0.0
    @Published var status = "把指尖轻盖在镜头和闪光灯上"

    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.health.hr.capture")
    private var samples: [Double] = []
    private var startedAt = Date()
    private let warmup = 5.0
    private let total = 22.0
    private var finished = false
    private var configured = false

    func start() {
        if running { return }
        samples.removeAll()
        finished = false
        bpm = 0
        progress = 0
        status = "把指尖轻盖在镜头和闪光灯上"

        let granted = AVCaptureDevice.authorizationStatus(for: .video)
        if granted == .authorized {
            configure()
            return
        }
        if granted == .denied || granted == .restricted {
            status = "没有相机权限，请到系统设置里打开"
            return
        }
        AVCaptureDevice.requestAccess(for: .video) { ok in
            DispatchQueue.main.async {
                if ok {
                    self.configure()
                } else {
                    self.status = "没有相机权限，请到系统设置里打开"
                }
            }
        }
    }

    private func configure() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            status = "这台设备没有可用的后置摄像头"
            return
        }

        if !configured {
            do {
                let input = try AVCaptureDeviceInput(device: device)
                session.beginConfiguration()
                session.sessionPreset = .low
                if session.canAddInput(input) { session.addInput(input) }

                let output = AVCaptureVideoDataOutput()
                output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String:
                                        kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
                output.setSampleBufferDelegate(self, queue: queue)
                if session.canAddOutput(output) { session.addOutput(output) }
                session.commitConfiguration()
                configured = true
            } catch {
                status = "相机启动失败，请稍后再试"
                return
            }
        }

        if device.hasTorch {
            do {
                try device.lockForConfiguration()
                if device.isTorchAvailable {
                    try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
                }
                device.unlockForConfiguration()
            } catch {
                // 点不亮手电筒也能测，只是信号弱一些
            }
        }

        queue.async {
            if !self.session.isRunning { self.session.startRunning() }
        }
        startedAt = Date()
        running = true
        status = "测量中，手不要动"
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           device.hasTorch {
            do {
                try device.lockForConfiguration()
                device.torchMode = .off
                device.unlockForConfiguration()
            } catch { }
        }
        DispatchQueue.main.async {
            self.running = false
        }
    }

    // MARK: 像素回调

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        if finished { return }
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        let w = CVPixelBufferGetWidthOfPlane(buffer, 0)
        let h = CVPixelBufferGetHeightOfPlane(buffer, 0)
        let bpr = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        var mean = 0.0

        if let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 0) {
            let ptr = base.assumingMemoryBound(to: UInt8.self)
            var sum = 0.0
            var n = 0
            var y = h * 3 / 10
            while y < h * 7 / 10 {
                var x = w * 3 / 10
                while x < w * 7 / 10 {
                    sum += Double(ptr[y * bpr + x])
                    n += 1
                    x += 4
                }
                y += 4
            }
            if n > 0 { mean = sum / Double(n) }
        }
        CVPixelBufferUnlockBaseAddress(buffer, .readOnly)

        guard mean > 0 else { return }

        let elapsed = Date().timeIntervalSince(startedAt)
        let p = min(1.0, elapsed / total)
        DispatchQueue.main.async { self.progress = p }

        if elapsed > warmup {
            samples.append(mean)
        }

        if elapsed >= total && !finished {
            finished = true
            let span = total - warmup
            let fps = max(10.0, Double(samples.count) / span)
            let value = computeBPM(samples, fps: fps)
            DispatchQueue.main.async {
                self.bpm = value
                self.progress = 1
                self.status = value > 0 ? "测量完成" : "信号太弱，换个指头再试一次"
            }
            stop()
        }
    }
}

// MARK: - 频域求心率

func computeBPM(_ raw: [Double], fps: Double) -> Int {
    let n = raw.count
    guard n >= 64, fps > 0 else { return 0 }

    var mean = 0.0
    for v in raw { mean += v }
    mean /= Double(n)

    var x = raw.map { $0 - mean }

    // 去线性趋势
    let center = Double(n - 1) / 2.0
    var num = 0.0
    var den = 0.0
    for i in 0..<n {
        let t = Double(i) - center
        num += t * x[i]
        den += t * t
    }
    if den > 0 {
        let slope = num / den
        for i in 0..<n {
            x[i] -= slope * (Double(i) - center)
        }
    }

    // 汉宁窗
    for i in 0..<n {
        let w = 0.5 - 0.5 * cos(2 * Double.pi * Double(i) / Double(n - 1))
        x[i] *= w
    }

    var best = -1.0
    var bestF = 0.0
    var f = 0.75
    while f <= 3.2 {
        var re = 0.0
        var im = 0.0
        for i in 0..<n {
            let angle = 2 * Double.pi * f * Double(i) / fps
            re += x[i] * cos(angle)
            im -= x[i] * sin(angle)
        }
        let power = re * re + im * im
        if power > best {
            best = power
            bestF = f
        }
        f += 0.05
    }

    guard bestF > 0 else { return 0 }
    let value = Int((bestF * 60).rounded())
    if value < 40 || value > 200 { return 0 }
    return value
}
