from app.services import safety


def test_numbers_must_come_from_the_source():
    source = "DICGC insures up to 5 lakh rupees per depositor per bank."
    assert safety.numbers_match_source("Your money is insured up to 5 lakh.", source)
    assert not safety.numbers_match_source("Your money is insured up to 10 lakh.", source)
    assert safety.numbers_in("1,00,000 and 6.5") == {"100000", "6.5"}


def test_advice_is_spotted():
    assert safety.looks_like_advice("You should buy this fund today.")
    assert safety.looks_like_advice("Sell your shares now")
    assert safety.looks_like_advice("This is a guaranteed return")
    assert not safety.looks_like_advice("Before you buy your bike, compare prices.")
    assert not safety.looks_like_advice("A SIP puts a fixed amount into a fund every month.")
