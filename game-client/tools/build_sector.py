"""Build the offline ODbL extract from a local OSM XML map. Requires pyproj and shapely."""
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

from pyproj import Transformer
from shapely.geometry import box, LineString, Polygon

BBOX = [77.372, 28.621, 77.391, 28.635]
CLIP = [-885, -690, 885, 720]
ORIGIN = [77.3811, 28.628]
WIDTH = dict(motorway=13, trunk=11, primary=10, secondary=8.4, tertiary=8,
             residential=7, service=5, steps=2, footway=2, path=2.5)
ZONE = box(*CLIP)
PROJECT = Transformer.from_crs(4326, 32643, always_xy=True)
X0, Y0 = PROJECT.transform(*ORIGIN)


def convert(n):
    x, y = PROJECT.transform(float(n.get('lon')), float(n.get('lat')))
    return round(x-X0, 3), round(Y0-y, 3)


def points(geometry):
    return [[round(x, 3), round(y, 3)] for x, y in geometry.coords]


def pieces(feature, kind):
    if feature.is_empty:
        return
    if feature.geom_type == kind:
        yield feature
    elif hasattr(feature, 'geoms'):
        for child in feature.geoms:
            yield from pieces(child, kind)


def build(xml):
    root = ET.parse(xml).getroot()
    nodes = {n.get('id'): convert(n) for n in root.findall('node')}
    result = dict(license="© OpenStreetMap contributors, ODbL 1.0",
                  attribution="https://www.openstreetmap.org/copyright",
                  epsg=32643, origin_lonlat=ORIGIN, bbox=BBOX, clip=CLIP,
                  roads=[], buildings=[], rail=[], parks=[])
    for way in root.findall('way'):
        tags = {t.get('k'): t.get('v') for t in way.findall('tag')}
        line = [nodes[n.get('ref')] for n in way.findall('nd')]
        if len(line) < 2:
            continue
        if tags.get('highway') or (tags.get('railway') == 'subway' and tags.get('name') == 'Blue Line'):
            key = tags.get('highway')
            for fragment in pieces(LineString(line).intersection(ZONE), 'LineString'):
                if fragment.length < 1:
                    continue
                pts = points(fragment.simplify(.22))
                if key:
                    width = WIDTH.get(key, 5.5)
                    if tags.get('name') == 'Electronic City Metro Station Road':
                        width = 9.5
                    result['roads'].append([width, pts])
                else:
                    result['rail'].append(pts)
        elif len(line) >= 4 and line[0] == line[-1]:
            green = tags.get('leisure') == 'park' or tags.get('landuse') in ['grass', 'forest', 'recreation_ground']
            if not tags.get('building') and not green:
                continue
            poly = Polygon(line).buffer(0).intersection(ZONE).simplify(.12)
            for p in pieces(poly, 'Polygon'):
                if p.area < 9:
                    continue
                ring = points(p.exterior)[:-1]
                if green:
                    result['parks'].append(ring)
                else:
                    raw = tags.get('building:levels', '')
                    levels = int(raw) if raw.isdigit() else 0
                    result['buildings'].append([min(30, levels), ring])
    return result


if __name__ == '__main__':
    district = build(sys.argv[1])
    path = Path(__file__).resolve().parents[1] / "sector" / "noida.json"
    path.write_text(json.dumps(district, separators=(',', ':'))+'\n')
    for name in ('roads', 'buildings', 'rail', 'parks'):
        print(name, len(district[name]))
