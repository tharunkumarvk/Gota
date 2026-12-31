"""
safety.py - two small checkers that stand between any AI and the player.

1. numbers_match_source(): every number in the AI's text must also appear
   in the source text it was given. If the AI invents "8.5%" when the
   source said "8.2%", the reply is thrown away and the plain source text
   is shown instead. This is how "accuracy is never compromised".

2. looks_like_advice(): blocks anything that sounds like telling someone
   to buy, sell or hold a stock, fund or other security. Giving that kind
   of advice needs SEBI registration, and this app never does it.

Both are plain Python rules, so they behave the same way every time and
can be tested.
"""

import re

# Matches numbers like 6, 6.5, 1,00,000 and 5,00,000.
_NUMBER = re.compile(r"\d+(?:[.,]\d+)*")


def numbers_in(text: str) -> set[str]:
    """All numbers in a text, with thousands commas removed."""
    found = set()
    for raw in _NUMBER.findall(text):
        found.add(raw.replace(",", ""))
    return found


def numbers_match_source(ai_text: str, source_text: str) -> bool:
    """True if every number the AI wrote also appears in the source."""
    return numbers_in(ai_text) <= numbers_in(source_text)


# Phrases that are advice on their own.
_ADVICE_PHRASES = [
    "should buy",
    "should sell",
    "you should invest in",
    "buy this",
    "sell this",
    "i recommend",
    "we recommend",
    "target price",
    "guaranteed return",
    "assured return",
    "sure-shot",
    "sure shot",
    "multibagger",
    "will definitely go up",
    "can't lose",
    "cannot lose",
]

_ACTION = re.compile(r"\b(buy|sell|hold|exit|book profit|switch to)\b", re.IGNORECASE)
_SECURITY = re.compile(
    r"\b(stock|stocks|share|shares|fund|funds|scheme|nfo|ipo|crypto|bitcoin|etf|bond|bonds)\b",
    re.IGNORECASE,
)


def looks_like_advice(text: str) -> bool:
    """True if the text seems to tell someone what to buy, sell or hold."""
    lower = text.lower()
    if any(phrase in lower for phrase in _ADVICE_PHRASES):
        return True
    # An action word and a security word in the same sentence is a warning
    # sign ("sell your shares now"). Splitting on . ! ? gives rough sentences.
    for sentence in re.split(r"[.!?]", text):
        if _ACTION.search(sentence) and _SECURITY.search(sentence):
            return True
    return False
