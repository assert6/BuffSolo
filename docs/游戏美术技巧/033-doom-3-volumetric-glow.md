# Doom 3 \&#8211; Volumetric Glow

Doom 3 is known for its shadows but in the last days something different got my interest: the  volumetric effects around lights.

Before we start, let me point something out: The aura around light is called many things. Here’s some terminology (please correct me if got this wrong):

**[Glare](https://en.wikipedia.org/wiki/Glare_%28vision%29)** occurs when light is too bright and disables seeing sharp. Disappears when the light source isn’t seen directly.

**[Haze](https://en.wikipedia.org/wiki/Haze)** is basically fog and in our case lit by some light. You can see this even the light source isn’t visible!

**[Lens flare](https://en.wikipedia.org/wiki/Lensflare)**  is an effect caused by the imperfection of the camera lens. And it’s an\
Photoshop effect which was heavily overused after it was\
implemented.\
![](https://data.simonschreibt.de/gat033/blog_glare_haze_lensflare.jpg)Below you can see clearly that the Doom 3 light has a nice aura (like haze, since it’s not too strong) and that this aura disappears without directly sight to the light source (acts like glare). [ID](http://www.idsoftware.com/) calls them “flare” in their materials.

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_01.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

I alread knew three ways of doing these light effect.

1.  Render every glow of the frame into a big texture, blur it and overlay it with the the current frame. This costs memory but no special setup by artists. The glow is reduced automatically if the visible light area gets smaller or disappears (like glare).
2.  Place planes with a glowtexture around the light (the planes would have to fade out if you look in a narrow angle at them). This costs not much more memory but the effect stays even you don’t see the source of the light (like haze). Also it takes some time for artist to create these planes around every glowing area.
3.  Place a big glowing sprite which rotates always to the camera. But this wouldn’t work well at rectangular light areas which you find very often in Doom 3.

I created a test object with just a polygon like said in the [documentation of D3](http://www.iddevnet.com/doom3/materials.php) and added a material you find e.g. on the Doom 3 desk lamps:

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_02.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

The effect behaves a bit “weird”, because when you walk near a light source there’s some movement in the aura. Another artifact cen be seen in the first image (orange lights): the lower light cuts into the wall and this cut “moves”. This wouldn’t happen if you place the planes by hand (because they don’t rotate to the camera).

How did [ID](http://www.idsoftware.com/) this effect?  I have no idea and also the Internet does know too much. Only one other guys [asked himself the same question](http://www.gamedev.net/topic/331826-doom-3-light-glow-effect/) but the answers weren’t satisfying. We can at least look at the wireframe:

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_03.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

Isn’t that beautiful? They fold and unfold a (i think) vertex colored mesh in a way, that you always get a volumetric look. I love it!

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_04.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

They draw this geometry only when you’re in front of the light source. If you lose direct sight, it  disappears:

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_05.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

Depending on the angle they fade out the light by turning down the vertex colors. At least i think it’s done via vertex color. Anyway, they fade the effect out in a smooth way – i like it!

<div>

![](https://data.simonschreibt.de/gat033/blog_flares_06.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

If you don’t have much graphic memory and you don’t want to let artist spend a lot of time in  creating this effect by hand, i think this technique is awesome. You only have to create a polygon  (quad) and add a predefined material to it. Also you can set the parameters right in the material which gives you a good control.

Have a nice day!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[I wrote down some notes about 3Ds Max \> Doom 3 Modding](https://simonschreibt.de/gat/doom-3-modding-notes)\
[Reddit Discussion](http://www.reddit.com/r/gamedev/comments/1djnql/doom_3_volumetric_glow/)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[This crazy guy implemented the Doom3-Glow-Tech in its game.](http://yzergame.com/doomGlare.html)\

![](https://data.simonschreibt.de/gat033/update2/wireframe.gif)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

Yzer did a Doom glow implementation a while ago (see Update 2) and based on that, [Hollowdilnik](https://twitter.com/hollowdilnik/status/1538098146588430336?t=DKmh_C8mLR2OS32fdZ3iOA&s=19) did one too! How cool is that?

<div>

[Video](https://data.simonschreibt.de/gat033/update3/tZkQCGEZv8a66idz.mp4)

Source: [hollowdilnik](https://twitter.com/hollowdilnik/status/1538098146588430336?t=DKmh_C8mLR2OS32fdZ3iOA&s=19)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Michael](https://twitter.com/michael_dlb) made a [WebGL Implementation of the Doom glow](https://webgl-doom-glare.vercel.app/)! And even better, you can also find [the source code on github](https://github.com/michaeldll/webgl-doom-glare)! :)\

![](https://data.simonschreibt.de/gat033/update4/webgl_demo_michael_dlb.gif)
