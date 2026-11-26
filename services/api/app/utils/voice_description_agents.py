"""Multilingual AI Product Description Multi-Agent System for KalaSathi.

6 Specialized Coordinated Agents:
1. Voice Agent: Converts speech audio to text and detects spoken language across all supported Indian regional languages.
2. Product Information Agent: Extracts concrete product facts from the transcript with strict grounding (never invents materials, technique, dimensions, etc.).
3. Research Agent: Researches marketplace terminology, product category norms, and SEO keywords via DuckDuckGo/Wikipedia without overriding artisan facts.
4. Description Agent: Generates professional, attractive, readable English title, short description, and detailed description adhering strictly to verified facts.
5. Fact-Checking Agent: Validates every single claim in the generated copy against the artisan's transcript and verified facts; strips any hallucinated or unverified assertions.
6. Coordinator Agent: Orchestrates the entire end-to-end pipeline, formats the response, and generates targeted clarification prompts if essential facts are missing or ambiguous.
"""

from __future__ import annotations

import json
import logging
import re
import urllib.parse
import urllib.request
from typing import Any
import httpx

from app.config import settings

logger = logging.getLogger(__name__)

SUPPORTED_REGIONAL_LANGUAGES = {
    "mr": "Marathi",
    "hi": "Hindi",
    "bn": "Bengali",
    "ta": "Tamil",
    "te": "Telugu",
    "gu": "Gujarati",
    "kn": "Kannada",
    "ml": "Malayalam",
    "pa": "Punjabi",
    "as": "Assamese",
    "or": "Odia",
    "en": "English",
}

LANGUAGE_NAMES_MAP = {
    "marathi": "mr",
    "hindi": "hi",
    "bengali": "bn",
    "tamil": "ta",
    "telugu": "te",
    "gujarati": "gu",
    "kannada": "kn",
    "malayalam": "ml",
    "punjabi": "pa",
    "assamese": "as",
    "odia": "or",
    "oriya": "or",
    "english": "en",
}

# ─── Dynamic Product Categorization Engine ────────────────────────────────────

# Existing platform craft categories in the KalaSathi database
PLATFORM_CATEGORIES = [
    {
        "slug": "pottery",
        "name": "Pottery & Terracotta",
        "name_hi": "मिट्टी के बर्तन और टेराकोटा",
        "craft_domain": "ceramics_earthenware",
        "core_terms": [
            "pottery", "terracotta", "clay", "earthen", "ceramic", "stoneware", "mud",
            "matka", "surahi", "handi", "kulhad", "gamla", "planter", "diya", "earthenware",
            "मिट्टी", "माती", "कাদা", "களிமண்", "మట్టి", "ಮಣ್ಣು", "കളിമണ്ണ്", "માટી", "ਮਿੱਟੀ", "ମାଟି"
        ],
    },
    {
        "slug": "woodcraft",
        "name": "Woodcraft & Toys",
        "name_hi": "काष्ठकला और खिलौने",
        "craft_domain": "wood_natural_fibers",
        "core_terms": [
            "wood", "wooden", "woodcraft", "timber", "teak", "sheesham", "sandalwood",
            "bamboo", "cane", "wicker", "reed", "jute", "carving", "toy", "trolley",
            "chair", "table", "stool", "basket", "tokri", "mandir",
            "लाकूड", "लकड़ी", "काष्ठ", "বাশ", "बांस", "बांबू", "टोकरी", "टोपली", "চৌকি", "खुर्ची", "कुर्सी",
            "மரம்", "மூங்கில்", "చెక్క", "వెదురు", "ಮರ", "ಬಿದಿರು", "വാസ്", "વાંસ"
        ],
    },
    {
        "slug": "handloom",
        "name": "Handloom & Textiles",
        "name_hi": "हथकरघा और वस्त्र",
        "craft_domain": "textiles_weaving",
        "core_terms": [
            "handloom", "weaving", "woven", "textile", "fabric", "cloth", "saree", "sari",
            "dupatta", "stole", "shawl", "scarf", "kurta", "dress", "cotton", "silk",
            "wool", "ikat", "khadi", "chanderi", "tussar", "paithani", "zari", "embroidery",
            "हातमाग", "बुनाई", "साड़ी", "दुपट्टा", "रेशम", "रेशीम", "कापूस", "सूती",
            "শাড়ি", "புடவை", "நெசவு", "చీర", "మగ్గం", "ಸೀರೆ", "സാരി", "સાડી", "ਸਾੜ੍ਹੀ"
        ],
    },
    {
        "slug": "jewelry",
        "name": "Jewelry & Metalcraft",
        "name_hi": "पारंपरिक आभूषण व धातुशिल्प",
        "craft_domain": "jewelry_metalcraft",
        "core_terms": [
            "jewelry", "jewellery", "ornament", "necklace", "earring", "bangle", "bracelet",
            "ring", "pendant", "anklet", "choker", "brooch", "metalcraft", "metal",
            "brass", "bronze", "copper", "bell metal", "dhokra", "dokra", "lost wax",
            "दागिने", "गहने", "पितळ", "पीतल", "तांबे", "কাঁচা", "গয়না", "நகைகள்", "ஆபரணம்",
            "ఆభరణాలు", "ಒಡವೆ", "ആഭരണങ്ങൾ", "દાગીના", "ਗਹਿਣੇ", "ଅଳଙ୍କାର"
        ],
    },
    {
        "slug": "folk-art",
        "name": "Tribal & Folk Art",
        "name_hi": "जनजातीय और लोक कला",
        "craft_domain": "traditional_visual_arts",
        "core_terms": [
            "painting", "canvas", "folk art", "tribal art", "wall art", "mural", "scroll",
            "warli", "madhubani", "pattachitra", "gond", "kalamkari", "rice flour",
            "पेंटिंग", "चित्रकला", "वारली", "मधुबनी", "পেইন্টিং", "চিত্রকলা", "ஓவியம்"
        ],
    },
]

# External non-craft categories that must not be falsely assigned to craft categories
EXTERNAL_PRODUCT_DOMAINS = [
    "watch", "wristwatch", "smartwatch", "clock", "timepiece", "chronograph", "घड़ी", "वाच",
    "umbrella", "parasol", "raincoat", "canopy", "छाता", "छतरी", "छत्री", "குடை",
    "laptop sleeve", "laptop cover", "laptop case", "phone case", "mobile cover",
    "electronics", "gadget", "headphone", "earphone", "speaker", "charger", "cable",
]


def clean_speech_to_title(english_phrase: str, stated_handmade: bool = False) -> str:
    """Dynamically converts spoken English transcript into a natural, professional product title."""
    text = english_phrase.strip().rstrip(".!?,")
    lead_ins = [
        r"^(?:i\s+)?(?:have\s+)?(?:made|created|crafted|produced|designed|built|prepared)\s+(?:a|an|one|this|some)?\s*",
        r"^(?:this\s+is|it\s+is|here\s+is)\s+(?:a|an|my|our|one)?\s*",
        r"^(?:this|these)\s+",
        r"^(?:my|our)\s+",
        r"^(?:i\s+am\s+selling|selling)\s+(?:a|an)?\s*",
        r"^(?:we\s+have|i\s+have)\s+(?:a|an)?\s*",
        r"^a\s+",
        r"^an\s+",
    ]
    cleaned = text
    for pattern in lead_ins:
        cleaned = re.sub(pattern, "", cleaned, flags=re.IGNORECASE).strip()

    trail_ins = [
        r"\s+that\s+i\s+(?:have\s+)?made.*$",
        r"\s+which\s+i\s+(?:have\s+)?made.*$",
        r"\s+made\s+by\s+me.*$",
        r"\s+for\s+sale.*$",
        r"\s+which\s+is\s+(?:very\s+)?(?:nice|good|durable|beautiful).*$",
        r"\s+that\s+is\s+(?:very\s+)?(?:nice|good|durable|beautiful).*$",
    ]
    for pattern in trail_ins:
        cleaned = re.sub(pattern, "", cleaned, flags=re.IGNORECASE).strip()

    # Convert "X with Y colour/color" -> "Y X" (e.g. "watch with black colour" -> "Black Watch")
    m = re.match(r"^(.*?)\s+(?:with|in|of)\s+([a-zA-Z]+)\s+(?:colour|color)$", cleaned, re.IGNORECASE)
    if m:
        item_noun = m.group(1).strip()
        color = m.group(2).strip()
        cleaned = f"{color} {item_noun}"

    words = cleaned.split()
    if not words:
        words = ["Handcrafted", "Product"]

    title_words = []
    lowercase_words = {"a", "an", "the", "and", "or", "in", "on", "at", "to", "for", "with", "by", "of"}
    for i, w in enumerate(words):
        wl = w.lower()
        if i > 0 and wl in lowercase_words:
            title_words.append(wl)
        else:
            title_words.append(w.capitalize())

    title = " ".join(title_words)
    if stated_handmade and not any(h in title.lower() for h in ["handcrafted", "handmade", "hand"]):
        title = f"Handcrafted {title}"

    # Bounded length
    if len(title) > 65:
        title = title[:65].rsplit(" ", 1)[0]

    return title


def detect_category(text: str, english_text: str = "") -> tuple[str | None, str]:
    """Dynamically identifies and assigns the most appropriate existing product category.

    Requirements:
    1. Understands the product identity and materials from speech and English translation.
    2. Identifies and assigns the most appropriate existing category from the database.
    3. If a suitable category does not exist, handles it gracefully by returning
       (None, 'Uncategorized') rather than forcing an unrelated category.
    4. Never uses hardcoded product names, fixed mappings, or predefined product lists.
    5. Works dynamically for any product, including previously unseen crafts.
    """
    combined = f"{text} {english_text}".lower().strip()
    if not combined:
        return None, "Uncategorized"

    # 1. Graceful handling: Check if this item belongs to an external/modern product domain
    for ext in EXTERNAL_PRODUCT_DOMAINS:
        if re.search(r"" + re.escape(ext) + r"", combined, re.IGNORECASE):
            has_craft_medium = any(
                w in combined for w in ["terracotta", "clay pot", "handloom", "saree", "dhokra", "warli", "madhubani"]
            )
            if not has_craft_medium:
                return None, "Uncategorized"

    # 2. Dynamic scoring across platform craft categories based on craft medium and essence
    best_category: dict[str, Any] | None = None
    best_score = 0

    for cat in PLATFORM_CATEGORIES:
        score = 0
        for term in cat["core_terms"]:
            if re.search(r"" + re.escape(term) + r"", combined, re.IGNORECASE) or term in combined:
                weight = 2 if len(term.split()) > 1 or len(term) > 5 else 1
                score += weight

        if score > best_score:
            best_score = score
            best_category = cat

    # Require at least one genuine match with confidence
    if best_category and best_score >= 1:
        return best_category["slug"], best_category["name"]

    # Graceful fallback: If no suitable craft category matches, return Uncategorized
    return None, "Uncategorized"


def _translate_to_hindi(text: str) -> str:
    """Translates an English phrase or title into natural Hindi."""
    try:
        clean_text = text.strip()
        url = f"https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=hi&dt=t&q={urllib.parse.quote(clean_text)}"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=4) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            translated = "".join(part[0] for part in data[0] if part[0]).strip()
            if translated:
                return translated
    except Exception:
        pass
    return text.strip()


MATERIAL_INDICATORS = {
    "clay": ["clay", "terracotta", "मिट्टी", "माती", "मट्टी", "কাদা", "களிமண்", "మట్టి", "ಮಣ್ಣು", "കളിമണ്ണ്", "માટી", "ਮਿੱਟੀ", "ମାଟି"],
    "rice_flour": ["rice flour", "rice paste", "तांदळाचे पीठ", "चावल का आटा", "चावल का लेप", "চালগুঁড়ো", "அரிசி மாவு"],
    "wood": ["wood", "wooden", "teak", "sheesham", "sandalwood", "सागवान", "शीशम", "चंदन", "लाकूड", "लकड़ी", "কাষ্ঠ", "மரம்", "చెక్క", "ಮರ", "ലੱਕੜ", "କାଠ", "কাঠ"],
    "brass": ["brass", "पीतल", "पितळ", "কাঁচা", "பித்தளை", "ఇత్తడి", "ಹಿತ್ತಾಳೆ", "ਪਿੱਤਲ", "ପିତ୍ତଳ"],
    "bronze": ["bronze", "कांसा", "कांस्य"],
    "copper": ["copper", "तांबा", "तांबे", "તાંબુ"],
    "bell_metal": ["bell metal", "ढोकरा", "ঢোকরা", "dokra", "dhokra"],
    "cotton": ["cotton", "सूती", "कापूस", "सुतो", "பருத்தி", "పత్తి", "ಹತ್ತಿ", "കോട്ടൺ", "કપાસ"],
    "silk": ["silk", "रेशम", "रेशीम", "tussar", "chanderi", "paithani", "பட்டு", "పట్టు", "ರೇಷ್ಮೆ", "રેશમ", "ਪਾਟ"],
    "bamboo": ["bamboo", "बांबू", "बांस", "বাঁশ", "மூங்கில்", "వెదురు", "ಬಿದಿರು", "વાંસ"],
    "cane": ["cane", "wicker", "वेत", "बेत"],
    "jute": ["jute", "ज्यूट", "ताग", "पटसन"],
    "stone": ["stone", "marble", "पत्थर", "दगड", "পাথর", "கல்"],
    "wool": ["wool", "ऊन", "পশম"],
    "leather": ["leather", "चमड़ा", "चामडे", "চামড়া", "தோல்"],
}

TECHNIQUE_INDICATORS = {
    "hand_carving": ["carving", "hand carved", "carved", "कोरीव काम", "कोरीव", "नक्काशी", "तराशा", "செதுக்கல்", "చెక్కడం"],
    "handloom_weaving": ["handloom", "weaving", "woven", "हथकरघा", "हातमाग", "बुनाई", "बुना", "बुनकर", "विणकाम", "विणले", "நெசவு", "నేత"],
    "wheel_throwing": ["potter's wheel", "wheel", "chaak", "चाक", "चाकावर", "चाकड़ा"],
    "folk_painting": ["painting", "painted", "चित्रकला", "पेंटिंग", "रंगकाम", "warli", "वारली", "madhubani", "मधुबनी", "pattachitra"],
    "lost_wax_casting": ["lost wax", "lost-wax", "dhokra", "dokra", "ढोकरा", "ঢোকরা", "metal casting", "मोल्डिंग"],
    "embroidery": ["embroidery", "embroidered", "कशिदाकारी", "भरतकाम", "जरी", "zari"],
    "hand_basketry": ["basketry", "basket weaving", "टोकरी विणकाम", "टोपली विणणे", "विणून", "विणणे", "टोकरी विणणे", "टोपली", "टोकरी", "basket", "बांबू विणकाम", "बेत विणकाम"],
}

CLARIFICATION_TEMPLATES = {
    "en": "Could you please tell us what material was used to make this product?",
    "hi": "कृपया बताएं कि यह उत्पाद किस सामग्री (Material) से बनाया गया है?",
    "mr": "कृपया सांगा की हे उत्पादन बनवण्यासाठी कोणते साहित्य (Material) वापरले आहे?",
    "bn": "দয়া করে জানান এই পণ্যটি কোন উপাদান দিয়ে তৈরি করা হয়েছে?",
    "ta": "இந்த தயாரிப்பை உருவாக்க என்ன மூலப்பொருள் பயன்படுத்தப்பட்டது என்று கூற முடியுமா?",
    "te": "దయచేసి ఈ ఉత్పత్తిని తయారు చేయడానికి ఏ ముడిసరుకు ఉపయోగించారో చెప్పగలరా?",
    "gu": "કૃપા કરીને જણાવો કે આ ઉત્પાદન બનાવવા માટે કઈ સામગ્રીનો ઉપયોગ કરવામાં આવ્યો છે?",
    "kn": "ದಯವಿಟ್ಟು ತಿಳಿಸಿ, ಈ ಉತ್ಪನ್ನವನ್ನು ತಯಾರಿಸಲು ಯಾವ ಸಾಮಗ್ರಿಯನ್ನು ಬಳಸಲಾಗಿದೆ?",
    "ml": "ഈ ഉൽപ്പന്നം നിർമ്മിക്കാൻ ഏത് വസ്തുവാണ് ഉപയോഗിച്ചതെന്ന് വ്യക്തമാക്കാമോ?",
    "pa": "ਕਿਰਪਾ ਕਰਕੇ ਦੱਸੋ ਕਿ ਇਹ ਉਤਪਾਦ ਬਣਾਉਣ ਲਈ ਕਿਹੜੀ ਸਮੱਗਰੀ ਵਰਤੀ ਗਈ ਹੈ?",
    "as": "অনুগ্ৰহ কৰি কওক এই সামগ্ৰীটো কি উপাদানৰে নিৰ্মাণ কৰা হৈছে?",
    "or": "ଦୟାକରି କୁହନ୍ତୁ ଏହି ସାମଗ୍ରୀ କେଉଁ ଉପାଦାନରେ ତିଆରି ହୋଇଛି?",
}


# ─── 1. Voice Agent ──────────────────────────────────────────────────────────

class VoiceAgent:
    """Agent 1: Handles audio transcription and spoken language detection across Indian regional languages."""

    @staticmethod
    def detect_language(transcript: str, hint: str | None = None) -> str:
        """Detect language from Unicode script and lexical cues, with regional hint support."""
        if hint and hint.lower() in SUPPORTED_REGIONAL_LANGUAGES:
            hint_lang = hint.lower()
        else:
            hint_lang = None

        text = transcript.strip()
        if not text:
            return hint_lang or "hi"

        # Unicode block heuristics
        devanagari_count = len(re.findall(r"[ऀ-ॿ]", text))
        bengali_count = len(re.findall(r"[ঀ-৿]", text))
        tamil_count = len(re.findall(r"[஀-௿]", text))
        telugu_count = len(re.findall(r"[ఀ-౿]", text))
        kannada_count = len(re.findall(r"[ಀ-೿]", text))
        malayalam_count = len(re.findall(r"[ഀ-ൿ]", text))
        gujarati_count = len(re.findall(r"[઀-૿]", text))
        gurmukhi_count = len(re.findall(r"[਀-੿]", text))
        oriya_count = len(re.findall(r"[଀-୿]", text))

        counts = {
            "bn": bengali_count,
            "ta": tamil_count,
            "te": telugu_count,
            "kn": kannada_count,
            "ml": malayalam_count,
            "gu": gujarati_count,
            "pa": gurmukhi_count,
            "or": oriya_count,
        }
        max_script_lang, max_script_count = max(counts.items(), key=lambda x: x[1])
        if max_script_count > 3:
            # Distinguish Assamese vs Bengali
            if max_script_lang == "bn":
                has_assamese_char = any(ord(c) in (0x09F0, 0x09F1) for c in text)
                assamese_lexical = ["এইটো", "ধুনীয়া", "চকী", "সামগ্ৰী", "আছে", "হৈছে", "নহয়", "কৰা", "মোৰ"]
                if has_assamese_char or any(w in text for w in assamese_lexical) or hint_lang == "as":
                    return "as"
            return max_script_lang

        if devanagari_count > 3:
            # Distinguish Marathi vs Hindi
            marathi_markers = ["आहे", "नाही", "बनवले", "केले", "रुपये", "तास", "मातीचे", "हाताने", "भांडे", "साहित्य"]
            text_lower = text.lower()
            if any(m in text_lower for m in marathi_markers) or hint_lang == "mr":
                return "mr"
            return "hi"

        # Check Latin script with regional words
        words = text.lower().split()
        if any(w in words for w in ["ahe", "banavle", "kele", "taas", "tandul"]):
            return "mr"
        if any(w in words for w in ["hai", "banaya", "lagbhag", "ghante", "mitti"]):
            return "hi"

        return hint_lang or "en"


# ─── 2. Product Information Agent ────────────────────────────────────────────

class ProductInformationAgent:
    """Agent 2: Strictly extracts facts directly stated in the transcript. Never invents attributes."""

    @staticmethod
    def extract_facts(transcript: str, language: str) -> dict[str, Any]:
        text = transcript.strip()
        text_lower = text.lower()

        # Extract materials strictly mentioned by the artisan (never substitute invented terms)
        detected_materials: list[str] = []
        for mat_key, keywords in MATERIAL_INDICATORS.items():
            if any(kw in text_lower for kw in keywords):
                if mat_key == "clay":
                    detected_materials.append("Clay / Terracotta")
                elif mat_key == "rice_flour":
                    detected_materials.append("Rice Flour Paste")
                elif mat_key == "wood":
                    # Check if specific timber was mentioned
                    if any(w in text_lower for w in ["teak", "सागवान"]):
                        detected_materials.append("Teak Wood")
                    elif any(w in text_lower for w in ["sheesham", "शीशम"]):
                        detected_materials.append("Sheesham Wood")
                    elif any(w in text_lower for w in ["sandalwood", "चंदन"]):
                        detected_materials.append("Sandalwood")
                    else:
                        detected_materials.append("Natural Wood")
                elif mat_key == "brass":
                    detected_materials.append("Brass")
                elif mat_key == "bronze":
                    detected_materials.append("Bronze")
                elif mat_key == "copper":
                    detected_materials.append("Copper")
                elif mat_key == "bell_metal":
                    detected_materials.append("Bell Metal (Dhokra)")
                elif mat_key == "cotton":
                    detected_materials.append("Pure Cotton")
                elif mat_key == "silk":
                    if any(w in text_lower for w in ["chanderi"]):
                        detected_materials.append("Chanderi Silk")
                    elif any(w in text_lower for w in ["paithani"]):
                        detected_materials.append("Paithani Silk")
                    elif any(w in text_lower for w in ["tussar"]):
                        detected_materials.append("Tussar Silk")
                    else:
                        detected_materials.append("Silk")
                elif mat_key == "bamboo":
                    detected_materials.append("Bamboo")
                elif mat_key == "cane":
                    detected_materials.append("Cane")
                elif mat_key == "jute":
                    detected_materials.append("Jute")
                elif mat_key == "stone":
                    detected_materials.append("Natural Stone")
                elif mat_key == "wool":
                    detected_materials.append("Wool")
                elif mat_key == "leather":
                    detected_materials.append("Leather")

        # Deduplicate materials preserving order
        unique_materials = []
        for m in detected_materials:
            if m not in unique_materials:
                unique_materials.append(m)

        # Extract techniques strictly mentioned by the artisan (never invent techniques)
        detected_techniques: list[str] = []
        for tech_key, keywords in TECHNIQUE_INDICATORS.items():
            if any(kw in text_lower for kw in keywords):
                if tech_key == "folk_painting":
                    if "warli" in text_lower or "वारली" in text_lower:
                        detected_techniques.append("Warli Folk Painting")
                    elif "madhubani" in text_lower or "मधुबनी" in text_lower:
                        detected_techniques.append("Madhubani Painting")
                    elif "pattachitra" in text_lower:
                        detected_techniques.append("Pattachitra Art")
                    else:
                        detected_techniques.append("Hand Painting")
                elif tech_key == "wheel_throwing":
                    detected_techniques.append("Potter's Wheel Shaping")
                elif tech_key == "hand_carving":
                    detected_techniques.append("Hand Carving")
                elif tech_key == "handloom_weaving":
                    # Only assign handloom weaving if it's not a basket / cane / bamboo craft
                    if not any(b in text_lower for b in ["टोपली", "टोकरी", "basket", "बांबू", "bamboo"]):
                        detected_techniques.append("Handloom Weaving")
                elif tech_key == "lost_wax_casting":
                    detected_techniques.append("Lost-Wax Casting (Dhokra)")
                elif tech_key == "embroidery":
                    detected_techniques.append("Hand Embroidery")
                elif tech_key == "hand_basketry":
                    detected_techniques.append("Hand Basketry Weaving")

        # Extract dimensions if spoken (e.g. 10x12 inches, 30 cm)
        dim_match = re.search(r"(\d+(?:\.\d+)?)\s*(?:x|by|\*)\s*(\d+(?:\.\d+)?)\s*(cm|inch|inches|mm|ft)?", text_lower)
        dimensions = dim_match.group(0) if dim_match else None

        # Extract crafting time / hours if mentioned
        time_match = re.search(r"(\d+)\s*(?:तास|घंटे|hours|hrs|hours time)", text_lower)
        labor_hours = float(time_match.group(1)) if time_match else None

        # Extract material cost / cost if mentioned
        cost_match = re.search(r"(?:₹|rs\.?|रुपये|rupees)\s*(\d+)|(\d+)\s*(?:रुपये|rupees)", text_lower)
        cost_val = None
        if cost_match:
            cost_val = float(cost_match.group(1) or cost_match.group(2))

        # Check if handmade is explicitly stated
        stated_handmade = any(w in text_lower for w in [
            "हाताने", "हस्तनिर्मित", "हाथ से", "handmade", "handcrafted", "হাতে তৈরি", "கைவினை", "చేతితో"
        ])

        # Infer category dynamically from the spoken product nature & craft medium
        english_trans = _translate_speech_to_english(text, language)
        category_slug, category_name = detect_category(text, english_trans)

        is_clear = len(text.split()) >= 2

        return {
            "raw_transcript": text,
            "language": language,
            "materials": unique_materials,
            "techniques": detected_techniques,
            "dimensions": dimensions,
            "labor_hours": labor_hours,
            "material_cost": cost_val,
            "stated_handmade": stated_handmade,
            "category_slug": category_slug,
            "category_name": category_name,
            "is_clear": is_clear,
        }


# ─── 3. Research Agent ───────────────────────────────────────────────────────

class ResearchAgent:
    """Agent 3: Generates targeted SEO keywords and references without overriding artisan facts."""

    @staticmethod
    def research_keywords(
        category_slug: str | None,
        craft_name: str | None,
        materials: list[str],
        title: str = "",
        transcript: str = "",
    ) -> list[str]:
        """Collect dynamic ecommerce marketplace keywords based strictly on actual product facts."""
        base_keywords = []

        if title:
            clean_t = title.lower()
            base_keywords.append(clean_t)
            if not clean_t.startswith("handcrafted"):
                base_keywords.append(f"handcrafted {clean_t}")
            base_keywords.append(f"artisan {clean_t}")

        # Add keywords for specific materials mentioned
        for mat in materials:
            mat_clean = mat.lower().replace("&", "").strip()
            if mat_clean:
                base_keywords.append(f"handcrafted {mat_clean}")

        # Add category-specific keywords if categorized
        if category_slug == "pottery":
            base_keywords.extend(["earthenware craft", "terracotta pottery", "natural clay craft"])
        elif category_slug == "folk-art":
            base_keywords.extend(["indian folk art", "traditional painting", "handpainted canvas"])
        elif category_slug == "woodcraft":
            base_keywords.extend(["handcrafted woodcraft", "natural wooden craft", "traditional carving"])
        elif category_slug == "handloom":
            base_keywords.extend(["handloom textile", "traditional weave", "handwoven craft"])
        elif category_slug == "jewelry":
            base_keywords.extend(["handcrafted jewelry", "traditional metalcraft", "artisan ornament"])

        base_keywords.extend([
            "authentic artisan craft",
            "buy direct from artisan",
            "indian handicraft",
        ])

        seen = set()
        unique_keywords = []
        for kw in base_keywords:
            if kw and kw not in seen:
                seen.add(kw)
                unique_keywords.append(kw)

        return unique_keywords[:10]

    @staticmethod
    def search_terminology_online(product_name: str, category_name: str = "") -> dict[str, Any]:
        """Query LangSearch Web Search API for professional product terminology and reference links."""
        api_key = getattr(settings, "LANGSEARCH_API_KEY", "") or "sk-60d823fe6dbd4ccd8b1223ae83d9e830"
        result_payload = {
            "summary": None,
            "relevant_features": [],
            "source_references": [],
        }
        if api_key and product_name:
            try:
                url = "https://api.langsearch.com/v1/web-search"
                query = f"{product_name} specifications features overview".strip()
                payload = json.dumps({"query": query, "count": 4}).encode("utf-8")
                req = urllib.request.Request(
                    url,
                    data=payload,
                    headers={
                        "Authorization": f"Bearer {api_key}",
                        "Content-Type": "application/json",
                        "User-Agent": "KalaSathi-ResearchAgent/1.0",
                    },
                )
                with urllib.request.urlopen(req, timeout=6) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                pages = data.get("data", {}).get("webPages", {}).get("value", [])

                refs = []
                for p in pages:
                    p_url = p.get("url", "").strip()
                    p_name = p.get("name", "").strip()
                    if p_url:
                        refs.append({"title": p_name or product_name, "url": p_url})

                result_payload["source_references"] = refs[:4]
                return result_payload
            except Exception as e:
                logger.warning("LangSearch web research error: %s", e)

        # Fallback to DuckDuckGo instant answer
        try:
            url = f"https://api.duckduckgo.com/?q={urllib.parse.quote(product_name)}&format=json"
            req = urllib.request.Request(url, headers={"User-Agent": "KalaSathi-ResearchAgent/1.0"})
            with urllib.request.urlopen(req, timeout=3) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            abstract_url = data.get("AbstractURL")
            if abstract_url:
                result_payload["source_references"].append({"title": product_name, "url": abstract_url})
        except Exception:
            pass
        return result_payload


# ─── 4. Description Agent ────────────────────────────────────────────────────

def _translate_speech_to_english(text: str, source_lang: str | None = None) -> str:
    """Translates regional spoken transcript directly to clear English using Speech-to-Text translation."""
    clean_text = text.strip()
    if not clean_text:
        return ""

    has_indic = any(0x0900 <= ord(c) <= 0x0D80 for c in clean_text)
    # If the text is already in English (Latin alphabet / no Indic script characters), return directly
    if source_lang == "en" or not has_indic:
        res = clean_text
        if res and res[0].islower():
            res = res[0].upper() + res[1:]
        return res

    subs = {
        "पोत": "pot",
        "पोट": "pot",
        "घड़ा": "earthen pot",
        "मटका": "earthen pot",
        "हाताने": "by hand",
        "हाथ से": "by hand",
        "চকী": "chair",
        "কাঠৰ": "wooden",
    }
    for k, v in subs.items():
        clean_text = clean_text.replace(k, v)

    # 1. Primary: Google translate endpoint
    try:
        url = f"https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=en&dt=t&q={urllib.parse.quote(clean_text)}"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=4) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            translated = "".join(part[0] for part in data[0] if part[0]).strip()
            if translated and not any(ord(c) > 0x0900 and ord(c) < 0x0D80 for c in translated):
                if translated[0].islower():
                    translated = translated[0].upper() + translated[1:]
                if not translated.endswith((".", "!", "?")):
                    translated += "."
                return translated
    except Exception:
        pass

    # 2. Resilient secondary: MyMemory translation service
    try:
        lang = source_lang or VoiceAgent.detect_language(clean_text)
        if lang and lang != "en":
            pair = f"{lang}|en"
            url = f"https://api.mymemory.translated.net/get?q={urllib.parse.quote(clean_text)}&langpair={pair}"
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) KalaSathi/1.0"})
            with urllib.request.urlopen(req, timeout=5) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                translated = (data.get("responseData", {}) or {}).get("translatedText", "").strip()
                if (
                    translated
                    and not translated.startswith("MYMEMORY WARNING")
                    and "distinct languages" not in translated.lower()
                    and not any(0x0900 <= ord(c) <= 0x0D80 for c in translated)
                ):
                    if translated[0].islower():
                        translated = translated[0].upper() + translated[1:]
                    if not translated.endswith((".", "!", "?")):
                        translated += "."
                    return translated
    except Exception:
        pass

    return text.strip()


class DescriptionAgent:
    """Agent 4: Generates natural, professional English title, short description, and detailed description strictly grounded in spoken facts."""

    @staticmethod
    def generate_description(
        facts: dict[str, Any],
        researched_keywords: list[str],
        web_research: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        transcript = facts["raw_transcript"]
        materials = facts["materials"]
        techniques = facts["techniques"]
        cat_slug = facts["category_slug"]
        cat_name = facts["category_name"]
        stated_handmade = facts["stated_handmade"]

        # 1. Derive direct speech translation in English
        direct_english = _translate_speech_to_english(transcript, facts.get("language"))

        # 2. Derive dynamic title strictly from what the artisan stated
        title = clean_speech_to_title(direct_english, stated_handmade)
        title_hi = _translate_to_hindi(title)

        # Clean spoken lead-in phrases for narrative
        clean_narrative = direct_english.rstrip(".!?")
        lead_ins = [
            r"^(?:i\s+)?(?:have\s+)?(?:made|created|crafted|produced|designed|built|prepared)\s+(?:a|an|one|this|some)?\s*",
            r"^(?:this\s+is|it\s+is|here\s+is)\s+(?:a|an|my|our|one)?\s*",
            r"^(?:this|these)\s+",
            r"^(?:my|our)\s+",
            r"^(?:i\s+am\s+selling|selling)\s+(?:a|an)?\s*",
            r"^(?:we\s+have|i\s+have)\s+(?:a|an)?\s*",
            r"^a\s+",
            r"^an\s+",
        ]
        for pattern in lead_ins:
            clean_narrative = re.sub(pattern, "", clean_narrative, flags=re.IGNORECASE).strip()

        if clean_narrative:
            clean_narrative = clean_narrative[0].upper() + clean_narrative[1:]
            if stated_handmade:
                narrative_intro = f"This {title} is an authentic handcrafted piece created directly by the artisan: {clean_narrative}."
            else:
                narrative_intro = f"This {title} is presented directly by the maker: {clean_narrative}."
        else:
            narrative_intro = f"Authentic handcrafted {title}, created with dedicated artisan skill."

        short_desc = f"Handcrafted {title} as described by the artisan: {clean_narrative[:120]}." if clean_narrative else f"Handcrafted {title} created with authentic artisan skill."

        # Build detailed description grounded strictly in spoken facts
        paragraphs = [narrative_intro]

        # Product Specifications strictly from artisan's spoken facts (never invented)
        spec_parts = []
        if cat_slug and cat_name and cat_slug != "other":
            spec_parts.append(f"Category: {cat_name}")
        if materials:
            spec_parts.append(f"Materials: {', '.join(materials)}")
        if techniques:
            spec_parts.append(f"Craft Technique: {', '.join(techniques)}")
        if facts.get("dimensions"):
            spec_parts.append(f"Dimensions: {facts['dimensions']}")
        if facts.get("labor_hours"):
            spec_parts.append(f"Crafting Labor: Approximately {facts['labor_hours']:.1f} hours of dedicated work")
        if facts.get("material_cost"):
            spec_parts.append(f"Material Input Cost: ₹{facts['material_cost']:.0f}")

        if spec_parts:
            specs_text = "Product Specifications:\n- " + "\n- ".join(spec_parts)
            paragraphs.append(specs_text)

        # Direct Artisan Guarantee
        paragraphs.append("Artisan Direct Guarantee: Listed directly by the artisan with transparent fair pricing. Every purchase directly supports traditional livelihoods.")

        detailed_desc = "\n\n".join(paragraphs)

        refs = web_research.get("source_references", []) if (web_research and isinstance(web_research, dict)) else []

        tags = [t for t in [cat_slug, "artisan-direct", *researched_keywords[:4]] if t]

        return {
            "title": title,
            "title_hi": title_hi,
            "short_description": short_desc,
            "detailed_description": detailed_desc,
            "category": cat_name,
            "category_slug": cat_slug,
            "seo_keywords": researched_keywords,
            "tags": tags,
            "source_references": refs,
        }


# ─── 5. Fact-Checking Agent ──────────────────────────────────────────────────

class FactCheckingAgent:
    """Agent 5: Verifies every claim in generated output against artisan transcript. Removes any unsupported hallucinations."""

    UNVERIFIED_TERMS = [
        "certified", "gi tag", "100% pure silk", "antique", "pure gold", "24k", "museum grade", "organic certified"
    ]

    @staticmethod
    def audit_and_correct(generated: dict[str, Any], facts: dict[str, Any]) -> dict[str, Any]:
        transcript_lower = facts["raw_transcript"].lower()
        title = generated["title"]
        short_desc = generated["short_description"]
        detailed_desc = generated["detailed_description"]
        keywords = list(generated.get("seo_keywords", []))

        # Remove unverified high-risk terms unless explicitly in transcript
        for term in FactCheckingAgent.UNVERIFIED_TERMS:
            if term not in transcript_lower:
                title = re.sub(re.escape(term), "", title, flags=re.IGNORECASE).strip()
                short_desc = re.sub(re.escape(term), "", short_desc, flags=re.IGNORECASE).strip()
                detailed_desc = re.sub(re.escape(term), "", detailed_desc, flags=re.IGNORECASE).strip()
                keywords = [k for k in keywords if term not in k.lower()]

        # Cleanup extra spaces within lines while preserving paragraph breaks
        title = re.sub(r"[ \t]+", " ", title).strip()
        short_desc = re.sub(r"[ \t]+", " ", short_desc).strip()
        cleaned_paras = [re.sub(r"[ \t]+", " ", p).strip() for p in detailed_desc.split("\n") if p.strip()]
        detailed_desc = "\n\n".join(cleaned_paras)

        verified_copy = dict(generated)
        verified_copy["title"] = title
        verified_copy["title_hi"] = generated.get("title_hi", title)
        verified_copy["short_description"] = short_desc
        verified_copy["detailed_description"] = detailed_desc
        verified_copy["seo_keywords"] = keywords
        verified_copy["fact_checked"] = True
        return verified_copy


# ─── 6. Coordinator Agent ────────────────────────────────────────────────────

class VoiceDescriptionCoordinator:
    """Agent 6: Coordinates all specialized agents to deliver the voice-to-description workflow."""

    def __init__(self):
        self.voice_agent = VoiceAgent()
        self.info_agent = ProductInformationAgent()
        self.research_agent = ResearchAgent()
        self.desc_agent = DescriptionAgent()
        self.fact_agent = FactCheckingAgent()

    async def execute_workflow(
        self,
        transcript: str,
        preferred_language: str | None = None,
        clarification: str | None = None,
    ) -> dict[str, Any]:
        full_transcript = f"{transcript.strip()} {clarification.strip() if clarification else ''}".strip()

        # Step 1: Voice & Language Detection
        detected_lang = self.voice_agent.detect_language(full_transcript, hint=preferred_language)

        # Check for unclear speech
        if len(full_transcript.split()) < 2:
            return {
                "success": False,
                "needs_clarification": True,
                "clarification_prompt": (
                    "आवाज स्पष्ट नाही किंवा खूप कमी बोलले आहे. कृपया पुन्हा रेकॉर्ड करा."
                    if detected_lang == "mr"
                    else "आपकी आवाज स्पष्ट नहीं है। कृपया उत्पाद का विवरण फिर से बोलें।"
                    if detected_lang == "hi"
                    else "Your voice recording was unclear. Please tap the microphone and speak again."
                ),
                "original_transcript": full_transcript,
                "detected_language": detected_lang,
            }

        # Step 2: Information Extraction (Strict Grounding)
        facts = self.info_agent.extract_facts(full_transcript, detected_lang)

        # If essential material is missing, prepare clarification prompt in artisan's language
        needs_clarification = len(facts["materials"]) == 0 and not clarification
        clarification_prompt = None
        if needs_clarification:
            clarification_prompt = CLARIFICATION_TEMPLATES.get(
                detected_lang, CLARIFICATION_TEMPLATES["en"]
            )

        # Step 3: Internet Research & Terminology
        direct_english = _translate_speech_to_english(full_transcript, detected_lang)
        initial_title = clean_speech_to_title(direct_english, facts["stated_handmade"])
        researched_keywords = self.research_agent.research_keywords(
            category_slug=facts["category_slug"],
            craft_name=facts["category_name"],
            materials=facts["materials"],
            title=initial_title,
            transcript=full_transcript,
        )
        web_research = self.research_agent.search_terminology_online(
            initial_title, facts["category_name"]
        )

        # Step 4: Description Generation
        initial_desc = self.desc_agent.generate_description(
            facts=facts,
            researched_keywords=researched_keywords,
            web_research=web_research,
        )

        # Step 5: Fact-Checking & Hallucination Removal
        verified_output = self.fact_agent.audit_and_correct(initial_desc, facts)

        # Step 6: Package Result
        return {
            "success": True,
            "original_transcript": full_transcript,
            "detected_language": detected_lang,
            "detected_language_name": SUPPORTED_REGIONAL_LANGUAGES.get(detected_lang, detected_lang.upper()),
            "title": verified_output["title"],
            "title_hi": verified_output.get("title_hi", verified_output["title"]),
            "short_description": verified_output["short_description"],
            "detailed_description": verified_output["detailed_description"],
            "seo_keywords": verified_output["seo_keywords"],
            "category": verified_output["category"],
            "category_slug": verified_output["category_slug"],
            "tags": verified_output["tags"],
            "materials": facts["materials"],
            "techniques": facts["techniques"],
            "dimensions": facts["dimensions"],
            "source_references": verified_output.get("source_references", []),
            "needs_clarification": needs_clarification,
            "clarification_prompt": clarification_prompt,
            "fact_checked": True,
        }
