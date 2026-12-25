"""What the Cutling version live on the App Store can do, for the site (generate.py) and the AI files (ai_facts.py).

A value changes on the day a release that has it is live, never before: the repo's app code can be ahead of the store.
"""
import re

# The snippet caps, written into every locale's copy where it says {{MAX_TEXT_CUTLINGS}} or {{MAX_IMAGE_CUTLINGS}}.
LIVE_CAPS = {"MAX_TEXT_CUTLINGS": 5000, "MAX_IMAGE_CUTLINGS": 500, "MAX_TEXT_LENGTH": 10000}
IOS_MINIMUM = "17.2"

# Features in the live version. While a feature is True, a page block between <!-- live:NAME --> and
# <!-- /live:NAME --> shows and one between until:NAME markers goes, and each site string in LIVE_KEYS takes its `<key>_live` wording.
# "paid" turns True once the App Store asks US $4.99 again (docs/plans/unlock/rollout.md).
LIVE_FEATURES = {"fill-ins": True, "paid": False}
LIVE_KEYS = {"faq_a15": "fill-ins", "why_paid_title": "paid", "why_paid_p1": "paid"}


def is_live(feature):
    return LIVE_FEATURES.get(feature, False)


def apply_keys(translation):
    """A locale's strings with every live feature's `_live` wording in place, and the `_live` keys left out."""
    out = {k: v for k, v in translation.items() if not k.endswith("_live")}
    for key, feature in LIVE_KEYS.items():
        if is_live(feature) and translation.get(key + "_live"):
            out[key] = translation[key + "_live"]
    if is_live("paid"):
        # These answers open with why_paid_p1, so its paid wording replaces it there; the limits answer only drops it.
        free, paid = translation["why_paid_p1"], out["why_paid_p1"]
        for key in ("faq_a8", "terms_payment_text", "pain2_a"):
            out[key] = out[key].replace(free, paid)
        out["faq_a6"] = out["faq_a6"].replace(free, "").strip()
    return out


def apply_blocks(html):
    """Keeps the page blocks that are true now (markers dropped) and removes the others."""
    def block(match):
        return match.group(3) if is_live(match.group(2)) == (match.group(1) == "live") else ""
    return re.sub(r"(?:^[ \t]*)?<!-- (live|until):([\w-]+) -->\n?(.*?)[ \t]*<!-- /\1:\2 -->\n?", block, html, flags=re.S | re.M)
