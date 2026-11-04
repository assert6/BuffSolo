# Diablo 3 \&#8211; Resource Bubbles

<div>

<div>

<div>

</div>

![](https://data.simonschreibt.de/assets/flag_ru.png)

<div>

</div>

<div>

[Russian Version](http://habrahabr.ru/post/249641/) by [Eliiah](https://twitter.com/Quad_Games)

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

[Korean Version](http://woodorl.tistory.com/38) by Woodorl Kim

</div>

<div>

</div>

</div>

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_bubble_example.gif)

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_bubble_example02.gif)

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_bubble_example03.gif)

</div>

There are 3 things in the world I could look at forever: Fire, other People working and the [Diablo 3](http://diablo3.com/) resource bubbles. I already fell in love with Blizzards art style like you maybe noticed [in my article about their 2.5D trees](simonschreibt.de/gat/diablo-3-trees/). But today we’ll have a deeeep look at Diablos crystal balls and search for the truth.\

Source: [Diablo 3](http://diablo3.com/)

They look so deep. So round. A delicious mix of blur and sharpness. Let me state my initial thought how this could be achieved (long story short: they’re both wrong. I’m on the woodway like we say Germany):

<div>

![](https://data.simonschreibt.de/gat027/blog_1st_thought_wireframe.gif)

</div>

**Woodway 1st**\
Take a polysphere, cut it half and pull some textures over the surface. Why is it wrong? Because i checked the ingame wireframe of the “bubble”. Guess what? It’s *not* a bubble! Here you can see my approach (red sphere) and the Diablo 3 mesh (green) which btw. contains only 218 tris instead of my 960.\

**Woodway 2nd**\
I asked [Neox](http://www.polyphobia.de/) and he suggested to take a sphere, bake it into a normal map and do the rest with a shader. This is a good idea but i couldn’t find such a texture in the Diablo files. So why the hull do i waste your time with this nonsense?\
Because [mikiex](http://www.polycount.com/forum/member.php?u=75360) posted a [great example](http://www.polycount.com/forum/showpost.php?p=1802103&postcount=176) which is similar to Neox’ idea. I think this will be [my next article](https://simonschreibt.de/gat/007-legends-the-world/). For now, just look at the image and see how great the world is wrapping around the sphere. But it’s *not* the way the devil went.

<div>

![](https://data.simonschreibt.de/gat027/blog_007_example.gif)

*Source: [007 Legends : Moonraker – Space Port Walkthrough Part 3](https://www.youtube.com/watch?v=aIyoKCgWqt8)*

</div>

So let’s talk about the right way.

<div>

![](https://data.simonschreibt.de/gat027/blog_bubbles_uvs.jpg)

</div>

<div>

![](https://data.simonschreibt.de/gat027/bubbles_uvs_animation.gif)

</div>

**Hellway 1nd** “UV Layout”\
I was able to extract the “bubble” mesh and had a look at the UVs. And here’s how they look like:\
The UVs are modified (stretched at the border, compressed in the center). Let’s watch what happens when we drop a checker pattern on the bubble and let the UVs move from left to right:\
It maybe doesn’t look like a perfect sphere (more like a round hat) but since the border areas of the bubble are mostly covered by painted reflections or this sad stone angel, it works very well in my eyes. In fact, i think it looks awesome.

<div>

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_bubble_example.gif)

*Source: [Diablo 3](http://diablo3.com/)*

</div>

s\
 

<div>

![](https://data.simonschreibt.de/gat027/bubbles_3planes.gif)

</div>

**Hellway 2nd** “Geometry”\
But moving only *one* texture wouldn’t create this beautiful mix of motion & depth. Thanks to the [D3 model viewer](http://www.cainsarchive.com/) we can see that there’s not only *one* plane.\
666 points for you, if you noticed that these textures contain the totally wrong color & pattern. As an old Diablo 2 player i searched for “Mana” in the files but in Diablo 3 the stuff of the Wizard is called: Arcane Energy. Mana is used by the Witch Doctor.\
But i think they re-use the Mana-Bubble-Mesh since i can’t find any special geometry for the arcane sphere.

<div class="section">

[bb0x](http://www.bb0x.com/) had i great question about the line which appears when your resources aren’t 100% full. This line isn’t bent and he mentioned that they maybe used a 2nd UV layout for this.\
![](https://data.simonschreibt.de/gat027/blog_halffull.jpg)\
Lucky for us that [Julian Love](http://www.diablowiki.net/Julian_Love) mentioned how it was done [here](https://simonschreibt.de/gat/diablo-3-resource-bubbles/#update3).

</div>

 

**Hellway 3rd** “Textures”\
The textures for the wizard resources look like this:

<div>

</div>

<div>

</div>

<div>

![](https://data.simonschreibt.de/gat027/bubble_textures.jpg)

*Source: [Diablo 3](http://diablo3.com/)*

</div>

To be honest, i can’t say how exactly these are blended together. But i want to make some notes:

****\#1**** \
**03** is the alpha channel of **02**. Except for **04** none of the other textures does have an alpha channel.

****\#2****\
I really dig how they let the fluid texture reach a bit *above* the actual filling level. **04** and the 3 other small textures are used for the level line.

<div>

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_bubble_hotline.gif)

*Source: [Diablo 3](http://diablo3.com/)*

</div>

**\#3**\
If you look at it drawcall by drawcall you see a transparent sphere and i think **01** is used as alpha for it. I don’t get why the other stuff is rendered later, but i guess this isn’t how the game handles it.

<div>

</div>

<div>

![](https://data.simonschreibt.de/gat027/blog_drawcalls_extract.gif)

*Source: [Diablo 3](http://diablo3.com/)*

</div>

You reached the end of the article. Simon is too sad to write more because he doesn’t like that he couldn’t find more information about the texture blending. He hopes that Blizzard hires him as a sad angel sitting on the left side of the bubble. Then he could gather more awesome stuff directly from the art heart.

Thanks to these holy programs: [D3TexConv v0.9b](http://forum.xentax.com/viewtopic.php?f=10&t=7320&start=45) & [MPQ Extractor](http://www.zezula.net/en/mpq/download.html) & [Blender](http://blender.org/). Without i wouldn’t have been able to make this article.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

I had the honor to receive more details about the bubbles from [Julian Love](http://www.diablowiki.net/Julian_Love):

> “The textures are all being multiplied together. Not blended. This is where all the color motion complexity comes from. It’s also how the motion of the water line is handled. \[…\] Here is the formula for the water line alpha mask:\
> \
> a = tex1.a \* tex2.a \* 4\
> \
> Also, the water line is being deformed by the UVs, but you can’t easily see that distortion when you look at sphere straight on…”

Because i have not much knowledge about shader code, i asked him if the “\* 4” is for brighten up the textures since multiply darkens them pretty much. His reply:

> Yes, the \*4 at the end brightens it back up significantly. We do the same thing with the color as well, only using \*2. The color formula is \
> \
> rgb = ((tex1.rgb \* text2.rgb \* 2) \* text3.rgb \* 2)\
> \
> Each texture is actually an instance of the same texture, but each stage has a different UV offset, UV scroll speed and UV scale.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[MikieX](http://www.polycount.com/forum/member.php?u=75360) mentioned a really nice [link about shiny balls](http://www.voofoostudios.com/?p=33). Can’t believe that this is just a sprite with heavy pixel shader magic.

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

How awesome is that? [Apex](https://twitter.com/ApexJPN) re-coded the bubble and it even contains a slider to manipulate the fill level! [It’s made with Unity and can be seen here](https://data.simonschreibt.de/gat027/apex/d3bubble.unity3d). Check it out!

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[mourelask](https://www.reddit.com/user/mourelask) re-coded the bubble too: [It’s also made with Unity and can be seen here](https://www.reddit.com/r/Unity3D/comments/3s0ijs/diablolike_healthmana_orb_shader_experiment_in/). And if you wanna know every detail about how he did it, read his [new blog post](http://www.moure.xyz/2015/11/28/unity3d-diablo-like-orb-shader/)!

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

Another re-made bubble! This time it’s coming from [Utamaru56](https://www.youtube.com/user/Utamaru56) and can be [downloaded here](https://drive.google.com/file/d/0B1HneT_G7pCodjJ0a0Vhc2dZZGc/view?usp=sharing&pageId=101315486424887377543&authuser=1).

<div>

[Video](https://data.simonschreibt.de/gat027/update5/D3Orb_capture.webm)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 7

</div>

<div>

Whoop-whoop! Another bubble incoming! This time it’s from [Alice Hinton-Jones](https://twitter.com/AliceHintonJ) and looks very cool. Also, there are details about the making of this effect in her [twitter-post](https://twitter.com/AliceHintonJ/status/1202140619533115392).

<div>

[Video](https://data.simonschreibt.de/gat027/update7/AliceHintonJ.mp4)

Source: [Alice Hinton-Jones Bubble Tweet](https://twitter.com/AliceHintonJ/status/1202140619533115392)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 8

</div>

<div>

I did a small test and thought it might be a nice addition for this article. Like discussed above, for Diablo 3 the bubble was made by modifying the UVs which keeps the majority of the “deformation” in the center of the circular shape. But if you want to let it look more like a “real” sphere, you can modify the geometry instead of the UVs and the result you can see below:

<div>

[Video](https://data.simonschreibt.de/gat027/update8/render_01_small.mp4)

[Higher Resolution Video](https://data.simonschreibt.de/gat027/update8/render_01.mp4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 9

</div>

<div>

I got fantastic responses to [Update 8 on Twitter](https://twitter.com/simonschreibt/status/1233186262229626880) which I need to share with you.\
\
1\. Turns out, [Zerin Labs presented the trick](https://twitter.com/ZerinLABS/status/1155025801714241536) (from Update 8) a long time ago and even with a full explanation how to create the geometry from scratch:

<div>

[Video](https://data.simonschreibt.de/gat027/update9/zerin_preview.mp4)

Source: [Zerin Labs](https://twitter.com/ZerinLABS/status/1155025801714241536)

</div>

2\. [Ben Golus showed how to use a pixel shader](https://twitter.com/bgolus/status/1233279164947451909) to deform the UVs and use only a single quad to get the same effect. And he even [shared the shader code](https://gist.github.com/bgolus/b340a0f37a9b27cf49bc4be1bb1feb39) for those how want to try it out!

![](https://data.simonschreibt.de/gat027/update9/ben_preview.png)

Source: [Ben Golus on Twitter](https://twitter.com/bgolus/status/1233279164947451909)

3\. We got another example, this time from Bruno Afonseca, [how to make the same effect in a shader](https://twitter.com/3dBrunoVFX/status/1233289304526508032) and we got a nice Unreal Material Graph! Super cool! :)

![](https://data.simonschreibt.de/gat027/update9/bruno_preview.jpg)[![](https://data.simonschreibt.de/gat027/update9/bruno_graph.jpg)](https://data.simonschreibt.de/gat027/update9/bruno_graph.jpg)

\

Source: [Bruno Afonseca on Twitter](https://twitter.com/3dBrunoVFX/status/1233289304526508032)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 10

</div>

<div>

Even more cool updates for you.\
\
We got a nice earthy planet from [Stelios](https://twitter.com/stelabouras):

<div>

[Video](https://data.simonschreibt.de/gat027/update10/stelabouras_01.mp4)

Source: [Planet by Stelios](//twitter.com/stelabouras/status/1234212222353772544)

</div>

[Pete](https://twitter.com/pete78clark) sent a good example for this technique besides planets and magical orb-spheres. Also, there is a nice discussion on his Twitter-thread with words like “equirectangular projection” … need to check the dictionary! :D

<div>

[Video](https://data.simonschreibt.de/gat027/update10/pete78clark_01.mp4)

Source: [Ball by Pete](https://twitter.com/pete78clark/status/1234201968253526016)

</div>

[Klemen](https://twitter.com/klemen_lozar) shows some planets too :) Nice composition!

<div>

[Video](https://data.simonschreibt.de/gat027/update10/klemen_lozar_01.mp4)

Source: [Planet by Klemen](https://twitter.com/klemen_lozar/status/1233891210604859392)

</div>

<div>

[Video](https://data.simonschreibt.de/gat027/update10/klemen_lozar_02.mp4)

Source: [Planet by Klemen](https://twitter.com/klemen_lozar/status/1233891210604859392)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 11

</div>

<div>

Thanks to [Tuatara](https://twitter.com/Tuatara_Games/status/1633890191671967746) for sharing their way of bulging UVs!

<div>

[Video](https://data.simonschreibt.de/gat027/update11/tuatara_bulge_uvs.mp4)

Source: [Tuatara Tweet](https://twitter.com/Tuatara_Games/status/1633890191671967746)

</div>

![](https://data.simonschreibt.de/gat027/update11/material.jpg)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 12

</div>

<div>

Ben Cloward is making a tutorial series which demonstrates making a health-bubble like in Diablo frrom scatch. [Check it out here](https://youtu.be/d3VNolKJ_bw?si=N1Sf-EA3_VQb_Qw_)!

<div>

[Video](https://data.simonschreibt.de/gat027/update12/bencloward_01.mp4)

Source: [Fantasy Health Meter Part 1](https://youtu.be/d3VNolKJ_bw?si=iQoX10-wsDuzHLTJ)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 13

</div>

<div>

[Adiyar Aidarbekov posted another example](https://www.linkedin.com/posts/adiyar-aidarbekov_unrealengine-shader-vfx-ugcPost-7293320389135417345-oA0E/?utm_source=share&utm_medium=member_desktop) for a shader which transforms UVs into “bubble”-shape and also provides the full shader graph. Thank you!

<div>

![](https://data.simonschreibt.de/gat027/update13/1738862869479.gif)

<div>

</div>

![](https://data.simonschreibt.de/gat027/update13/1738862889841.gif)

<div>

</div>

</div>

![](https://data.simonschreibt.de/gat027/update13/1738862862050.jpg)

</div>

</div>

<div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 14

</div>

<div>

Super cool **breakdown** about a wiggly Diablo orb created by Punk Kitten. More details [on her ArtStation Page](https://www.artstation.com/artwork/yAbQl5).

[Video](https://simonschreibt.de/wp-content/uploads/2013/03/healthorb1.mp4)
