# Cel Shading

<div>

<div>

<div>

</div>

<div>

![](https://data.simonschreibt.de/assets/flag_ch.png)

</div>

<div>

[Chinese Version](http://qiankanglai.me/2016/06/10/cel-shading/) by [Kanglai Qian](http://qiankanglai.me)

</div>

<div>

</div>

</div>

</div>

Making a simple comic look (outlines around objects) is pretty easy. If you know how! Some years ago at the Games Academy, a team was building a comic adventure ([Tummy Trundle](http://www.games-academy.de/games/games-projekte.html)) and investigated how to do a comic look in real time. [Falk](http://www.fa-so.de/) was presenting the solution: grab the 3D model, copy it, invert its normals, add a black material to the copied object and then push the faces outwards along their normals. The result looks like that:\
![](https://data.simonschreibt.de/gat007/mrturtle_stepbystep.gif)\
At the end there simply lays one bigger black turtle over the original one. But since the normals of the black turtle are inverted you only see their overlapping parts.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Christopher](http://www.cjonesdev.com/) was so nice to drop two links about different techniques for “real” outlining:

- [Unity Edge Detection](http://docs.unity3d.com/Documentation/Components/script-EdgeDetectEffect.html)
- [Edge Detect Effect Normals](http://docs.unity3d.com/Documentation/Components/script-EdgeDetectEffectNormals.html)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Nicolae Berbece](https://twitter.com/xelubest) just whispered an awesome trick to me: It’s about how to create outlines for a 2D sprite. His idea was to “just” copy the sprite 8 times, colorize and shift them into the 8 directions of the wind:

<div>

[Video](https://data.simonschreibt.de/gat007/update2/moveordie_outline_01.webm)

\
Source: [Move or Die](http://www.moveordiegame.com)

</div>

You might think that up-scaling **one** sprite would be enough. At the first look this seems suitable but you’ll notice several problem areas:

<div>

[Video](https://data.simonschreibt.de/gat007/update2/moveordie_outline_02.webm)

\
Source: [Move or Die](http://www.moveordiegame.com)

</div>

Of course drawing 8 sprites costs more performance but that’s totally fine if you only have small amount of areas where this is necessary. Also you get some great advantages out of this technique!

![](https://data.simonschreibt.de/gat007/update2/advantages.png)

While a “perfect” outline might look a bit boring (demonstrated via Photoshop-Outline) the little trick creates a really nice silhouette for the hair:

<div>

[Video](https://data.simonschreibt.de/gat007/update2/moveordie_outline_advantage01.webm)

\
Source: [Move or Die](http://www.moveordiegame.com)

</div>

Also it works perfect with soft-alpha (see the smooth transitions at his wrists):

![](https://data.simonschreibt.de/gat007/update2/moveordie_outline_advantage02.png)

And my favorite (and of course the most important feature): Simple dots morph to small flowers!

![](https://data.simonschreibt.de/gat007/update2/moveordie_outline_advantage03.png)

I hope you guys like this small trick and thanks to Nicolae for sharing it with us! :,)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Nicolae](https://twitter.com/xelubest) (the creator of Move or Die) just noticed, that the Outlines in Heroes of the Storm are made with a similiar tech like in Move or Die! \<3

<div>

[Video](https://data.simonschreibt.de/gat007/update3/hots_outline_01.mp4)

\
Source: [Heroes of the Storm](http://us.battle.net/heroes/en/)
