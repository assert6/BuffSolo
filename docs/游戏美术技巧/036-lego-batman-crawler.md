# Lego Batman \&#8211; Crawler

LEGO is awesome. LEGO games are awesome. And – at least for me – this trick is awesome. It’s  about the crawler “chains”. You know, the things around the wheel rims.

<div>

![](https://data.simonschreibt.de/gat036/blog_crawler_02.gif)

Source: [LEGO Batman](http://videogames.lego.com/en-us/batman/about/screenshots/)

</div>

Let me explain, why i think this looks really good: If you wanna do such a “conveyor” animation in  3D, you need to animate some geometry. And depending on your engine you can do this in  different ways:

**Way \#1 “Texture Animation”**\
You could use a texture animation where you let a texture slide over a geometry. This is very easy to setup but the silhouette of the whole thing isn’t that stunning:\
![](https://data.simonschreibt.de/gat036/blog_max_crawler_01.gif)\
**Way \#2 “Geometry Animation”**\
If your engine doesn’t support texture animation and/or you want a nice silhouette you can make a conveyor out of separate geometries. This costs a lot more animation effort and of course more drawcalls since you get more separate objects. The plus side: the silhouette looks more interesting.\
![](https://data.simonschreibt.de/gat036/blog_max_crawler_02.gif)For this, every “plate” just moves one “step” forward and then the animation starts again. You can see this better in the following animation where the  plates “jumps” back when they reached their final position. Every color marks a single object.\
![](https://data.simonschreibt.de/gat036/blog_max_crawler_03.gif)\
**The LEGO Way**\
Let’s look again at the LEGO thingie. Am i the only one who thinks, that this looks like they bent a rubber geometry around the wheel rims? I really like it!

<div>

![](https://data.simonschreibt.de/gat036/blog_crawler_01.gif)

Source: [LEGO Batman](http://videogames.lego.com/en-us/batman/about/screenshots/)

</div>

At first i thought about crazy bend-modify-programmer-stuff but then i checked out the drawcalls/wireframes. I bet you already guessed how they did it. If not, here’s a clue:

<div>

![](https://data.simonschreibt.de/gat036/blog_crawler_wire_01.gif)

Source: [LEGO Batman](http://videogames.lego.com/en-us/batman/about/screenshots/)

</div>

It’s kind of a mixture of both ways.

There’s a big geometry as a base (without crazy silhouette) and in addition several moving smaller parts (which create a great silhouette). Of course you don’t need a texture animation on the base  geometry because there’s no visible texture/structure but it gives the whole thing a good shape.\
![](https://data.simonschreibt.de/gat036/blog_max_crawler_04.gif)![](https://data.simonschreibt.de/gat036/blog_max_crawler_05.gif)With that, they achieved this really cool bended rubber look which i really like. To be honest, i think most people figured out the trick immediately, but personally i wasn’t sure until i saw the wireframe and the separate drawcalls.

<div>

Good work, [Traveller’s Tales](http://www.ttgames.com/). :)

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Thanks to Aurelio (from the comments) who mentioned an interesting thing called “Sub Pivot Point Baker”. Something like this is available in UDK and also packed into [these very good looking tools](http://www.norman3d.com/MaxScriptPack1/). With that it seems to be possible, to have only *one* geometry but with different sub-geometries/elements/parts and everyone of those has it’s own pivot point which would save some draw calls if you would use it on stuff like the crawler.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Evgen Zaitsev](https://www.artstation.com/artwork/X12Ygy) showed how such tracks would be done with modern technology: *“I made a shader, which moves/rotates vertices of the static mesh. Using this shader we implemented metal/rubber caterpillar treads. I also made tool for Maya, which generates all necessary data from spline, and exports it into the GIANTS Engine.”*

<div>

[![](https://data.simonschreibt.de/gat036/update2/farmingSim.gif)](https://data.simonschreibt.de/gat011/update1/update1-AcidAntlion.jpg)

Source: [Artstation from Evgen Zaitsev](https://www.artstation.com/artwork/X12Ygy)
