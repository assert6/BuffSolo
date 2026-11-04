# Fallout 3 \&#8211; Edges

<div>

<div>

<div>

</div>

![](https://data.simonschreibt.de/assets/flag_ch.png)

<div>

</div>

<div>

[Chinese Version](http://qiankanglai.me/2016/04/02/fallout3-edges/) by [Kanglai Qian](http://qiankanglai.me)

</div>

<div>

</div>

</div>

</div>

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2). [Update 3](#update3).

A small detail which impressed me a lot (besides the great graphics in Fallout 3) is how they did their worn edges.

In the top part of the image below you can see a very nice broken stone. I think it looks really cool and “high poly”. But if you look at it from the side, you see, that the stone geometry IS pretty low poly (middle part of the image)…

<div>

![](https://data.simonschreibt.de/gat001/fallout3.jpg)

*Source: [Fallout 3](http://fallout.bethsoft.com/)*

</div>

If you look at it from the very near, you can see, that they have a really low poly geometry and two textures on it: the “smooth” stone and the broken edge. And to hide the hard transition between them — or let’s say — to create a pleasant transition, they placed these normal mapped holes.

<div>

![](https://data.simonschreibt.de/gat001/stone_wireframes.jpg)

</div>

<div>

![](https://data.simonschreibt.de/gat001/stone_decaltexture.jpg)

</div>

I investigated the stuff a bit and for anyone who’s interested. Here’s a wireframe of the stone. That’s important, because I thought, maybe they did an additional geometry layer bent around the edges. More about this, at the bottom of this article.\
\
Further, I checked out the textures of the edges. Interesting to say, that Fallout uses half the size of the diffuse map for their normal maps. That’s why in the next image, the resolution of diffuse-/normal map is different. Also, I marked which part of the texture is visible in my screenshot.\
\
By the way, they save their specular map into the alpha channel of the normal map. In the case of these decals, the specular is totally white. I wonder why they just don’t add an alpha channel then. Normally when a texture doesn’t hold an alpha channel, the return value is 1.0 which means “white”. But I’m sure there is some good point I just can’t see.

Let’s talk about the decals. [Throttlekitty](http://www.polycount.com/forum/member.php?u=25486) mentioned that they use decals in a combination with parallax mapping. About the last point I’m not sure, because normally you need a height map for parallax mapping (in addition to the normal map, at least what this [article](http://cowboyprogramming.com/2007/01/05/parallax-mapped-bullet-holes/) says) and this doesn’t seem the case.\
But [wichenroder](http://www.polycount.com/forum/member.php?u=21307) gave me this very interesting [link](http://docs.cryengine.com/display/SDKDOC2/Using+Decals+for+Destroyed+Structures) about the Cry Engine which explains this stuff.

<div>

![](https://data.simonschreibt.de/gat001/stone_wireframes02.jpg)

</div>

<div>

![](https://data.simonschreibt.de/gat001/house_example.jpg)

</div>

But I’m not 100% convinced that they (Fallout 3) used this technique because i can’t see any extra geometry. Even not when I watch the wireframe right in the game (red line was added by me to make clear which wires belong to the stone, you look at the stone from below, above the stone you can see the sky sphere):\
\
After another round of investigation loaded up the [GECK](http://geck.bethsoft.com/) which is a Tool for creating MODs and stuff for Fallout. In there I could see something fascinating. You can blend away everything and this stays:\
\
[Falk](http://www.fa-so.de/) mentioned something: maybe they place the decals in their editor and save this as prefab. Then the level designer could use the prefabs and the decal data is stored wherever. BUT today i talked to a guy at Crytek where another guy (really, at Crytek works another guy??) works which worked at Bethesda in the past. And he (the first mentioned guy) told me, that they (Bethesda) does it exactly the same way as it is in the Cryengine (article mentioned above). OK…possibly I should check out the NIF tools, and maybe there I can see some extra geometry.

Anyway, an interesting note: I asked how they blend away these decals, and it was told to me, that they just delete these decal planes in the LoDs. Clever!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

I asked my colleague Markus if he knows any interesting analyzing tools (because he’s analyzing our own game) and he suggested me the Intel GPA. And with this cool tool (rhyme!) I was able to take this screenshot:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2013/01/fallout3_noalphatest1.jpg)](https://simonschreibt.de/wp-content/uploads/2013/01/fallout3_noalphatest1.jpg)

*Source: [Fallout 3](http://fallout.bethsoft.com/)*

</div>

No, I didn’t paint some black on the texture. I just disabled Alpha1/Alphatest and this is the result. It’s possibly not a proof, but a hint that they used extra geometry for the stuff.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Leonardo Iezzi](https://twitter.com/leonanodotcom) created [an awesome tutorial](https://www.artstation.com/artwork/l3wwa) about this kind of edge-detail:

[Video](https://data.simonschreibt.de/gat001/update2/preview.mp4)

*Source: [Normal Edge Decal Tutorial by Leonardo Iezzi](https://www.artstation.com/artwork/l3wwa)*

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

I moved this update into [a separate article](https://simonschreibt.de/gat/cyberpunk-broken-edges/) because it’s “too cool” to be forgotten here as just a tiny update. :)

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/edge_2_preview_01-2.mp4)

*Source: [Cyberpunk 2077: Phantom Liberty](https://www.gog.com/en/game/cyberpunk_2077_phantom_liberty)*
