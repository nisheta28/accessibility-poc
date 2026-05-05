import SwiftUI

// MARK: - Atkinson Hyperlegible font helpers
//
// Font.custom(_:size:relativeTo:) scales exactly like the named system text
// style, so every call below honours the user's Accessibility > Larger Text
// setting automatically — no UIFontMetrics wrangling needed in SwiftUI.
//
// If the font fails to load (e.g. not yet copied into the bundle during
// development) the system falls back to the platform default, so nothing
// breaks in the Xcode canvas or Simulator.

extension Font {
    // MARK: Display / Large titles
    static var resonanceLargeTitle: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 34, relativeTo: .largeTitle)
    }

    static var resonanceTitle: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 28, relativeTo: .title)
    }

    static var resonanceTitle2: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 22, relativeTo: .title2)
    }

    static var resonanceTitle3: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 20, relativeTo: .title3)
    }

    // MARK: Body styles
    static var resonanceHeadline: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 17, relativeTo: .headline)
    }

    static var resonanceBody: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 17, relativeTo: .body)
    }

    static var resonanceCallout: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 16, relativeTo: .callout)
    }

    static var resonanceSubheadline: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 15, relativeTo: .subheadline)
    }

    // MARK: Small styles
    static var resonanceFootnote: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 13, relativeTo: .footnote)
    }

    static var resonanceCaption: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 12, relativeTo: .caption)
    }

    static var resonanceCaption2: Font {
        .custom("AtkinsonHyperlegible-Regular", size: 11, relativeTo: .caption2)
    }
}

// MARK: - Weight-variant helpers

extension Font {
    /// Bold variant of any body-sized Atkinson style (replaces .weight(.semibold) / .weight(.bold) calls).
    static var resonanceSubheadlineBold: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 15, relativeTo: .subheadline)
    }

    static var resonanceBodyBold: Font {
        .custom("AtkinsonHyperlegible-Bold", size: 17, relativeTo: .body)
    }
}
