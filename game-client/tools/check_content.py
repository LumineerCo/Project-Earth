"""Validate the runtime catalog and existing city/shop schemas before boot."""
import json
import math
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / "data"
records = {p.relative_to(DATA).as_posix(): json.loads(p.read_text(encoding="utf-8"))
           for p in sorted(DATA.rglob("*.json"))}


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def unique(rows, field, context):
    values = [row[field] for row in rows]
    require(all(isinstance(v, str) and v.strip() for v in values), f"Blank {field} in {context}")
    require(len(set(values)) == len(values), f"Duplicate {field} in {context}")
    return set(values)


for name, document in records.items():
    if name.startswith("cities/"):
        require(document["city_id"] and document["city_name"], f"Missing city identity in {name}")
        unique(document["districts"], "district_id", name)
    elif name.startswith("shops/"):
        require(document["city_id"], f"Missing city for {name}")
        unique(document["shops"], "shop_id", name)
        for shop in document["shops"]:
            require(shop["shop_name"] and len(shop["position"]) == 3, shop["shop_id"])
            unique(shop["inventory"], "item_id", shop["shop_id"])
            for item in shop["inventory"]:
                require(0 <= item["stock"] <= item["max_stock"] and item["base_price"] > 0,
                        f"Stock or price invalid in {shop['shop_id']}")
    elif name.split("/")[0] in {"vehicles", "jobs", "items", "countries"}:
        for row in document if isinstance(document, list) else [document]:
            require(row["id"] and row["name"], name)
            if name.startswith("vehicles/"):
                require(row["type"], name)

catalog = records["campaign/islands.json"]
require([r["name"] for r in catalog["regions"]] ==
        ["Nova City", "Harbor Bay", "Summit Peak", "Greenfield"], "Region save indices changed")
places = set(catalog["places"]) | {"landmark"}
require(len(catalog["residents"]) == len(set(catalog["residents"])) == 8, "Resident IDs")
require(len(catalog["wildlife"]) == 4 and all(len(birds) == 5 for birds in catalog["wildlife"])
        and len(set(sum(catalog["wildlife"], []))) == 20, "Wildlife journal")
for region in catalog["regions"]:
    points = region["points"]
    require(set(points) == places, f"Missing service in {region['name']}")
    for key, point in points.items():
        require(len(point) == 2 and all(abs(x) <= 58 for x in point), key)
        require(all(math.dist(point, other) > 8.4 for k, other in points.items() if k != key),
                f"Overlapping service radii in {region['name']}")
require(unique(catalog["jobs"], "job_id", "career board") ==
        {"parcel", "repair", "survey", "taxi"}, "Job rules missing")
for job in catalog["jobs"]:
    require(job["base_pay"] > 0 and job["goals"] and set(job["goals"]) <= places,
            job["job_id"])
market = next(shop for shop in records["shops/nova_city_shops.json"]["shops"]
              if shop["shop_id"] == "grocery_old_town_01")
for code in ("water_bottle", "bread", "milk"):
    require(any(row["item_id"] == code for row in market["inventory"]), code)
    require((DATA / "items" / f"{code}.tres").is_file(), f"Missing inventory resource {code}")

print(f"CONTENT COMPLETE • {len(records)} JSON files • {len(places) * 4} service points")
