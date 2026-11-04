# Alpha 1 \&#8211; My Top 5 Usecases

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

[![](https://data.simonschreibt.de/gat058/thumbnail_youtube_01_forward.png)](https://youtu.be/_NmqRTAcBFM)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

![](https://data.simonschreibt.de/gat058/headline_introduction.png)

Alpha1-Materials only support 1 Bit color depth for transparency which means you can either see a pixel or you can not. You can **NOT** have half-transparent pixels like with Materials/Shaders supporting 8 Bit color depth (Alpha8):

<div>

[Video](https://data.simonschreibt.de/gat058/intro_alpha_01.webm)

\
Alpha1 vs. Alpha8

</div>

So Alpha1 stuff is boring? **Not at all!** OK, most often you’ll see it in cases like here where a tile-able Alpha1-texture of netting wire is mapped on some polygons.

<div>

![](https://data.simonschreibt.de/gat058/f4_fence01.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

Looks good until you see it from narrow angles where you can notice the actual flatness.

<div>

![](https://data.simonschreibt.de/gat058/f4_fence01_flat.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

We Germans call this “Maschen-Draht-Zaun” and there was a [very popular song about such a fence](https://youtu.be/yxwXozLR2IA?t=1m53s) which [accourding to Wikipedia](https://en.wikipedia.org/wiki/Maschen-Draht-Zaun) sold on CD approx. 800.000 times!

</div>

</div>

For today I collected five **creative** use cases for Alpha1! If you don’t think so or know even more awesome stuff, let me know!

![](https://data.simonschreibt.de/gat058/headline_place_05.png)

With a second layer in your shader/model you can add crisp detail like here on this Mirelurk:

<div>

![](https://data.simonschreibt.de/gat058/f4_mirelurk_01.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

Or add detail to my beloved stone edges which [I wrote about in the past](https://simonschreibt.de/gat/fallout-3-edges/):

<div>

![](https://data.simonschreibt.de/gat001/fallout3.jpg)

Source: [Fallout 3](http://fallout.bethsoft.com/)

</div>

And here is a nice example of a layer on top of the geometry which creates some extra motion (I don’t know exactly how it’s done but it looks at least “Alpha1-ish”):

<div>

[Video](https://data.simonschreibt.de/gat058/f4_movingearth_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

From what I saw they use a texture for **both**: the base geometry and the moving layer on top (which might be an extra geometry **OR** both could be be mixed in **one** shader):

<div>

![](https://data.simonschreibt.de/gat058/f4_movingearth_02.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

Interesting: The alpha channel of that texture gets “threshold-ed” (more about this later) and defines which parts of the texture are visible regarding the moving layer. I did a small test with a modified alpha channel like this…

<div>

![](https://data.simonschreibt.de/gat058/f4_movingearth_03.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

…and this is the result:

<div>

[Video](https://data.simonschreibt.de/gat058/f4_movingearth_04.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

You can clearly see that only a small portion of my smooth “blobs” in the alpha channel are actually used. Zooming in you can clearly see hard edges which let me think of a hard Alpha1 cutout:

<div>

![](https://data.simonschreibt.de/gat058/f4_movingearth_05.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

Like I said: I don’t know if it’s two geometries or just one shader, but here you can see the separate layers:

<div>

[Video](https://data.simonschreibt.de/gat058/f4_movingearth_06.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

![](https://data.simonschreibt.de/gat058/headline_place_04.png)

We’ve some basic trade-offs in game art when it comes to detail:

<div>

![](https://data.simonschreibt.de/gat058/f4_bridgeRailing01.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

- **Left:** Modelling all detail costs a lot polygons but looks great
- **Middle:** Saving polygons is good for the performance but makes stuff look angled
- **Right:** Using Alpha1-Planes adds great details – until you look from a wrong angle

But by **combining** standard geometry with alpha-planes it’s possible to hide some problem zones. I really like the broken planks on these houses which add a great amount of details:

<div>

![](https://data.simonschreibt.de/gat058/f4_house_01.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

Unfortunately you can see the “trick” pretty clear by looking at them from above:

<div>

![](https://data.simonschreibt.de/gat058/f4_house_02.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

**But** it’s still interesting that they stack planes over planes and somehow avoid any z-Fighting:

<div>

[Video](https://data.simonschreibt.de/gat058/f4_house_03.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

My guess is that they have priorities assigned to the different materials so that the renderer knows what comes first.

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

Some artists might not know, but the **BMP** file format supports an alpha channel!

</div>

</div>

Now an example which I like even more. Do you see what’s going on here?

<div>

![](https://data.simonschreibt.de/gat058/f4_bridgeRailing02.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

They use Alpha1-Planes to make the holes look round **but in addition** add some low-poly geometry to give the object thickness.

<div>

[Video](https://data.simonschreibt.de/gat058/f4_bridgeRailing03.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

Yes, you can see low-poly edges at the backside but the general impression is great in my eyes.

![](https://data.simonschreibt.de/gat058/headline_place_03.png)

At a closer look you’ll notice that in most games barrels aren’t perfectly round. This holds true for Fallout 4 (look at the center of the barrel) **but** what’s that? The front looks very round!

<div>

![](https://data.simonschreibt.de/gat058/f4_barrel_02.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

They hide the 14-poly-cylinder-angularity with a plane containing a round alpha1-shape. Might not be breathtaking but at least I saw something like this the first time.

<div>

[Video](https://data.simonschreibt.de/gat058/f4_barrel_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

Also interesting: They don’t cap the ends like you usually would expect. They use Alpha1-planes which saves some polygons and since all parts use Alpha1-materials (the walls have holes) there’s only **one** material/shader necessary.

<div>

![](https://data.simonschreibt.de/gat058/f4_barrel_03.png)

Source: [Fallout 4](https://www.fallout4.com/)

</div>

I’m not sure if this creates too much overdraw or if you can early discard the fragments for the “invisible” pixels but at least it’s an interesting approach.

![](https://data.simonschreibt.de/gat058/headline_place_02.png)

You may think: If we can only **show** or **don’t show** a pixel with an Alpha1-Shader then there shouldn’t be a need for grey values! That’s **not true** because of **two** reasons.

First let’s look at the alpha channels below which “should” give the same results:

![](https://data.simonschreibt.de/gat058/intro_alphaFiltering_01.png)

From distance they result in very similar outcome:

![](https://data.simonschreibt.de/gat058/intro_alphaFiltering_02.png)

But at a closer look you can see a great difference in quality:

![](https://data.simonschreibt.de/gat058/intro_alphaFiltering_03.png)

The reason is the texture filtering which happens on the graphic card. Both textures get up-scaled and filtered when you see them big on your screen:

![](https://data.simonschreibt.de/gat058/intro_alphaFiltering_04.png)

Then a threshold is used to define which of the grey values will be “completely white” and which “totally black”. As you see, the texture with Anti-Aliasing/grey values is better “smoothed” during the filter process and finally results in a rounder Alpha1 mask:

![](https://data.simonschreibt.de/gat058/intro_alphaFiltering_05.png)

That’s why grey values can help even if the texture is only used for “binary” Alpha1.

The second reason is even more interesting because you can use the threshold for creating great effects if you have grey values in your alpha channel!

For example in [Firewatch](http://www.firewatchgame.com/) they use the threshold to make trees in the distance have less details (I strongly recommend to [watch the whole talk](https://www.youtube.com/watch?v=ZYnS3kKTcGg)!):

<div>

![](https://data.simonschreibt.de/gat058/fw_treeThreshold.png)

Source: [The Art of Firewatch (GDC 2015)](https://www.youtube.com/watch?v=ZYnS3kKTcGg)

</div>

Here’s another stunning example! This is my texture from earlier and you can see what happens when I manually change the threshold value:

<div>

[Video](https://data.simonschreibt.de/gat058/intro_alphaThreshold_01.webm)

</div>

And here you see a particle system doing exactly that (with a different texture). It spawns an particle and **over its lifetime** the threshold is increased:

<div>

[Video](https://data.simonschreibt.de/gat058/intro_alphaThreshold_03.webm)

</div>

Isn’t that amazing?? I l❤ve it! Below you can see an example where I **think** (I **don’t** know it for sure) they used similar stuff on the slime and blood:

<div>

[Video](https://data.simonschreibt.de/gat058/gears_alphaThreshold_01.webm)

\
Source: [Gears of War 3: Walkthrough – Part 2 by theRadBrad](https://www.youtube.com/watch?v=ZYnS3kKTcGg)

</div>

![](https://data.simonschreibt.de/gat058/headline_place_01.png)

Let’s get to my favorite. It’s not \#1 because of spectacular effects – it’s the other way around: It’s very subtle and I waited a long time to see a solution to this problem and expected it coming from tesselation, parallax occlusion mapping or other fancy techniques.

If you have a delicate structure like this…

<div>

![](https://data.simonschreibt.de/gat058/bm_railing_01.png)

Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

…you can’t avoid that it looks **flat** when you look at it from the side. If you would try to do the Fallout-Trick by adding some low-poly geometry you would need to spend a lot polygons because of all the fine detail!

But why does the railing in [Batman](http://rocksteadyltd.com/#arkham-city) **doesn’t** look flat?

<div>

![](https://data.simonschreibt.de/gat058/bm_railing_02.png)

Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

It’s not a crazy shader or complex math. It’s very simple:

<div>

[Video](https://data.simonschreibt.de/gat058/bm_railing_03.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

It’s just two planes with a small offset and the perspective does the rest!! It’s like with many of these tricks: If you know them they don’t seem very spectacular anymore but I never thought about such a **simple** solution!

Yes, it has problems when the planes have too much space or the angle gets too narrow…

<div>

![](https://data.simonschreibt.de/gat058/bm_railing_04.png)

Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

…but when you play the game as you should and just walk by, it works perfect! I really like this subtle addition to detail which shows the care of the artists working on the Batman games. Well done! :,)

<div>

[Video](https://data.simonschreibt.de/gat058/bm_railing_05.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

Thank you for reading until the end! I hope you liked the article and if you know other cool Alpha1-tricks or suggestions feel free to get in touch with me.

Have a nice day!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

The guys from [Alkemi](http://www.alkemi-games.com/) have a great post about how they used some thresholding in their game [Drifting Lands](http://www.drifting-lands.com/). Also their way how they create the textures at first place is very interesting.

Read all of it here: [A Game of Tricks III – Particles fun (part1)](http://www.alkemi-games.com/a-game-of-tricks-iii-particles-fun-part1/)

<div>

![](http://www.alkemi-games.com/wp-content/uploads/2014/05/mask_range.gif)

Source: [Alkemi](http://www.alkemi-games.com/a-game-of-tricks-iii-particles-fun-part1/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

I had a (kind of) funny time when watching a friend playing [Wizardry 8](https://en.wikipedia.org/wiki/Wizardry_8) because we saw this and thought: *“Oh look, a crate!”*:

<div>

![](https://data.simonschreibt.de/gat058/update1/w8_barrel_01.png)

Source: [Wizardry 8](https://en.wikipedia.org/wiki/Wizardry_8)

</div>

But when we approached it we were wondering: *“Why does the crate has 5 sides?”*

<div>

![](https://data.simonschreibt.de/gat058/update1/w8_barrel_02.png)

Source: [Wizardry 8](https://en.wikipedia.org/wiki/Wizardry_8)

</div>

After two seconds of silence it hit us: *“Ohh…it’s supposed to be a barrel!”*

Maybe it was only funny in that situation but it’s kind of interesting that in on other areas of the game they have barrels with even **seven** sides! Maybe because they’re used in-door?

<div>

![](https://data.simonschreibt.de/gat058/update1/w8_barrel_03.png)

Source: [Wizardry 8](https://en.wikipedia.org/wiki/Wizardry_8)

</div>

This goes to [Nuee](https://steamcommunity.com/profiles/76561198022719467): Thank you soooo much for taking the screenshot for me! :) (To the others: I don’t own the game and had trouble finding screenshots showing the barrel from near distance)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Nicolae](https://twitter.com/xelubest) recorded this HD video to demonstrate the cool Batman-Railings a little bit better:

<div>

[Video](https://data.simonschreibt.de/gat058/update3/railing_hd_01.mp4)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)
