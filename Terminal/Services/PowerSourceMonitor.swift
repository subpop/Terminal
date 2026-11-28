// Copyright 2026 Link Dupont
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import IOKit.ps
import Observation

@Observable @MainActor
final class PowerSourceMonitor {
    static let shared = PowerSourceMonitor()

    private(set) var isOnBatteryPower: Bool
    private var powerSource: CFRunLoopSource?

    private init() {
        isOnBatteryPower = Self.currentPowerSourceIsBattery()
        if let unmanagedSource = IOPSCreateLimitedPowerNotification({ _ in
            Task { @MainActor in
                PowerSourceMonitor.shared.refresh()
            }
        }, nil) {
            let powerSource = unmanagedSource.takeRetainedValue()
            self.powerSource = powerSource
            CFRunLoopAddSource(CFRunLoopGetMain(), powerSource, .defaultMode)
        }
    }

    private func refresh() {
        isOnBatteryPower = Self.currentPowerSourceIsBattery()
    }

    private static func currentPowerSourceIsBattery() -> Bool {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        guard let sourceType = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? else {
            return false
        }
        return sourceType == kIOPSBatteryPowerValue
    }
}
