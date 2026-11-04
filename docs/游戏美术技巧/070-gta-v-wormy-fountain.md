# GTA V \&#8211; The Wormy Fountain

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2). [Update 3](#update3). [Update 4](#update4). [Update 5](#update5).

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article or watch the movie. Both contain (almost) the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat070/thumbnail_youtube_01_forward.png)](https://youtu.be/axqzP69GSsE)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

[Grand Theft Auto V](https://www.rockstargames.com/V) has some nice fountains which I would like to present you – but sometimes it’s a bit hard to admire them in the game :,(

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_gameplay_01.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

It can be equally hard to put nice water effects into a game. One reason for this is, that water has an **always-changing surface-topology**.\
\
While the polycount for e.g. a cloth-simulation stays **consistent** (and the vertices “just” need to be moved around) **every frame** of a water-simulation has a different amount of polygons/vertices:

<div>

[Video](https://data.simonschreibt.de/gat070/blender_sim_01.mp4)

Blender Cloth/Liquid Topology Example

</div>

It’s possible to use **newer** techniques like [Vertex Animation Textures](https://www.sidefx.com/tutorials/game-tools-vertex-animation-textures/) or [“Geometry Flipbooks” á la Alembic](https://www.youtube.com/watch?v=YTDEdZovHbw) but what I saw in GTA was **simpler** – that’s why I would like to show it to you.\
\
Here is the first one. As it looks a bit like a worm, let’s call it:

# Wormy Fountain

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_fountain_01_01.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

In case you think: *“Well … that’s water, so what?”* I would like to underline, that having a nice **volume** and/or **silhouette** for the water is not that easy – and in the example above we have a both! \<3 :)

To illustrate the problem: For water-effects often a water-texture is moved along a **flat** surface which **sometimes** works very well. Here, is a great example which we shall name:

# Wedding Cake Fountain

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_fountain_03_01.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

**But** if try to mimic the **“Wormy Fountain”** by running a texture along a **static** geometry (like it was done for the “Wedding Cake Fountain”), the trick gets very obvious when looking at it from the **side**:

<div>

[Video](https://data.simonschreibt.de/gat070/fountain_gtav_badExample.mp4)

</div>

Of course, you could use a geometry with some **volume** instead of a flat plane. Luckily, GTA offers an example for that as well. I’m introducing to you – last but not least:

# Tongue Fountain

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_fountain_02_01.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

Here we have a geometry which some volume which works perfectly fine from any angle but there is a “but”.

<div>

![](https://data.simonschreibt.de/gat070/gtav_fountain_02_01_wireframe.png)

*Source: [GTA V](https://www.rockstargames.com/V/)*

</div>

Here comes the “but”.\
\
**But** the **silhouette** is very **static** and not as dynamic as we saw it on the “Wormy Fountain”. Let’s look at the effect again:

<div>

[Video](https://data.simonschreibt.de/gat070/fountain_gtav_01_02.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

Looks very good from all angles **and** has a nice dynamic silhouette, doesn’t it?

# The Secret

The secret behind this water-stream is called: **Spline with camera-facing quads**.

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_fountain_01_01_wireframe.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

The polygon-ribbon is re-orienting itself **toward the camera** and with that you’ll never see, that it’s actually a **flat** polygon-stripe. Only when you look at it from very **extreme angles**, you might see some artifacts:

<div>

[Video](https://data.simonschreibt.de/gat070/gtav_fountain_01_03_detail.mp4)

Source: [GTA V](https://www.rockstargames.com/V/)

</div>

You may have seen similar techniques in other areas for example on the [Home World Trails](https://simonschreibt.de/gat/homeworld-2-engines/) or from the [Company of Heroes flame thrower](https://simonschreibt.de/gat/company-of-heroes-flamethrower/) (see image below), but I thought making a fountain with that is very creative so I had to share it with you guys. :)

<div>

![](https://data.simonschreibt.de/gat042/blog_fire_02_debug.gif)

*Source: [Company of Heroes](http://www.companyofheroes.com)*

</div>

# By the way \#1

Here is the texture which was used in GTA:

<div>

![](https://data.simonschreibt.de/gat070/gtav_texture_01.png)

*Source: [GTA V](https://www.rockstargames.com/V/)*

</div>

# By the way \#2

I have no idea what these smaller geometries are for … they are not visible in the game:

<div>

![](https://data.simonschreibt.de/gat070/gtav_wireframe_02.png)

*Source: [GTA V](https://www.rockstargames.com/V/)*

</div>

# By the way \#3

This effect inspired me (together with other influences like this great talk about [loopable liquids in Mortal Kombat](https://youtu.be/k8_6PmSKF2U?t=836) – **careful**, the talk also features many **blood** effects!) an idea in my mind: If a simple moving texture on a polygon-trail/spline already looks so nice, could this work even better with a **tileable mesh moving along a spline**?\
\
To test this, I made a small side-project:

<div>

[Video](https://data.simonschreibt.de/gat070/shot01_blur.mp4)

Source: [Tileable Liquid](https://www.artstation.com/artwork/BmN5G6)

</div>

It uses two **tileable** meshes (generated in Houdini) and 5 instances of each run along a spline. If you want to see the **full breakdown**, I put everything together on my [Artstation post](https://www.artstation.com/artwork/BmN5G6).\
\
**Thanks for reading my article. \<3**\
**I hope you’ll like it!**\
\
And never forget:

<div>

![](https://data.simonschreibt.de/gat070/bruce_lee.gif)

*Source: [Giphy](https://media.giphy.com/media/O0AEyXviC1vtC/giphy.gif)*

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Smou](https://twitter.com/Smou_) and [DrWDSo](https://twitter.com/DrWDSo) told me that there is actually a name for the “water without turbulence” I was so amazed by (you can see it in the [youtube video I recorded](https://youtu.be/axqzP69GSsE)): “Laminar Flow”. And both linked me to this amazing video you should watch. Right. Now! :)

<div>

[![](https://data.simonschreibt.de/gat070/update1/thumbnail_youtube_01_forward_laminarFlow.png)](https://youtu.be/y7Hyc3MRKno)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Wyvery](https://twitter.com/niels_dewitte) and [Luos](https://twitter.com/Luos_83) just mentioned that it’s **not** really a trail but more a spline with **camera-facing quads**. Thank you for the hint! :)

In Unreal there is a [“Spline Thicken”-Node](https://docs.unrealengine.com/en-US/Engine/Rendering/Materials/Functions/Reference/WorldPositionOffset/index.html#splinethicken) to use this technique e.g. for cables but Luos also told me that he likes to use it for his [soul coasters](https://realtimevfx.com/t/vfx-basics-mesh-soulercoasters/1987).

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Geoff Lester](https://twitter.com/GeoffLesterCG) created a [very interesting blog post](https://geofflester.wordpress.com/2019/02/25/houdini-looping-particles/) after talking with [Martin Kepplinger](https://twitter.com/daondare) about the question: “Is it possible to make a Particlesystem loop in Houdini?”.

<div>

[![](https://data.simonschreibt.de/gat070/update3/fullsim.gif)](https://geofflester.wordpress.com/2019/02/25/houdini-looping-particles)

Source: [Houdini looping particles](https://geofflester.wordpress.com/2019/02/25/houdini-looping-particles/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Bananaft](https://twitter.com/Bananaft) sent us a small video showing a guy who suddenly loses a big red sausage. This sausage is actually a trail-geometry between particles and those particles can collide with the level geometry. Another very creative use for those kind of geometries. :)

<div>

[Video](https://data.simonschreibt.de/gat070/update4/left4dead2_guts.mp4)

Source: [Left 4 Dead 2 – Guts Out](https://www.youtube.com/watch?v=9OPIDDpLSL8)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

[Taras Tereshchenko](https://www.linkedin.com/posts/teres4enko_the-use-of-expensive-and-complex-solutions-activity-7306292571142565889-bXb7) shares a very cool **opaque** fountain. The meshes are animated by World Position Offset (not Vertex Animation Textures) and the translucency is the result of using (custom?) dithering.

<div>

[![](https://data.simonschreibt.de/gat070/update5/1741955888931.gif)](https://geofflester.wordpress.com/2019/02/25/houdini-looping-particles)

Source: [Opaque Fountain](https://www.linkedin.com/posts/teres4enko_the-use-of-expensive-and-complex-solutions-activity-7306292571142565889-bXb7)
