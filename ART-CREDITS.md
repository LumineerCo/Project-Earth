# Project Earth • 3D art credits

**LumineerCo • Noida and The First Crossing • 0.4.1 • 15 December 2026**

Artwork in this build is bundled for offline use. The links below identify the sources of the assets. The licenses apply to the named contributions.

## Noida map and weather

Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The simplified, reprojected, clipped database is distributed under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). [Download the derived data](https://raw.githubusercontent.com/LumineerCo/Project-Earth/production/nova-city/game-client/sector/noida.json) or use [the transformation script](https://github.com/LumineerCo/Project-Earth/blob/production/nova-city/game-client/tools/build_sector.py). Source coordinates use WGS84. District coordinates use UTM zone 43N with a local origin. Estimated widths, floor counts, the station set, train animation, fictional stores, interior and character stories are part of the game reconstruction. No endorsement or survey accuracy is implied.

The optional forecast sample is from [Open-Meteo](https://open-meteo.com/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The game rounds temperatures and groups weather codes into effects. No live forecast is bundled. Recheck the [API terms](https://open-meteo.com/en/terms) before any commercial or public deployment. The free endpoint is intended for non-commercial evaluation.

## Characters

The clothed people in Courier.glb, Mira.glb, Local.glb, Atlas.glb, Skye.glb, Aman.glb and Kavya.glb were fitted from the [MakeHuman base mesh, targets and weights](https://github.com/makehumancommunity/makehuman/tree/master/makehuman/data) and the [MakeHuman CC0 system assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). See the [MakeHuman asset license](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.ASSETS.md) and [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Contributions include Manuel Bastioni, Data Collection AB, Joel Palmius, Jonas Hauquier and the MakeHuman community.

The fitted adult characters combine the base, body targets, casual suits, shoes, hair, brows, low-poly eyes and skin materials. Clothing hides covered geometry. Aman and Kavya have 78-joint rigs. The other exported meshes use a reduced 13-joint skeleton, fitted weights, resized textures and original procedural movement. The MakeHuman application is not distributed with the game.

## Fox

[Fox, Khronos glTF Sample Assets](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox) • [source notices](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/Models/Fox/README.md) • [license file](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/Models/Fox/LICENSE.md).

- PixelMannen, 2014, original model released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- © 2014 tomkranis, rigging and animation under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- © 2017 Asobo Studio and scurest, glTF conversion under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The source GLB is bundled unchanged in the project. Godot imports it, changes the on-screen scale, loops the walk animation and moves instances along paths. No endorsement is implied.

## Materials and sky

The following scans are from [Poly Haven](https://polyhaven.com/license) under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The project uses resized WebP textures, selected foliage cutouts, and a converted panorama. Road and slab surfaces include normal maps.

| Local material | Original asset |
|---|---|
| Road | [Asphalt 02](https://polyhaven.com/a/asphalt_02) |
| Pavement and water relief | [Concrete Pavement](https://polyhaven.com/a/concrete_pavement) |
| Exterior walls | [Brick Wall 005](https://polyhaven.com/a/brick_wall_005) and [Grey Plaster](https://polyhaven.com/a/grey_plaster) |
| Roof and dock | [Clay Roof Tiles](https://polyhaven.com/a/clay_roof_tiles) and [Wood Planks](https://polyhaven.com/a/wood_planks) |
| Ground | [Grass Ground](https://polyhaven.com/a/grass_ground), [Sand 01](https://polyhaven.com/a/sand_01) and [Rock Face 03](https://polyhaven.com/a/rock_face_03) |
| Bark and leaves | [Bark Brown 02](https://polyhaven.com/a/bark_brown_02), [Tree Small 02](https://polyhaven.com/a/tree_small_02) and [Pine Tree 01](https://polyhaven.com/a/pine_tree_01) |
| Sky | [Kloofendal 48d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) |

## Original work and engine

The three-wheeler, Solstice and Voyager vehicles, gull, deer, ferry, sailing boats and tree geometry were built for Project Earth. The game also generates the buildings, shore, ridges, lighting, controls, footsteps and notification sound. Godot Engine licenses and component notices are accessible from Credits. Desktop and web packages also contain Godot-Notices.txt.
