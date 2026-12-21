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

import SwiftUI

extension EnvironmentValues {
    @Entry var isTerminalPreview = false
}

struct TerminalPreviewSurface: View {
    let foregroundColor: Color
    @Environment(TerminalSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: "user@Mac ~ % ls")
            Text(verbatim: "Applications  Documents  Downloads  Projects")
            Text(verbatim: "user@Mac ~ % ")
            Spacer(minLength: 0)
        }
        .font(Font(settings.terminalFont))
        .foregroundStyle(foregroundColor)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
