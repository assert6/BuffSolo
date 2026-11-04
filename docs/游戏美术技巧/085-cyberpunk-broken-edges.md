# Cyberpunk: Broken Edges

This article was updated. Jump to [Update 1](#update1).

This post extends my [Fallout 3 – Edges](https://simonschreibt.de/gat/fallout-3-edges/) article.

<div>

[![](https://simonschreibt.de/wp-content/uploads/2025/02/banner_patreon-1024x326.jpg)](https://simonschreibt.de/wp-content/uploads/2025/02/banner_patreon.jpg)

*Source: [Fallout 3](http://fallout.bethsoft.com/)*

</div>

While the decal in Fallout “only” added detail to the surface but didn’t change the silhouette, we can see a beautiful breakup of the straight concrete wall in [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty):

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_preview_01-2.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

To me, this looks so good, that I would not be surprised if it would be a custom mesh with unique texture.

**But it is not!**

It all starts with a simple box as wall (with chamfered/beveled edges) and a detailed mesh which is stuck into the wall as overlap (there are 3 steps of fade-in for the wireframe because this mesh uses 3 different materials and therefore renders in 3 separate draw calls).

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_wireframe_01-1.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

Sticking a mesh into another looks a bit ugly, though, as we can clear see where both geometries intersect. The Cyber-Artists of CDPR try to cover this up by placing a decal on top of both geometry, but the intersection is still quite visible:

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_decal_01.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

The magic happens now, when **another** layer of decals comes on top!

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_decal_02.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

Here are the textures for this decal, and I must admit: I love those stone structures, the sharpness and the cracks! 💘💘💘

<div>

[![](https://simonschreibt.de/wp-content/uploads/2013/01/decal_texture_01-1.png)](https://simonschreibt.de/wp-content/uploads/2013/01/decal_texture_01-1.png)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

</div>

The small grayscale texture is a height map for the wonderful [parallax occlusion mapping (POM)](https://youtu.be/jrJP__JRjEY?si=5MW48VG2EN5JiJN0), which adds all the depth to it. Here is a quick example with their texture but displayed in Unreal:

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/pom_example_01.mp4)

There is a weird behavior thought, and I’m not sure why it happens. Here you can clearly see how the depth of the POM changes depending on the distance so that parts of it get pushed downward?

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_decal_03_pom_issue.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*

I did a test in Unreal, but I could not reproduce the issue. Maybe it’s related to my very low settings in the Cyberpunk game, because I only use a GTX 1080. What I can rule out: There is no tessellation happening, and increasing anisotropic filtering also doesn’t change anything.

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/pom_example_02.mp4)

Anyway, I love how these POM decals blend both geometries so perfectly into each other! I hope you like it as much as I do and if you have any idea what this odd behavior, let me know in the comments!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Oskar Świerad](https://bsky.app/profile/techartaid.com) gave us some info what the issue could be in his [reply on bluesky](https://bsky.app/profile/techartaid.com/post/3leujhcjbns2b):

> “We made the number of steps dependent on the angle. What you see here is probably an artifact of that (or interpolation)”
