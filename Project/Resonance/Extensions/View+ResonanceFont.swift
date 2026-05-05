import SwiftUI

// MARK: - App-wide font application

extension View {
    /// Apply Atkinson Hyperlegible as the default body font for the entire
    /// view hierarchy and configure UIKit appearance for navigation / tab bars.
    func resonanceTypography() -> some View {
        self
            .font(.resonanceBody)
            .onAppear { ResonanceTypography.configureUIKit() }
    }
}

// MARK: - UIKit appearance (navigation bar title, back button, etc.)

enum ResonanceTypography {
    static func configureUIKit() {
        // Run once — appearance proxies are process-wide.
        guard !_configured else { return }
        _configured = true

        let regularBase = UIFont(name: "AtkinsonHyperlegible-Regular", size: 17)
            ?? UIFont.systemFont(ofSize: 17)
        let boldBase = UIFont(name: "AtkinsonHyperlegible-Bold", size: 17)
            ?? UIFont.systemFont(ofSize: 17, weight: .semibold)
        let largeTitleBase = UIFont(name: "AtkinsonHyperlegible-Bold", size: 34)
            ?? UIFont.systemFont(ofSize: 34, weight: .bold)

        // Wrap in UIFontMetrics so these scale with the user's Dynamic Type setting.
        let inlineFont     = UIFontMetrics(forTextStyle: .headline).scaledFont(for: boldBase)
        let largeTitleFont = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: largeTitleBase)
        let buttonFont     = UIFontMetrics(forTextStyle: .body).scaledFont(for: regularBase)

        let inlineAttrs: [NSAttributedString.Key: Any]     = [.font: inlineFont]
        let largeTitleAttrs: [NSAttributedString.Key: Any] = [.font: largeTitleFont]
        let buttonAttrs: [NSAttributedString.Key: Any]     = [.font: buttonFont]

        // Bar button items (Back, Done, etc.)
        let barButtonAppearance = UIBarButtonItemAppearance()
        barButtonAppearance.normal.titleTextAttributes      = buttonAttrs
        barButtonAppearance.highlighted.titleTextAttributes = buttonAttrs

        // standardAppearance: applies when content has scrolled under the nav bar
        // (inline title visible). Uses system default background = native blur.
        let scrolledAppearance = UINavigationBarAppearance()
        scrolledAppearance.configureWithDefaultBackground()
        scrolledAppearance.titleTextAttributes      = inlineAttrs
        scrolledAppearance.largeTitleTextAttributes = largeTitleAttrs
        scrolledAppearance.buttonAppearance         = barButtonAppearance
        scrolledAppearance.backButtonAppearance     = barButtonAppearance
        scrolledAppearance.doneButtonAppearance     = barButtonAppearance

        // scrollEdgeAppearance: applies when at the top of the scroll view
        // (large title visible). Transparent so the large title floats cleanly.
        let topAppearance = UINavigationBarAppearance()
        topAppearance.configureWithTransparentBackground()
        topAppearance.titleTextAttributes      = inlineAttrs
        topAppearance.largeTitleTextAttributes = largeTitleAttrs
        topAppearance.buttonAppearance         = barButtonAppearance
        topAppearance.backButtonAppearance     = barButtonAppearance
        topAppearance.doneButtonAppearance     = barButtonAppearance

        UINavigationBar.appearance().standardAppearance   = scrolledAppearance
        UINavigationBar.appearance().compactAppearance    = scrolledAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = topAppearance
    }

    private static var _configured = false
}
