# Fallout 4 \&#8211; The Mushroom Case

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article **or** watch the movie.\
Both contain (almost) the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat056/thumbnail_youtube_01_forward.png)](https://youtu.be/ksxW5vRouJI)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

<div>

![](https://data.simonschreibt.de/gat056/photoNick.png)

<div>

<div>

Case File Msh/Rm

</div>

</div>

<div>

\
We’ve got a new case to solve: How did [Bethesda](http://bethsoft.com) do these fine mushroom-like explosion clouds?

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomExample_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

If you **don’t** know what’s so hard doing such effects, just continue reading. If you **do** know the difficulties and just want to read the explanation, jump to the solution-section by **[clicking here](#directToSolution)**.

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div>

![](https://data.simonschreibt.de/gat056/stampTopSecret.png)

<div>

<div>

Real-Life

</div>

</div>

<div>

Why is it so hard in doing mushroom-clouds in games? Let’s look at a real-world example:

<div>

[Video](https://data.simonschreibt.de/gat056/mushroomRealLifeExample_01.webm)

\
Source: [NUKE TESTS “The mushroom cloud of the atomic bomb”](https://www.youtube.com/watch?v=LOzq7hvXGlU)

</div>

The upper part of such an explosion consists of complex movement where the hot gases “roll” around the center of a “donut”-shape:\
![](https://data.simonschreibt.de/gat056/mushroomWhyItsComplicated_01.png)

In addition there’s a transition from “only hot gas” to “only black smoke”:\
![](https://data.simonschreibt.de/gat056/mushroomWhyItsComplicated_02.png)

As you see there is some complexity and below I’ll shorty conclude how games tried to solve the visualization in the past.

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div>

![](https://data.simonschreibt.de/gat056/stampTopSecret.png)

<div>

<div>

Particles

</div>

</div>

<div>

Some older games didn’t show the whole “build up” process of the explosion cloud but used a bright fullscreen effect and when this was gone particles **had already** formed the typical tree-like shape but not much movement was going on anymore. Here’s an example from [Mercenaries 2: World in Flames](https://en.wikipedia.org/wiki/Mercenaries_2:_World_in_Flames)

<div>

[Video](https://data.simonschreibt.de/gat056/mushroomParticleMovementExample_01.webm)

\
Source: [matthythedavian: ☢Nuclear Bombs&Explosions In Video Games \[HD\] ☢\
](https://youtu.be/YWnneBT_yMw)

</div>

It’s really not a simple task to make something like this with just simple particles and without any extra features like geometry or texture animation which will be explained below. But what was already achieved pretty well is the **form** of the cloud!\
To get the movement a bit more interesting, you can rotate the particles in different speed & direction depending on the effects origin:

[Video](https://data.simonschreibt.de/gat056/mushroomParticleMovement_01.webm)

Here’s an example ([R.U.S.E.](https://en.wikipedia.org/wiki/R.U.S.E.)) where this works very well and shows some nice movement in the raising clouds:

<div>

[Video](https://data.simonschreibt.de/gat056/mushroomParticleMovementExample_02.webm)

\
Source: [matthythedavian: ☢Nuclear Bombs&Explosions In Video Games \[HD\] ☢\
](https://youtu.be/YWnneBT_yMw)

</div>

But even now the hot gases **don’t** get “sucked” in again at the lower part of the “donut” like in real-life. That’s why you may use geometries as an addition to the particles – see the next page for details.

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div>

![](https://data.simonschreibt.de/gat056/stampTopSecret.png)

<div>

<div>

UV Animation

</div>

</div>

<div>

In my eyes Fallout 3 did a great job in combining geometry and particles to get it right (at least for its time). Directly from the start you can see details of the movement because the explosion **isn’t** completely hidden by a big white flash:

<div>

[Video](https://data.simonschreibt.de/gat056/fo3_explosionHuge_01.webm)

\
Source: [Fallout 3](https://en.wikipedia.org/wiki/Fallout_3)

</div>

This is done via UV Animation which basically means that you have some geometry and move a texture along. If you fade this in and out (at the beginning and ending of the effect) and combine it with some particle smoke, it works already really well.

<div>

[Video](https://data.simonschreibt.de/gat056/fo3_explosionHuge_01_wireframe_01.webm)

\
Source: [Fallout 3](https://en.wikipedia.org/wiki/Fallout_3)

</div>

Here’s an example how the Fallout-Texture looks on a test geometry with additive blending and some vertex color to avoid hard edges at the geometry border:

<div>

[Video](https://data.simonschreibt.de/gat056/fo3_explosionHuge_01_wireframe_02.webm)

\
Source: [Fallout 3](https://en.wikipedia.org/wiki/Fallout_3)

</div>

In Fallout 4 a similar texture animation was used on particles (not geometry like in Fallout 3) which works really well by using one texture as cloud shape and moving another tile-able texture in addition over the particle. It even looks like that the scrolling-direction points always towards the center of the explosion:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomExample_02.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

If you look closely you might still notice that it’s “just” a texture moving along a **flat** particle plane. Here I changed the second texture to show the mechanic a bit better:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomExample_02_wireframe_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

Now we have not only a good tree-like form but also really nice movement. The only thing what’s missing is that the burning gas “convertes” to black smoke (in a more complex way than just fading the bright parts out and only leave some black particles).

Except from rendering explosions with a complex simulation program I wouldn’t have any idea of how something like this could be done in a game but then I saw a trailer with a stunning explosion:

<div>

[Video](https://data.simonschreibt.de/gat056/bf4_mushroomExample_01.webm)

\
Source: [Battlefield 4 Trailer](https://youtu.be/8BcFSHW6iTE)

</div>

Doesn’t it look great how the fire gets “eaten” by the black smoke – how it dissolves? Unfortunately I don’t own the game and can’t search for clues but at least it showed me that something like this is possible. But how?

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div>

![](https://data.simonschreibt.de/gat056/stampTopSecret.png)

<div>

<div>

Texture Animation

</div>

</div>

<div>

My only explanation would be that it’s pre-rendered somehow with e.g. FumeFx. Here’s an example of what you can simulate with the software (but of course **not** in real-time – [click here to see it in motion](https://www.afterworks.com/FumeFX/Shading.asp?ID=10)):

<div>

![](https://data.simonschreibt.de/gat056/fumefx_mushroomExample_01.png)

Source: [FumeFx](https://www.afterworks.com/FumeFX/Shading.asp?ID=10)

</div>

An in fact some studios like Epic use this approach and bake the result of the simulation frame by frame into textures. If you want to know more about this workflow, watch this great video:

<div>

[![](https://data.simonschreibt.de/gat056/thumbnail_youtube_01_explosion_forward.png)](https://youtu.be/Q_-LrvzhBhM)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

Regarding our original question, I was sure that Fallout 4 did exactly the same thing: Pre-rendering the explosion and just showing a “playback” in the game. Just as a reminder: Here’s the Fallout explosion again:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomExample_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div class="section">

</div>

<div>

![](https://data.simonschreibt.de/gat056/stampTopSecret.png)

<div>

<div>

The Solution

</div>

</div>

<div>

So I searched the textures and expecting to find an atlas texture full of explosion frames but I just found this:

<div>

![](https://data.simonschreibt.de/gat056/fo4_mushroomTexture_01.png)

Source: [Fallout 4 / SmokeCrawl01_Anim_d.dds](https://www.fallout4.com)

</div>

It **is** an atlas texture and it looks wonderful when played – and in addition it’s **loop-able**!

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomTexture_02.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

But there’s **no fire** at all! I thought something must be missing until I remembered the concept of **gradient mapping**. More details can be read in this [great article](http://technical-eden.blogspot.de/2012/01/gradient-mapping-awesome-way-to-get.html) and watched in this small example:

[Video](https://data.simonschreibt.de/gat056/gradientmapExample_02.webm)

So you can colorize the grey smoke texture into something with color by re-mapping colors. Here I defined the black values as orange and what was white before is now black:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomTexture_02_gradientMap.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

Looks great but there are two problems left:

1.  The fire/smoke proportion stay the same but we want to have a lot fire at the beginning and only black smoke at the end
2.  We **don’t** see any cloud silhouette and if we apply the transparency information of the atlas texture (alpha channel) it looks like this:

<div>

![](https://data.simonschreibt.de/gat056/fo4_mushroomTexture_03.png)

Source: [Fallout 4](https://www.fallout4.com)

</div>

I was confused because the alpha channel makes the whole texture mostly 50% transparent but in the game the clouds are almost **opaque**.

Again the solution seams to be gradient mapping: For cutting out the cloud shape, they **do use** the alpha channel of atlas texture **but** re-define its values via gradient mapping and achieve an opaque look:

<div>

![](https://data.simonschreibt.de/gat056/fo4_mushroomTexture_03_alphaModification.png)

Source: [Fallout 4](https://www.fallout4.com)

</div>

Fallout stores its gradients in \*tadaa\* textures. What a surprise. Let’s have a look on it:

<div>

![](https://data.simonschreibt.de/gat056/fo4_mushroomGradientTexture_01.png)

Source: [Fallout 4](https://www.fallout4.com) SmokeCrawlGasFireGrad.dds

</div>

What’s that? For a standard gradient mapping you would only need a texture of **1 pixel height** so why do they use a quadratic texture?? The reason is, that they sample different pixel-“lines” (from bottom to top) depending on the **particles lifetime**!\
This is genius! It makes it possible to colorize the smoke with a lot fire at the beginning and the longer the particle raises into the air it gets more and more black.

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomGradientTexture_02.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

They even changed the cloud shape a bit by modifying the alpha channel over time.

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_mushroomGradientTexture_02_alpha.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

This is so awesome! I love that they have a loop-able animation so that can set the particle lifetime really high without having to bake more pictures into the atlas since the color variation is handled separately.

I think it’s fair to say:

<div>

Case closed!

</div>

For those who are interested, I’ve prepared some more experiments for a better understanding and to note some observations.

Here I colored the lower and the upper part of the gradient texture in different colors and like expected at some point of the particles lifetime the color jumps:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_experimental_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

Here I did the same but with different colors **right** and **left** which means that one color overwrites the grey-scale values from 0 to 127 and the other the values from 128 to 255:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_experimental_02.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

This one is a bit **weird**. I changed the **alpha channel** of the gradient texture (everything is black except **one** pixel line at the bottom). I would have expected that the particles disappear very early. But see the result with your own eyes:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_experimental_03.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

The color changes like before (which means the shader reads from the center-position of the diffuse channel where the color change happens) **but** the particle is still visible! I guess the shader handles the alpha channel in a different and non-linear way and sticks a longer time to the first pixel-line.

In my last example I made the alpha channel hide more and more of the visible texture the longer the cloud “lives”:

<div>

[Video](https://data.simonschreibt.de/gat056/fo4_experimental_04.webm)

\
Source: [Fallout 4](https://www.fallout4.com)

</div>

![](https://data.simonschreibt.de/gat056/stampClosed.png)\
Thank you for following me through all these clues and reading this dossier. If you have any feedback feel free to contact me!

</div>

![](https://data.simonschreibt.de/gat056/backgroundPaper_bottom.png)

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Ravendarke](https://www.reddit.com/user/Ravendarke) showed examples from a game he’s working on ([Wayward Terran Frontier](http://www.wtfrontier.com/)) where similar stuff is done with an interesting approach to make a non-seamless texture seem seamless (more about that below):

<div>

[Video](https://data.simonschreibt.de/gat056/update1/MassiveUnrulyFoxterrier.webm)

\
Source: [Wayward Terran Frontier](http://www.wtfrontier.com/)

</div>

The color variations are done like in Fallout 4. The smoke texture is just grey.

<div>

![](https://data.simonschreibt.de/gat056/update1/exp3.gif)

Source: [Wayward Terran Frontier](http://www.wtfrontier.com/)

</div>

The smoke texture in the game has 14 frames **but** the first and the last don’t match perfectly. The solution for them was to blend the frames into eachother instead of “just” playing the animation frame by frame:

<div>

![](https://data.simonschreibt.de/gat056/update1/seamlessTextureExample.png)

Source:

Wayward Terran Frontier

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Froyok](https://twitter.com/Froyok) twittered this great [article about particles + color modification](http://www.alkemi-games.com/alkemi-fx-presentation-during-the-unity-meetup-in-paris/) by [Alkemi](http://www.alkemi-games.com/).

<div>

![](http://www.alkemi-games.com/wp-content/uploads/2015/03/FX_Principe1.jpg)

Source: [Alkemi](http://www.alkemi-games.com/alkemi-fx-presentation-during-the-unity-meetup-in-paris/)

</div>

In addition he mentioned a discussion where someone else asked [how the Battlefield 4 explosion was done](http://polycount.com/discussion/comment/1807621/#Comment_1807621).

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Florian Smolka](https://twitter.com/smou_) shows his shader-work from an **unanncounced** game (World premiere!) from the great german developer [Mimimi Productions](https://twitter.com/MimimiProd)! We even get a look at the textures and [commented shader](https://data.simonschreibt.de/gat056/update3/Particle-GradientMapped-Animated.shader) code! How cool is that?

<div>

![](https://data.simonschreibt.de/gat056/update3/simonschreibt2042.gif)

\
Color Ramp Texture\
![](https://data.simonschreibt.de/gat056/update3/smoke_remap_color_00_ramp_00.png)\
Alpha Ramp Texture\
![](https://data.simonschreibt.de/gat056/update3/smoke_remap_alpha_00_ramp_00.png)Source: [Mimimi Productions](https://twitter.com/MimimiProd)

</div>

<div>

![](https://data.simonschreibt.de/gat056/update3/smoke_cloud_thick_rolling_00_dif_00.png)

Source: [Mimimi Productions](https://twitter.com/MimimiProd)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

Holy smoke! [Zoltan Erdokovy](https://twitter.com/ZoltanErdokovy) explains his method of bringing extra-motion into his smoke **without** a flipbook-texture [in this post](http://www.zoltane.com/pages/unreal/drone-alone/smoke-material/). Especially the fiery core looks awesome!!

<div>

![](https://data.simonschreibt.de/gat056/update4/Smoke09.gif)

Source: [Drone Alone](http://www.zoltane.com/pages/unreal/drone-alone/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

Found [this video](https://youtu.be/Uc1khcA-ud8?t=1m23s) where the player went really near to the Fallout 4 mushroom cloud and this makes us able to see better how it’s made. :)

<div>

![](https://data.simonschreibt.de/gat056/update5/mushroom_01.gif)

Source: [Fallout 4: GOING TO THE NUKE Before it Kills You](https://youtu.be/Uc1khcA-ud8?t=1m23s)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 6

</div>

<div>

“Nebbul vfx” posted this video on his Youtube channel about combining the Fallout 4 gradients with Motion Vectors. Looks fantastic!

<div>

[![](https://data.simonschreibt.de/gat056/thumbnail_youtube_01_fire_forward.png)](https://youtu.be/_sia8H6k8hk)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 7

</div>

<div>

Pawige just posted [this fantastic break-down of his pixel explosion](https://www.reddit.com/r/gamedev/comments/8wurqc/stylized_explosion_shader_breakdown/). I had to add it here!

<div>

[Video](https://data.simonschreibt.de/gat056/update7/pixelExplosion.mp4)

\
Source: [Stylized explosion shader breakdown by Pawige](https://www.reddit.com/r/gamedev/comments/8wurqc/stylized_explosion_shader_breakdown/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 8

</div>

<div>

[thwix](https://bsky.app/profile/thwix.bsky.social) shared a nice trick in the [realtime vfx discord](https://discord.com/channels/324301685105229835/797497600530055188/1312402453614039060) to add “camera corrected” motion to the particles to a shock wave but this could also be used to add a nice rolling motion like discussed above in the article. I will quote:

*“To mimic incompressibility in fluid dynamics, it’s often nice to have particles rotate counter to their velocity vector”*

![](https://data.simonschreibt.de/gat056/update8/particles_01.gif)

*“but this starts to break down when viewed from another angle, due to the nature of sprites rotating relative to the camera”*

![](https://data.simonschreibt.de/gat056/update8/particles_02.gif)

*“a fun lil solution to this is to adjust the rotation based on the relationship between the viewing angle and the velocity vector”*

![](https://data.simonschreibt.de/gat056/update8/particles_03.png)

*“This gives us the same perceived rotation from both angles”*

![](https://data.simonschreibt.de/gat056/update8/particles_04.gif)

*“Which is also really effective for shockwave effects.”*

![](https://data.simonschreibt.de/gat056/update8/particles_05.gif)
