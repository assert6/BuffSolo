# The Four Vertex Volume

This article was updated. Jump to [Update 4](#update4).

Hey lovely people!

I learned this little trick from a former co-worker and since I saw it the first time I just knew that I must-must-must make a little article about it!

# Glow

So, I build a little Unreal demo scene (which you can [download here](https://cloud.simont.de/index.php/s/6N7LEnXNk3cA7ig)) and as you can see, it’s a nice little **asymmetric** volumetric glow.

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01-1.mp4)

Now, you may think this is a little volume-shader interpreting an SDF or maybe a geometry with Fresnel to give it soft edges (read more about [alternative solutions below](#alternatives)). But no! It’s in fact just **one** little plane with only **four** vertices and a simple radial gradient as alpha. The trick is:

1.  The plane is always oriented toward the camera like a billboard
2.  One vertex of the plane is being pushed upward, depending on the camera view. If we’re looking from above, the vertex is not offset at all. But if we look from the side, the vertex is pushed up in the air.

Here is a visualization how the plane is deformed. On the **left**, a simple wireframe-texture shows the structure of our plane and on the **right** you can see that only the upper vertex is allowed to move because all others are masked out via Vertex Color.

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01_debugView-1.mp4)

Yes, looking at the debug-visualization, we can see that there is a little “flippity flip” problem when the camera is looking from above, but since we’re using a very simple radial gradient as alpha it’s not visible in the final version.

Apart from that little issue, I just love how simple this trick is and how it still gives the impression of a simple volume! 💘

As mentioned, you can [download the Unreal project](https://cloud.simont.de/index.php/s/6N7LEnXNk3cA7ig), but here is the mesh & material for a quick preview:

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01_mesh-983x1024.png)](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01_mesh.png)

</div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01_material-1024x404.png)](https://simonschreibt.de/wp-content/uploads/2023/04/glow_01_material.png)

</div>

</div>

# Laser Bullet

I tried to adapt this trick to be used on particles, which wasn’t as easy as I thought. Thank you [Deathrey](https://twitter.com/deathreycg) for the help though! 💗 It works overall, but there are smaller artifacts, like a little “snap” when particles move from left to the right side of the screen. Still, I’m happy that I made it as far as building this little demo, and if you’re capable of making a more stable solutions: Let me know!

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01.mp4)

Another issue I had is that the orientation doesn’t work when looking from above at the particle system. Some particles work well, but others don’t. :( I know there are smarter people out there than me, and I’m looking forward to see if someone will make a proper version.

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01_problem_camFromTop-1024x720.png)](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01_problem_camFromTop.png)

</div>

For a bit more insight, here is a little debug view with the different steps:

1.  Mesh Particle oriented to Camera Plane
2.  Rotate Mesh Particle along its velocity
3.  Stretch Mesh Particle by offsetting one vertex

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01_debug-2.mp4)

And this is the material. Thanks again for the help, [Deathrey](https://twitter.com/deathreycg)!

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01_material-1024x532.png)](https://simonschreibt.de/wp-content/uploads/2023/04/bullet_01_material.png)

</div>

# Alternative Solutions

### The Crossed Plane

A common approach is to use crossed planes, but as you can see in my example below, it’s really hard to let them appear as one volume. Even though the planes fade out via Fresnel when being looked at from the side, they still stand out quite strong. :,(

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/alternative_01_crossedPlane.mp4)

### The Volume Line Renderer

[Sébastien Hillaire](https://twitter.com/sebhillaire) created a line renderer in and offers [the code on his GitHub](https://sebh.github.io/projects/). Also, you can find the old articles with more information [here](https://web.archive.org/web/20111202022753/http://sebastien.hillaire.free.fr/index.php?option=com_content&view=article&id=57&Itemid=74) and [here](https://web.archive.org/web/20150930205745/http://sebastien.hillaire.free.fr/index.php?option=com_content&view=article&id=54&Itemid=56).\
(Thank you [Torbach](https://sites.google.com/site/torbach78/) for telling me about this trick!)

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/04/alternative_seb_volumetric_lines.jpg)](https://simonschreibt.de/wp-content/uploads/2023/04/alternative_seb_volumetric_lines.jpg)

*[Volumetric Line Rendering](https://web.archive.org/web/20111202022753/http://sebastien.hillaire.free.fr/index.php?option=com_content&view=article&id=57&Itemid=74) by [Sébastien Hillaire](https://twitter.com/sebhillaire)*

</div>

### The Way of the Jedi

The laser knife of Jedi: Fallen Order uses several crossed planes. Above I said that crossed planes can be hard to make look right, here the team did a great job of making the blade look nicely volumetric.

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/jedi_lightsaber_01.mp4)

*[STAR WARS Jedi: Fallen Order™](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Very interesting: the main mesh is **highly** tessellated at its core. I’m not exactly sure why such a high geometry resolution is necessary, but if anyone knows: Leave a comment!

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/jedi_lightsaber_01_geo.mp4)

That’s it! I hope you liked this little overview about techniques to fake a volume.

Have a very nice day!\
Simon

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Alex Darby](https://mastodon.gamedev.place/@Devilbox) did something similar almost 10 years ago, and allowed me to show his approach of using a ring geometry which get deformed:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/alex_darby_ring_01.mp4)

*Source: [Alex Darby on Youtube](https://www.youtube.com/watch?v=kbB8Ptspdpw&feature=youtu.be)*

> “I used a ring for that effect, the inner and outer radius allowed it to adjust the space between character and the aura and the size of the aura spikes. Some extra bits with velocity based orientation and UV manipulation handled the aura flow direction”
>
> [Toot by Alex Darby](https://mastodon.gamedev.place/@Devilbox/110288945147149755)

[![](https://simonschreibt.de/wp-content/uploads/2023/05/alex_darby_ring-1024x385.png)](https://simonschreibt.de/wp-content/uploads/2023/05/alex_darby_ring.png)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Another update came in thanks to [Niels Dewitte](https://nielsdewitte.be/), [Jukerlaw](https://www.artstation.com/jukerlaw), [Partikel](https://twitter.com/partikelvfx), [MartinE](https://realtimevfx.com/u/chaofanatic) and [Wyeth](https://twitter.com/sirwyeth)! Thank you so much for all the extra infos!

Turns out, **Unity** has a nice particle alignment built-in, where velocity aligned particles take on a **non-stretched** form (as every camera-aligned particle does) when being looked at along their travel direction:

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/Particle_Stretch_Regular.gif)](https://simonschreibt.de/wp-content/uploads/2023/05/Particle_Stretch_Regular.gif)

*Particle planes are very visible when aligned with the camera. :,( – Source: [MartinE](https://realtimevfx.com/u/chaofanatic)*

</div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/Particle_Stretch_Freeform.gif)](https://simonschreibt.de/wp-content/uploads/2023/05/Particle_Stretch_Freeform.gif)

*Particle planes taking on their normal camera aligned (non-stretched) form. :,) – Source: [MartinE](https://realtimevfx.com/u/chaofanatic)*

</div>

</div>

While **Unreal** doesn’t seem to offer the same, it still has something in its sleeves! Thanks [Wyeth](https://twitter.com/sirwyeth) for providing an example for how to use the built-in Unreal nodes: Sprite_Capsule, Sprite_Ellipsoid & Sprite_TearDrop! As you can see: Still only one plane, but Unreal even deforms the UVs and recalculates the normals so that it really looks like a real geometry.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_capsule_01.mp4)

A small note: We can see that there’s a tiny artifact here as well when the camera looks downward: Sprite_capsule and Sprite_TearDrop disappear for a frame. Also: Only with Sprite_Ellipsoid I was able to make a soft glow.

Here are the Unreal Material examples, but of course you can find everything in the [project files](https://cloud.simont.de/index.php/s/6N7LEnXNk3cA7ig) as well:

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_ellipsoid.png)](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_ellipsoid.png)

*Sprite_Ellipsoid*

</div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_capsule.png)](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_capsule.png)

*Sprite_Capsule*

</div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_tearDrop.png)](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_sprite_tearDrop.png)

*Sprite_TearDrop*

</div>

</div>

Here is an example of how to use the Sprite_Capsule on default camera aligned sprite particles:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/unreal_capsule_01_Particle-1.mp4)

By the way, this post from [Rune Skovbo Johansen](https://twitter.com/runevision) contains more very interesting information about particle stretching: <https://twitter.com/runevision/status/1144585405343379457>

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/unity_stretching.mp4)

*Source: [Rune Skovbo Johansen](https://twitter.com/runevision/status/1144585405343379457)*

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

**brocktoon** (from the comment section) solved the riddle about the **highly tessellated geometry** in the lightsaber!

> *“I’m guessing the lightsaber mesh is that dense to accommodate a smear effect.”*

And yes, that is true! Just as a reminder, this is what I found when looking closely at the geometry:

[Video](https://simonschreibt.de/wp-content/uploads/2023/04/jedi_lightsaber_01_geo.mp4)

I just had another look and if you watch closely, the lightsaber “blade” has a smear effect which does **not** come from motion blur. Here a video played in 25% speed to show it better:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/sword_swipe_01.mp4)

*[STAR WARS Jedi: Fallen Order™](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

And here is the wireframe while swinging the luminous knife, which explains what all this geometry is for. Very good to know! :)

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/sword_wireframe_01.mp4)

*[STAR WARS Jedi: Fallen Order™](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Amit Mehar](https://twitter.com/amu_mhr) took the time and improved the material I was providing a little bit ([his original post](https://twitter.com/amu_mhr/status/1759980577329959182)). Since this happened on TwiX (and nobody knows who long the network will still exist) I’m adding Amit’s suggestions here (thanks Amit!!):

*“I took a shot at fixing the Bullet material and I think this seems to work :? Adds a transcendental function but looks cleaner I think :p”*

[![](https://simonschreibt.de/wp-content/uploads/2024/03/GGy0K0UWYAAUNcz-1024x495.jpg)](https://simonschreibt.de/wp-content/uploads/2024/03/GGy0K0UWYAAUNcz.jpg)

*“Also, since Sprite_Capsule outputs the normals in WorldSpace we should disable “Tangent Space Normal” property on M_spriteCapsule_01 :)”*

[Video](https://simonschreibt.de/wp-content/uploads/2024/03/update4.mp4)

*“Slightly more accurate/safer version. 1. We don’t have to normalize ParticleDirection as atan2 doesn’t require unit vector. 2. We can add a check if the particle is moving in camera direction (xy comp = 0). This will add some cost and probably not needed (edge case).”*

[![](https://simonschreibt.de/wp-content/uploads/2024/03/GG1U-hdWYAAvbGI-1024x406.jpg)](https://simonschreibt.de/wp-content/uploads/2024/03/GG1U-hdWYAAvbGI.jpg)
