"""HTTP transport for Universal Content Factory & Style Registry."""

from __future__ import annotations

import urllib.parse
from typing import Any


def content_styles_get(app, tenant_id: str, path: str, query: dict) -> tuple[bool, Any, int]:
    """Handles GET /api/v1/content-styles/...

    Returns (handled, payload, http_status) so callers can propagate 404 etc.
    Seed is NOT triggered here — read-only view of already-seeded presets.
    """
    if path in ("/api/v1/content-styles/presets", "/api/v1/content-styles"):
        category = query.get("category", [None])[0]
        presets = app.db.list_content_style_presets(tenant_id, category=category)
        return True, {"presets": presets, "total": len(presets)}, 200

    if path.startswith("/api/v1/content-styles/presets/"):
        raw_id = path.split("/api/v1/content-styles/presets/", 1)[1]
        # Percent-decode path segment so e.g. %3A is recognised as ":"
        style_id = urllib.parse.unquote(raw_id)
        preset = app.db.get_content_style_preset(tenant_id, style_id)
        if not preset:
            return True, {"_error": ("preset_not_found", f"Style preset '{style_id}' not found")}, 404
        return True, {"preset": preset}, 200

    if path == "/api/v1/content-styles/categories":
        presets = app.db.list_content_style_presets(tenant_id)
        categories: dict[str, int] = {}
        for p in presets:
            cat = p.get("category", "General")
            categories[cat] = categories.get(cat, 0) + 1
        return True, {"categories": categories, "total_categories": len(categories), "total_presets": len(presets)}, 200

    return False, None, 404


def content_styles_post(
    app, principal, tenant_id: str, path: str, body: dict, query: dict, idem_key: str
) -> tuple[bool, Any, int]:
    """Handles POST /api/v1/content-styles/..."""
    if path == "/api/v1/content-styles/creative-briefs":
        brief_id = str(body.get("id", "")).strip()
        style_id = str(body.get("style_id", "")).strip()
        title = str(body.get("title", "")).strip()

        # Raise ValueError so api.py catches it and returns the standard
        # {"error":{"code","message"},"request_id"} error envelope (P2 thread AM).
        if not brief_id or not style_id or not title:
            raise ValueError("brief_id, style_id, and title are required")

        # Verify that the referenced style preset exists.
        preset = app.db.get_content_style_preset(tenant_id, style_id)
        if not preset:
            return True, {"_error": ("preset_not_found", f"Style preset '{style_id}' not found")}, 404

        # Idempotency: if the brief already exists under this key, return it (P2 thread _0).
        if idem_key:
            existing = app.db.get_creative_brief_by_idem_key(tenant_id, idem_key)
            if existing:
                return True, {"creative_brief": existing, "applied_style": preset}, 200

        # Collect all schema-supported optional fields (P2 thread QT).
        objective = str(body.get("objective", "")).strip()
        brand_id = str(body.get("brand_id", "")).strip()
        target_audience = str(body.get("target_audience", "")).strip()
        language = str(body.get("language", "en")).strip() or "en"
        topic_keywords = body.get("topic_keywords") or []
        requirements = body.get("requirements") or {}

        # Use principal.name as actor — key_id is a shared token identifier, not
        # a human-readable identity (P2 thread AZ).
        actor = principal.name

        brief = app.db.create_creative_brief(
            tenant_id, brief_id, style_id, title,
            objective=objective,
            brand_id=brand_id,
            target_audience=target_audience,
            language=language,
            topic_keywords=topic_keywords,
            requirements=requirements,
            created_by=actor,
            idem_key=idem_key,
        )

        # Emit audit event for the mutation (P2 thread AZ).
        app.db.audit(tenant_id, actor, "creative_brief.create", "creative_brief", brief_id,
                     {"style_id": style_id, "title": title[:200], "brand_id": brand_id or None})

        return True, {"creative_brief": brief, "applied_style": preset}, 201

    return False, None, 404
