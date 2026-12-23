import SwiftUI

// MARK: - 摄像头测心率

struct HeartRateView: View {
    @EnvironmentObject var store: Store
    @Environment(\.presentationMode) private var presentation

    @StateObject private var sensor = HeartRateSensor()
    @State private var saved = false
    @State private var saveTip = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 26) {
                Spacer(minLength: 10)

                ZStack {
                    Circle()
                        .stroke(Theme.line, lineWidth: 12)

                    Circle()
                        .trim(from: 0, to: max(0.002, sensor.progress))
                        .stroke(
                            LinearGradient(colors: [Theme.red.opacity(0.7), Theme.red],
                                           startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.2), value: sensor.progress)

                    VStack(spacing: 4) {
                        if sensor.running {
                            Text("\(Int(sensor.progress * 100))%")
                                .font(.system(size: 40, weight: .bold))
                                .foregroundColor(Theme.ink)
                            Text("测量中").font(.system(size: 11)).foregroundColor(Theme.sub)
                        } else if sensor.bpm > 0 {
                            Text("\(sensor.bpm)")
                                .font(.system(size: 46, weight: .bold))
                                .foregroundColor(Theme.ink)
                            Text("bpm").font(.system(size: 11)).foregroundColor(Theme.sub)
                        } else {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 34))
                                .foregroundColor(Theme.red.opacity(0.55))
                            Text("未开始").font(.system(size: 11)).foregroundColor(Theme.sub)
                        }
                    }
                }
                .frame(width: 210, height: 210)

                Text(sensor.status)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.ink.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)

                if !saveTip.isEmpty {
                    Text(saveTip)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.brand)
                }

                Button {
                    if sensor.running {
                        sensor.stop()
                    } else {
                        saved = false
                        sensor.start()
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: sensor.running ? "stop.fill" : "play.fill")
                            .font(.system(size: 13))
                        Text(sensor.running ? "停止测量" : "开始测量")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(sensor.running ? Theme.line : Theme.brand)
                    .foregroundColor(sensor.running ? Theme.sub : .white)
                    .cornerRadius(15)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 26)

                VStack(alignment: .leading, spacing: 7) {
                    Text("· 用食指指腹轻轻盖住后置镜头和闪光灯，不要用力压")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.sub)
                    Text("· 手放稳，别说话，全程约 22 秒")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.sub)
                    Text("· 手指太凉或光线漏进来会影响结果，多测两次取常见值")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.sub)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 26)

                Spacer(minLength: 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("测心率")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        sensor.stop()
                        presentation.wrappedValue.dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onChange(of: sensor.bpm) { value in
            guard value > 0, !saved else { return }
            saved = true
            var log = HealthLog(type: .vitals, date: DateUtil.today(), time: DateUtil.nowTime())
            log.hr = value
            log.src = "camera"
            store.add(log)
            saveTip = "已记录 \(value) bpm"
        }
        .onDisappear {
            sensor.stop()
        }
    }
}
