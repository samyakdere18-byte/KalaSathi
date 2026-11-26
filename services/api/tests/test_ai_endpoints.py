"""Unit and integration tests for Backend API AI endpoints & draft saving."""
import pytest
from httpx import AsyncClient
from PIL import Image
import io


@pytest.mark.asyncio
async def test_ai_provider_capabilities(client: AsyncClient):
    res = await client.get("/api/v1/ai/providers")
    assert res.status_code == 200
    data = res.json()
    assert "supported_languages" in data
    assert len(data["supported_languages"]) == 12
    assert "providers" in data


@pytest.mark.asyncio
async def test_ai_transcribe_and_unsupported_language(client: AsyncClient):
    # 1. Supported language (Marathi)
    res = await client.post("/api/v1/ai/transcribe", data={"language": "mr"})
    assert res.status_code == 200
    data = res.json()
    assert data["language"] == "mr"
    assert len(data["transcript"]) > 5

    # 2. Unsupported language gives 400
    res_bad = await client.post("/api/v1/ai/transcribe", data={"language": "spanish"})
    assert res_bad.status_code == 400
    assert "not supported" in res_bad.json()["detail"]


@pytest.mark.asyncio
async def test_ai_catalog_missing_specifications(client: AsyncClient):
    # Voice note with missing specifications
    res = await client.post(
        "/api/v1/ai/catalog",
        json={"transcript": "मी एक सुंदर वस्तू बनवली आहे.", "language": "mr"},
    )
    assert res.status_code == 503
    assert "AI catalog generation is unavailable" in res.json()["detail"]


@pytest.mark.asyncio
async def test_ai_synthesize_speech(client: AsyncClient):
    res = await client.post(
        "/api/v1/ai/synthesize",
        json={"text": "उत्पाद विवरण", "language": "hi"},
    )
    assert res.status_code == 200
    data = res.json()
    assert data["format"] == "audio/wav"
    assert len(data["audio_base64"]) > 50


@pytest.mark.asyncio
async def test_generate_variations_does_not_report_original_as_processed(
    client: AsyncClient, monkeypatch
):
    from app.utils import image_studio

    async def processing_failure(*args, **kwargs):
        raise RuntimeError("image processor unavailable")

    monkeypatch.setattr(image_studio, "process_and_generate_10_variations", processing_failure)
    image_bytes = io.BytesIO()
    Image.new("RGB", (8, 8), color="orange").save(image_bytes, format="PNG")
    response = await client.post(
        "/api/v1/ai/generate-variations",
        files={"file": ("craft.png", image_bytes.getvalue(), "image/png")},
    )

    assert response.status_code == 503
    assert "No variations were created" in response.json()["detail"]


@pytest.mark.asyncio
async def test_save_product_draft_with_translations_and_images(client: AsyncClient):
    # 1. Login as artisan
    artisan_phone = "+919800000001"
    await client.post("/api/v1/auth/otp/send", json={"phone": artisan_phone, "role": "artisan"})
    verify_res = await client.post(
        "/api/v1/auth/otp/verify",
        json={"phone": artisan_phone, "code": "123456", "name": "Sunita Bai", "language": "mr"},
    )
    assert verify_res.status_code == 200
    token = verify_res.json()["access_token"]
    artisan_headers = {"Authorization": f"Bearer {token}"}

    # 2. Save in-progress product as a draft with voice transcript and 12-lang translations
    draft_payload = {
        "title_en": "Draft Terracotta Pitcher",
        "description_en": "Draft description in progress",
        "title_hi": "कच्चा टेराकोटा घड़ा",
        "description_hi": "प्रगति में विवरण",
        "material": "Riverbed Clay",
        "technique": "Wheel Throwing",
        "price": 450.0,
        "stock": 1,
        "status": "draft",
        "voice_transcript": "हा मातीचा सुंदर पाण्याचा घडा आहे.",
        "ai_generated": True,
        "images": [
            {"url": "https://images.unsplash.com/photo-1578749556568-bc2c40e68b61?w=600", "is_primary": True}
        ],
        "translations": [
            {"language": "mr", "title": "हातमातीचे पाण्याचे भांडे", "description": "नैसर्गिक मातीचे भांडे."},
            {"language": "hi", "title": "टेराकोटा जलपात्र", "description": "प्राकृतिक मिट्टी से बना पात्र।"},
        ],
    }

    res = await client.post("/api/v1/products", json=draft_payload, headers=artisan_headers)
    assert res.status_code == 201
    product = res.json()
    assert product["status"] == "draft"
    assert product["title_en"] == "Draft Terracotta Pitcher"
    assert product["voice_transcript"] == "हा मातीचा सुंदर पाण्याचा घडा आहे."
    assert len(product["images"]) == 1
    assert len(product["translations"]) == 2


@pytest.mark.asyncio
async def test_voice_description_agent_dynamic_watch_not_clay_pot(client: AsyncClient):
    payload = {
        "transcript": "my watch with black colour",
    }
    res = await client.post("/api/v1/ai/voice-description-agent", json=payload)
    assert res.status_code == 200
    data = res.json()
    assert data["title"] == "Black Watch"
    # Watches are not pottery and should be handled gracefully without forcing jewelry
    assert data["category_slug"] != "pottery"
    assert "clay" not in data["title"].lower()
    for kw in data["seo_keywords"]:
        assert "pottery" not in kw.lower()


@pytest.mark.asyncio
async def test_voice_description_multilingual_and_dynamic_categories(client: AsyncClient):
    # 1. Wooden Chair in Marathi -> Woodcraft
    res_chair = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "हे लाकडाची मजबूत खुर्ची आहे", "preferred_language": "mr"},
    )
    assert res_chair.status_code == 200
    d_chair = res_chair.json()
    assert d_chair["detected_language"] == "mr"
    assert "Chair" in d_chair["title"]
    assert d_chair["category_slug"] == "woodcraft"

    # 2. Leather Laptop Cover in Bengali -> gracefully Uncategorized (never falsely forced to handloom)
    res_laptop = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "এটি একটি সুন্দর চামড়ার ল্যাপটপ কভার", "preferred_language": "bn"},
    )
    assert res_laptop.status_code == 200
    d_laptop = res_laptop.json()
    assert d_laptop["detected_language"] == "bn"
    assert "Laptop Cover" in d_laptop["title"]
    assert d_laptop["category_slug"] != "handloom"

    # 3. Umbrella in Tamil -> gracefully Uncategorized (never falsely forced to jewelry)
    res_umbrella = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "இது ஒரு அழகான நீல நிற குடை", "preferred_language": "ta"},
    )
    assert res_umbrella.status_code == 200
    d_umb = res_umbrella.json()
    assert d_umb["detected_language"] == "ta"
    assert "Umbrella" in d_umb["title"]
    assert d_umb["category_slug"] != "jewelry"

    # 4. Assamese language detection and chair classification -> Woodcraft
    res_as = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "এইটো এটা ধুনীয়া কাঠৰ চকী"},
    )
    assert res_as.status_code == 200
    d_as = res_as.json()
    assert d_as["detected_language"] == "as"
    assert "Chair" in d_as["title"]
    assert d_as["category_slug"] == "woodcraft"


@pytest.mark.asyncio
async def test_dynamic_product_categorization_and_grounded_voice(client: AsyncClient):
    # A. Bamboo basket in Marathi -> dynamically woodcraft
    res_basket = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "मी हा बांबूची सुंदर फळांची टोपली हाताने विणून बनवली आहे", "preferred_language": "mr"},
    )
    assert res_basket.status_code == 200
    d_basket = res_basket.json()
    assert d_basket["category_slug"] == "woodcraft"
    assert "Bamboo" in d_basket["title"] or "Basket" in d_basket["title"]
    assert "Bamboo" in d_basket["materials"]
    assert "Hand Basketry Weaving" in d_basket["techniques"]

    # B. Paithani Saree in Hindi -> dynamically handloom
    res_saree = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "यह शुद्ध रेशम की पैठणी साड़ी है जिसे हथकरघा पर बुना गया है", "preferred_language": "hi"},
    )
    assert res_saree.status_code == 200
    d_saree = res_saree.json()
    assert d_saree["category_slug"] == "handloom"
    assert "Silk" in d_saree["materials"] or "Paithani Silk" in d_saree["materials"]
    assert "Handloom Weaving" in d_saree["techniques"]

    # C. Dokra brass craft in English -> dynamically jewelry/metalcraft
    res_dokra = await client.post(
        "/api/v1/ai/voice-description-agent",
        json={"transcript": "This is a handmade Dokra bell metal elephant figurine using traditional lost wax casting."},
    )
    assert res_dokra.status_code == 200
    d_dokra = res_dokra.json()
    assert d_dokra["category_slug"] == "jewelry"
    assert "Bell Metal (Dhokra)" in d_dokra["materials"]
    assert "Lost-Wax Casting (Dhokra)" in d_dokra["techniques"]


@pytest.mark.asyncio
async def test_product_specific_dynamic_pricing_search(client: AsyncClient):
    # Search dynamic pricing for specific product (e.g. handmade bamboo basket)
    res = await client.post(
        "/api/v1/ai/dynamic-pricing-agent",
        json={
            "title": "Handmade Bamboo Fruit Basket",
            "category_slug": "woodcraft",
            "material": "Bamboo",
            "material_cost": 80.0,
            "labor_hours": 3.0,
            "hourly_rate": 85.0,
        },
    )
    assert res.status_code == 200
    data = res.json()
    assert data["success"] is True
    assert data["recommended_price"] is not None
    assert data["recommended_price"] > 0
    # Cost floor must be protected: material 80 + labor 255 = 335 + profit > 335
    assert data["recommended_price"] >= 335
