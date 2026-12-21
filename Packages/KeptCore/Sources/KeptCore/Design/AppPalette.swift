import UIKit

/// Existing semantic colors resolve through these palettes. No mutable global
/// theme or navigation identity is needed. Kept retains its original values.
enum AppPalette {
    enum Role: Int {
        case paper50, paper100, paper200, paper300
        case ink900, ink700, ink500, ink300, ink100
        case sage100, sage300, sage500, sage, sage900
    }

    static func color(_ role: Role, theme: HabitTheme, dark: Bool) -> UIColor? {
        let colors: [UInt32]
        switch (theme.current, dark) {
        case (.tide, false):
            colors = [0xF2F8FC, 0xE2EFF7, 0xCDDFEE, 0xB2CCDC,
                      0x132A3C, 0x26445E, 0x42617A, 0x697E95, 0x98AEC2,
                      0xCDE8F7, 0x8CC7EE, 0x3B87BF, 0x085D96, 0x08426E]
        case (.tide, true):
            colors = [0x09141F, 0x122435, 0x1F354B, 0x345069,
                      0xE9F6FF, 0xC5DDFA, 0xA1BFD9, 0x88A5C0, 0x566F85,
                      0x183B59, 0x286591, 0x56A7E0, 0x7ECFFF, 0xC2E9FF]
        case (.iris, false):
            colors = [0xF8F5FF, 0xEFE9FC, 0xDFD6F5, 0xC5B8E0,
                      0x271D3E, 0x45365F, 0x63517E, 0x846DA0, 0xB8A1D2,
                      0xE2D9FC, 0xB6A1EE, 0x9870D8, 0x6741A2, 0x49267F]
        case (.iris, true):
            colors = [0x151124, 0x231E36, 0x362B4F, 0x504266,
                      0xF6F2FF, 0xDED6F4, 0xBFB4DA, 0x9E8FB4, 0x675A80,
                      0x38295D, 0x645092, 0xAA87F2, 0xC3A7FF, 0xE3D4FF]
        case (.ember, false):
            colors = [0xFFF6F2, 0xFBE8E2, 0xF1CFC6, 0xE3ACA2,
                      0x381E20, 0x593536, 0x794B4B, 0xA26F68, 0xC7948E,
                      0xF7D5D2, 0xEBA19B, 0xC56B5F, 0x992E36, 0x70222B]
        case (.ember, true):
            colors = [0x1B1012, 0x301C20, 0x49272C, 0x623E3E,
                      0xFFF2EC, 0xF1D3CE, 0xDAB3B2, 0xBC8E8D, 0x78545B,
                      0x572630, 0x924445, 0xDB7571, 0xFF9F90, 0xFFD6C6]
        default:
            return nil
        }
        let hex = colors[role.rawValue]
        return UIColor(red: CGFloat((hex >> 16) & 255) / 255,
                       green: CGFloat((hex >> 8) & 255) / 255,
                       blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}
