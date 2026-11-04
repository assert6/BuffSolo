# Homeworld 2: Backgrounds

<div>

<div>

<div>

</div>

![](https://data.simonschreibt.de/assets/flag_ru.png)

<div>

</div>

<div>

[Russian Version](http://habrahabr.ru/post/250467/) by [Eliiah](https://twitter.com/Quad_Games)

</div>

<div>

</div>

</div>

<div>

<div>

</div>

![](https://data.simonschreibt.de/assets/flag_korea.png)

<div>

</div>

<div>

[Korean Version](http://woodorl.tistory.com/34) by Woodorl Kim

</div>

<div>

</div>

</div>

</div>

This article was updated. Jump to [Update 0](#update0). [Update 1](#update1). [Update 2](#update2). [Update 3](#update3).

What you see here\
![](https://data.simonschreibt.de/gat026/background_panorama01.jpg)

is the stunning background art\
![](https://data.simonschreibt.de/gat026/background_panorama03.jpg)

of one of the most beautiful sci-fi games.\
![](https://data.simonschreibt.de/gat026/background_panorama02.jpg)

H o m e w o r l d 2

Thanks for reading.

Just kidding. Of course, I have something to say about this. In the company, we look at the art of [Homeworld](https://en.wikipedia.org/wiki/Homeworld) from time to time and bow to the creators of this masterpiece. Once, we talked about how great the background look and how interesting this sketched style is. There is something…some details seem…special to us:

<div>

![](https://data.simonschreibt.de/gat026/vertexcolor_gradient.jpg)

</div>

I mentioned, that this looks a bit like… a vertex color gradient. But they wouldn’t paint the background on geometry, right? I mean…that would have to be a highly tessellated sphere.

The discussion was over, but I wasn’t satisfied and wanted to at least see the textures. So I used some [mod tools](http://www.moddb.com/games/homeworld-2/downloads/homeworld-universe-mod-tools) to extract the Homeworld 2 Demo data, but there were no textures. Only some .HOD files. I used Google and found a thread how to generate these .HOD files from a .TGA. It was said:

> “…scans every pixel of the image then based on contrast\
> it decides whether or not to add a new vertex and color…”

What?

Could it really be, that this is vertex color? Luckily you can watch at .HOD file with CFHodEdit. And another tool can force a wireframe mode. And now look what this brought to light:

This is one\
![](https://data.simonschreibt.de/gat026/wireframe01.gif)

of the most brave\
![](https://data.simonschreibt.de/gat026/wireframe03.gif)

solutions for game art i ever saw.\
![](https://data.simonschreibt.de/gat026/wireframe02.gif)

And here you can see how this influences the sky sphere geometry of the game. Do you see how low the resolution is in the low contrast areas? And how round the sphere is where details were painted?

<div>

![](https://data.simonschreibt.de/gat026/rotating_sphere01.gif)

</div>

I never ever had thought, that this can produce such good results. Oh, and don’t forget that this technique solves two major problems:

1.  You don’t have any problems with DDS texture compression artifacts.
2.  More important from composition perspective: since you can’t get too fine detail (it was said in the tutorial that the base TGA shouldn’t contain too sharp details), the background stays where it should:

In the **background**.

Too often, I see games where the background contains so much noise and details, that you can’t really separate fore-/midground from background.\
The last time I saw this perfect combination of tech & composition was in Diablo 3. [I talk about the 2.5D tree article](https://simonschreibt.de/gat/diablo-3-trees).

Thanks for reading.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 0

</div>

<div>

[Russian Version](http://habrahabr.ru/post/250467/) by [Eliiah](https://twitter.com/Quad_Games) \| [Korean Version](http://woodorl.tistory.com/36) by Woodorl Kim

Some people asked in the [Polycount thread](http://www.polycount.com/forum/showthread.php?t=115889&page=7) how these Homeworld spheres were created. Let’s do it together! What we’ll use here are modding tools. I have no idea how near these are to the original [Relic](http://www.relic.com/) workflow.

## Download

Download [this mod tool collection](http://www.moddb.com/games/homeworld-2/downloads/homeworld-universe-mod-tools) and use the command line tool “HW2BGBuilder”. There’s also “HW2 – Spookysoft – HOD Tool 1.5.0.1” but it didn’t work out very well for me.

## HOD Viewer

For viewing your .HOD file you should use “CFHodEdit 3.1.5” (open your .HOD, then at the bottom of the program scroll to the lat tab “Miscellaneous” and press “HOD Preview”).

## Let’s go!

Ok, first we create a test .TGA to see what we can expect. I would say, this should work well (1024×512, 24bit):

<div>

![](https://data.simonschreibt.de/gat026/blog_testtexture.jpg)

</div>

Create a shortcut to the HW2BGBuilder.exe and drag & drop your texture on it. Let it calculate some stuff and then hit “Space” to start the process and feel like a Matrix hacker while numbers run down the command line.

<div>

![](https://data.simonschreibt.de/gat026/blog_HW2BGBuilder.gif)

</div>

And this is how it looks in “CFHodEdit”. You can clearly see the UV layout of the sphere. Now we know three things:

1.  Don’t add detail at the top/bottom of the texture because it gets stretched a lot.
2.  The left/right side of the texture has to fit to each other to avoid a visible seem.
3.  The colors are brighter than in the original texture, more about this later.

<div>

![](https://data.simonschreibt.de/gat026/blog_testtexture.gif)

</div>

<div>

![](https://data.simonschreibt.de/gat026/blog_pole.jpg)

</div>

Regarding the last point: in Homeworld they painted only smooth gradients where the poles of the sphere are and avoid any visible stretching. Also, the vertices are pretty rare in these areas, which leads to smooth vertex color gradients. Take a look at the geometry around the pole:\
I think this is just awesome. Because of the limitation to use detail only on the horizontal areas, you achieve that the player (hopefully) never looses his orientation.

Now, let’s use a “real” texture. But before that, we have to decrease the output level from 255 to 128 (Photoshop \> Image \> Adjustments \> Levels).

<div>

![](https://data.simonschreibt.de/gat026/blog_source01.jpg)

*Level Output: **255***

</div>

<div>

![](https://data.simonschreibt.de/gat026/blog_source02.jpg)

*Level Output: **128***

</div>

\
After the creation process you’ll find a “\_ref.TGA” which is an edge map the program uses for the sphere creation. I think this looks fascinating. I think the quads are the parts which the program calculates after each other.

<div>

![](https://data.simonschreibt.de/gat026/blog_edgemap.jpg)

*Edge Map*

</div>

And this is how it looks in the viewer. Especially at the top of the big mountain you can see some color bleeding. I didn’t play around with the settings of the “HW2BGBuilder”. Maybe there’s space for improvements, but in general I think the result is pretty good.

<div>

![](https://data.simonschreibt.de/gat026/blog_source.gif)

</div>

The resolution of your source texture has an impact on the sphere intersections and on the course of the polycount.

<div>

![](https://data.simonschreibt.de/gat026/blog_resolution.jpg)

</div>

<div>

![](https://data.simonschreibt.de/gat026/blog_resolution2.jpg)

</div>

\
My last point will be a bit technical. Please correct me if I’m explaining it wrong. There is a good point why I said “Bye” to mathematics and went the way of graphics. :)

- 1 Pixel needs 24 Bit/3 Bytes to be saved (RGB, every channel has 8 Bit)
- 1 Vertex needs a position (XYZ) *and* a vertex color (RGB)

This means, if your source texture contains too massive contrast and detail everywhere, you would get more data than when you use a texture. But the Homeworld backgrounds consist mostly of colors and gradients, and only **sometimes** more detail. So for this purpose, this optimization is awesome.

While writing this article, there were discussions going on how to achieve this poly reduction in zBrush:

- [Computron](http://www.polycount.com/forum/member.php?u=44049) posted his results [here](http://www.polycount.com/forum/showpost.php?p=1798325&postcount=163).
- And [poopinmymouth](http://www.polycount.com/forum/member.php?u=13622) posted a [great link](http://forums.relicnews.com/showthread.php?148734-Homeworld2-Background-Builder-v1-3) where the creator tool is explained with all its parameters.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Oskar Stålberg](https://oskarstalberg.tumblr.com/) used the Homeworld-Background-Idea in [his personal project,](http://oskarstalberg.com/game/planet/planet.html) which looks soooo gorgeous! :,)

<div>

![](https://data.simonschreibt.de/gat026/update1/backgroundExample.gif)

*Source: [Planet Demo by Oskar Stålberg](http://oskarstalberg.com/game/planet/planet.html)*

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Chris Correia](https://twitter.com/ChrizCorr) works on a space game and asked me about the stars in the Homeworld-Backgrounds because they are super-sharp. I remembered having seen a thread like this a while ago and [here it is](https://forums.gearboxsoftware.com/t/background-star-fields/544377/12)!

In fact, the stars are single textures/billboards:

<div>

![](https://data.simonschreibt.de/gat026/update2/1439975908-starfield.jpg)

*Source: [Background Star Fields](https://forums.gearboxsoftware.com/t/background-star-fields/544377/12)*

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Brian Breiholz](https://bsky.app/profile/brianbreiholz.bsky.social/post/3lo22xocgbc2j) implemented this technique and this made him save 196 MB of memory! Visit his [Bluesky Post](https://bsky.app/profile/brianbreiholz.bsky.social/post/3lo22xocgbc2j) for more information.

[Video](https://simonschreibt.de/wp-content/uploads/2013/03/bluesky_brianbreiholz.bsky_.social_3lo22xocgbc2j.mp4)
