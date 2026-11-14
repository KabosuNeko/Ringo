// FuzzySearch::score indexes the lowercased target; a target whose lowercase
// form is longer ("İ" -> "i" + combining dot) must not misplace the bonuses.
#include "FuzzySearch.h"

#include <cassert>

int main() {
    FuzzySearch fuzzy;
    assert(fuzzy.score(QStringLiteral("fire"), QStringLiteral("Firefox")) > fuzzy.score(QStringLiteral("fire"), QStringLiteral("Wildfire")));
    assert(fuzzy.score(QStringLiteral("zz"), QStringLiteral("Firefox")) == 0);
    // "s" starts the second word: it earns the word-boundary bonus (20 + 45,
    // minus a length penalty) only when the boundary is read at the right index.
    assert(fuzzy.score(QStringLiteral("s"), QString::fromUtf8("\xC4\xB0nk Sc")) > 40);
    return 0;
}
