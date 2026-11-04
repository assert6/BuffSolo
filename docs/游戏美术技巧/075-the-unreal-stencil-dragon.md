# The Unreal Stencil Dragon

I created this example project for a Tech Art Class I gave for SAE School Australia (but gave the class later also at [Enjmin](https://simont.de//projects/simont_content/assets/logo_enjmin.png), [Nord University](https://simont.de//projects/simont_content/assets/logo_nord.png), [Howest](https://simont.de//projects/simont_content/assets/logo_howest.png) & [Vertex School](https://simont.de//projects/simont_content/assets/logo_vertexschool.png)).

It is an extension of my previous project called [“One Shader to Rule them All”](https://www.artstation.com/artwork/4XLk04). The basic idea of both projects: (Almost) all materials are based on only one (super duper) shader to speed up the creation of vfx materials. In addition I wanted to learn more about stencil buffers and challenged me by making a magical card with a little interior inside and a dragon being able to peek out of the card.

🔍 [Details about Class Structure, Student Feedback, Price, …](https://simont.de/tech-art-course/)\
🔗 **[Project & Breakdown on Artstation](https://www.artstation.com/artwork/g0g8bP)**\
💾 **[Download Project Files](https://simonschreibt.gumroad.com/l/rshvd)\
📑 [Visit WIP Thread](https://realtimevfx.com/t/simon-trumpler-vfx-sketchbook/4177/314)**

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/beauty_01_audio.mp4)

*[Sound by Daniel Hawk](https://twitter.com/DanIeLcanariass)*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/beauty_02.mp4)

*Idle state to show off the dragon peeking out of the card and sparkles & trails which have their origin “inside” the card and can extend into the “outside”.*

# Breakdown

[![](https://simonschreibt.de/wp-content/uploads/2023/02/example_super_duper_01-1024x480.png)](https://simonschreibt.de/wp-content/uploads/2023/02/example_super_duper_01.png)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_flame_01.mp4)

*The use of UV Distortion for fire was inspired by the work of Johan Karlsson: https://realtimevfx.com/t/sketch-10-jqarlsson/4235/16*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_splineGeo_01.mp4)

*For a quick setup for these swoosh-trails, I’ve made a Blueprint allowing me to deform a tesselated plane via spline.*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_standard_approach_01.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_standard_approach_02.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_01.mp4)

*This idea was inspired by the Portal from Chris Murphy: https://youtu.be/WzeeXMcui_0*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_02.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_03.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_04.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_05.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_simon_approach_06.mp4)

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_particleGate_01.mp4)

*Tutorial about the displayed particle gate: https://youtu.be/h_t0c2J8bBE*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_lazyAim_01.mp4)

*The updating is all done via Blueprint events which are called from the sequencer.*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_evolution_01.mp4)

*A small overview about the many iterations I did for this effect. More details in my WIP thread: <https://realtimevfx.com/t/simon-trumpler-vfx-sketchbook/4177/314>*

[Video](https://simonschreibt.de/wp-content/uploads/2023/02/example_prototype_01.mp4)

Thank you for looking at my breakdown! I hope you liked it :)\

Have a great day,\
Simon

# Sources & Inspiration

## 3rd Party Meshes

Quadruped Fantasy Creatures: <https://www.unrealengine.com/marketplace/en-US/product/7f7775996f7442b187f6fa510ec9d289?sessionInvalidated=true>\
Infinity Blade Grass Lands: <https://www.unrealengine.com/marketplace/en-US/product/infinity-blade-plain-lands>

## 3rd Part Textures

Noise Textures by Luos: <https://luos.gumroad.com/l/bouSt>\
Noise Textures by Niels Dewitte: <https://www.nielsdewitte.be/index.php?page=Pages%2FVFExtra.php>\
Noise Textures by 1MAFX: <https://1mafx.gumroad.com/l/14Noise>\
Stylized Meadow Grass: <https://www.texturecan.com/details/287/>\
Sandy Trail: <https://www.texturecan.com/details/265/>\
Sky Photo by Dewang Gupta: <https://unsplash.com/photos/aATI6lXTPqE>

## Inspiration

Spline Meshes: <https://www.youtube.com/watch?v=eKIiWa19EMI>\
Getting Started with Technical Art in Unreal Engine 4 with Chris Murphy: <https://youtu.be/WzeeXMcui_0>\
Card VFX by Silver Yuan: <https://www.artstation.com/artwork/L3d6Yr>\
Card VFX by Silver Yuan: <https://www.artstation.com/artwork/9mvAky>\
Card VFX by Silver Yuan: <https://www.artstation.com/artwork/3oA9YA>\
UV Distortion for Fire by jqarlsson: <https://realtimevfx.com/t/sketch-10-jqarlsson/4235/16>\
Impact by Yuqing Shi: <https://twitter.com/Lasphir/status/1618298181154115585>\
Fire Impact by wan qi: <https://www.artstation.com/artwork/WK5JYQ>\
Portal by Lyle Yang: <https://www.artstation.com/artwork/nE5WL6>\
Portal by Vfx_haley: <https://www.artstation.com/artwork/8wg2aq>\
Card Portal by cgHow: <https://www.artstation.com/artwork/lRldJo>\
Card by Anton Sjöholm: <https://www.artstation.com/artwork/OokRVK>\
Dragon Breath by Nazar Kosteikov: <https://www.artstation.com/artwork/Arleo5>\
Dragon Breath by Tyler Bradley: <https://www.artstation.com/artwork/oVmmJ>\
Fire Impact by semen almashev: <https://www.artstation.com/artwork/Len4aK>\
Lost Ark Monster Kaishtter Skill FX: <https://www.youtube.com/watch?v=5Cnvc7J69DY>\
Unreal Engine 4 – Dragon Breath Fire Effect: <https://www.youtube.com/watch?v=LYfOtb0UUcQ>\
Dragon Breath Making of – YouTube: <https://www.youtube.com/watch?v=kXup89pfpkk>\
Game of Thrones – Season 7 \| Breakdown Reel \| Image Engine VFX: <https://youtu.be/o-FWbHExno4?t=37>
