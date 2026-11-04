# Fallout 4 \&#8211; Wasteland Eyes

<div>

<div>

<div>

<div>

Wasteland Diary – Doctor Kron

</div>

<div>

</div>

<div>

Today a woman with **imploded** head came to me. Only eyes and teeth were left but everything else was fine. Her eyeballs looked great.

</div>

<div>

![](https://data.simonschreibt.de/gat054/eyes_acunity.png)\
Source: [www.eggplante.com / Funny Assassins Creed Unity Bug](http://www.eggplante.com/2014/11/26/ubisoft-offering-free-dlc-apologize-assassins-creed-unity-bugs/)

</div>

</div>

</div>

<div>

![](https://data.simonschreibt.de/gat054/pipBoy_symbol.png)

</div>

</div>

<div>

<div>

<div>

<div>

Wasteland Diary – Doctor Kron

</div>

<div>

</div>

<div>

This morning a guy came to me – also with an imploded head. The weird thing: his eyes … were not eyeballs!

</div>

<div>

![](https://data.simonschreibt.de/gat054/eyes_fo4.png)\
Source: [www.gamesradar.com / Funny Fallout 4 Bug](http://www.gamesradar.com/best-and-worst-fallout-4-glitches-so-far/)

</div>

<div>

Instead, his eyes are basically bent planes. How does this guy look left and right?

</div>

<div>

[Video](https://data.simonschreibt.de/gat054/eyeGeometry.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

</div>

</div>

<div>

![](https://data.simonschreibt.de/gat054/pipBoy_symbol.png)

</div>

</div>

<div>

<div>

<div>

<div>

Wasteland Diary – Doctor Kron

</div>

<div>

</div>

<div>

I investigated a bit further and looked from behind into the guys head (wasn’t too hard since it’s already open). Interesting: Instead of moving the eyeballs via bones, only the eye-texture is moving along the surface:

</div>

<div>

[Video](https://data.simonschreibt.de/gat054/textureAnimation.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

<div>

Maybe he’s a Synth? Anyway, it’s a really nice trick because by **not** using a full sphere as eyeball you save:

</div>

<div>

- polygons
- two bones
- and of course the skinning information for the eye

</div>

<div>

The eyes seem to be controlled via shader and I suspect that somehow the shader can react to the surrounding world because characters can directly stare at me.

</div>

<div>

[Video](https://data.simonschreibt.de/gat054/eyeStaring.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

</div>

</div>

<div>

![](https://data.simonschreibt.de/gat054/pipBoy_symbol.png)

</div>

</div>

<div>

<div>

<div>

<div>

Wasteland Diary – Doctor Kron

</div>

<div>

</div>

<div>

I contacted some colleagues for opinions and [Dr. Med. Schindler](http://gamepat.de/) stated that this technique might be problematic when you want slightly animate the flesh around the eyes when they move.\
Normally you would just skin the flesh with a low percentage value to the eye-bones (which we expect to not exist in this case).

</div>

<div>

\
But on the other side: Somehow they make it happen to synchronize eye-movement and eye-lid, so maybe even more fleshy-interaction would be possible?

</div>

<div>

[Video](https://data.simonschreibt.de/gat054/eyelidSync.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

<div>

[Prof. Dr. Schaika](http://www.marcelschaika.com/) suspected that there might be bone-limits or other performance-relevant reasons while [Dr. Dr. Unger](http://polyphobia.de/) mentioned that this technique is very interesting for cartoon-characters where the eyeball can’t be spherical like in this example where the eye is more shaped like a cylinder:

</div>

<div>

![](https://data.simonschreibt.de/gat054/vaultBoy.png)\
Source: [Fallout 4 Vault Boy](http://gadgetsin.com/tag/fallout-4)

</div>

<div>

Another reason to make the eyes like that could be that it was just easier and/or faster to do. Especially when it comes to fit the eyeballs to the different faces which can be fiddly work. In conclusion I can only say that it’s a very interesting approach but the **why** will be a secret.\
If you read this diary and originate from the Bethesda-Vault, feel free to take a Brahmin, come over and tell us the whole story about the mysterious eyes of the wasteland.

</div>

</div>

</div>

<div>

![](https://data.simonschreibt.de/gat054/pipBoy_symbol.png)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[jakkarth](https://www.reddit.com/user/jakkarth) mentioned this great article about how eyes where made in Zelda, which looks like a very similar technique: [read the article](http://www.benjones.us/twilight-princess-eyes-breakdown/).

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Terazilla](https://www.reddit.com/user/Terazilla) wrote a really interesting technical assumption how such a system could work in detail. [Read the comment](https://www.reddit.com/r/gamedev/comments/3t5swh/i_wrote_a_small_article_about_the_eyes_of_the/cx3pz7e).

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[RocketBeans](https://twitter.com/TheRocketBeans) presented a small Bloodborne Glitch which fits well to this article. :)

![](https://data.simonschreibt.de/gat054/eyes_bloodborne.gif)
