# Infinity Nikki: One-way Window

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2).

I just noticed, that this window can **not** be seen through another window on the other side of the building:

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/nikki_window.mp4)

*Source: [Infinity Nikki](https://store.epicgames.com/de/p/infinity-nikki-71fc64)*

My guess: It’s an optimization to save some polygons.

The back of the wall is most likely **one** huge quad (instead of at least four), but thanks to back-face culling, this quad does not block the view when we look inside the room.

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/nikki_window_demo.mp4)

*Source: [Infinity Nikki](https://store.epicgames.com/de/p/infinity-nikki-71fc64)*

But why can we still see the sun shining into the room? I assume they use only the **front**-faces for the shadow map calculation and with that, the sun ignores the big back-face quad.

🌞

By the way, a little info-nugget about a game I worked on (Sacred 2):

For this game, **back**-faces were used for the shadow map calculation (also called “[front-face culling](https://learnopengl.com/Advanced-Lighting/Shadows/Shadow-Mapping)“). One artifact of this is, that it’s possible to see small light leaks like this:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2025/02/sacred_lightleak-1024x624.jpg)](https://simonschreibt.de/wp-content/uploads/2025/02/sacred_lightleak.jpg)

*Source: [Sacred 2](https://de.wikipedia.org/wiki/Sacred_2)*

</div>

A reason for using **back**-faces for the shadow map: it fixes the so-called “peter panning” (read more about it [here](https://learnopengl.com/Advanced-Lighting/Shadows/Shadow-Mapping)).

But a new problem arises by using this technique: a common optimization (for top-down games like Sacred 2) of removing the polygons on the **underside** (aka back-faces) of objects doesn’t work anymore since, for example, a tabletop would not cast any shadow.

So we had to make sure that all our tables, bridges, etc. had nice polygons on the underside, even if the player will never see them:

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/sacred_table_bridge.mp4)

*Source: [Sacred 2](https://de.wikipedia.org/wiki/Sacred_2)*

Have a nice day! 🌞\
Simon

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Just noticed another small optimization in the game. Objects, which are out of view, stop being animated. Wouldn’t be noticeable, except if the shadow (or the sun! Again!) wouldn’t reveal the secret:

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/nikki_anim_optimization-1.mp4)

*Source: [Infinity Nikki](https://store.epicgames.com/de/p/infinity-nikki-71fc64)*

Another tidbit: Some NPCs, which are too far off the screen, get their animations disabled as well. **But** this doesn’t seem to be related to the camera frustum, but probably a simple dot product between the camera view vector and the NPC position relative to the camera. I assume that, because when you play in 32:9 you can see some NPCs stop their animation **while they are still on-screen**.

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/nikki_anim_optimization_02.mp4)

*Source: [Infinity Nikki](https://store.epicgames.com/de/p/infinity-nikki-71fc64)*

I guess the developer didn’t test this optimization in super wide screen.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Harlist shared this video on [my discord](https://discord.simonschreibt.de/), where we can see how the enemy animation in Elden Ring has a lower FPS when being offscreen:

[Video](https://simonschreibt.de/wp-content/uploads/2025/02/eldenring_fps-1.mp4)

*Source: [Elden Ring](https://store.steampowered.com/app/1245620/ELDEN_RING/)*
