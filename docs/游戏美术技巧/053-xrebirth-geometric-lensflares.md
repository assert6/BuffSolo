# X:Rebirth \&#8211; Geometric Lensflares

Lensflares are usually done by using textures (like the one below) which are oriented to the camera or may also be created via post effect.

<div>

![](https://data.simonschreibt.de/gat053/lensflareTexture_unreal.png)

Source: [forums.unrealengine.com](https://forums.unrealengine.com/showthread.php?19725-ue4-lens-flare%EF%BC%9F%EF%BC%9F%EF%BC%9F%EF%BC%9F&p=97280&viewfull=1#post97280)

</div>

For [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php) we used textures at first but had some problems with compression artifacts especially when we had huge lensflares like the haze around the sun which dominates big parts of the screen.

I learned a really interesting trick from our Art-Director [Alex](http://www.abalakin.de/) which is to not use textures at all. Let’s recap: Normally you have a quad with a texture on it:

![](https://data.simonschreibt.de/gat053/vertexColor_commonWay.png)

But if you invest a bit more geometry like here in this triangle-wheel, define the center-vertex as white, the outer ones black and then set its material to **additive** blending, you’ll end up with a very similar result:

![](https://data.simonschreibt.de/gat053/vertexColor_egosoftWay.png)

In [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php) we used this for all elements of our lensflares:

<div>

![](https://data.simonschreibt.de/gat053/vertexColor_lensflareExample_01.png)

Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

Here’s an example video showing the different elements in a “real-world”-example.\
**HIGH-RES** version: [mp4](https://data.simonschreibt.de/gat053/lensflare_wireframes_1280.mp4)/[webm](https://data.simonschreibt.de/gat053/lensflare_wireframes_1280.webm)

<div>

[Video](https://data.simonschreibt.de/gat053/lensflare_wireframes.webm)

\
Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

I’m not exactly sure if the extra geometry steals more performance than “real” textures would, but with this system we made sure that no compression artifacts appeared and if I look at the results I think this tech is quiet promising:

<div>

![](https://data.simonschreibt.de/gat053/vertexColor_lensflareExample_02.png)

Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

What do you think about this approach? Do you like it? Do you know similar stuff? Let me know in the comments or via [mail](/cdn-cgi/l/email-protection#acdfc5c1c3c2ecdfc5c1c3c2dfcfc4dec9c5ced882c8c9), [twitter](https://twitter.com/simonschreibt) or [facebook](https://www.facebook.com/simonschreibtblog)!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[CeeJayDK](https://www.reddit.com/user/CeeJayDK) shared two great links related to [Triangulation](http://www.humus.name/index.php?page=Comments&ID=228&start=0) and a [Particle Trimming Tool](http://www.humus.name/index.php?ID=266) which explain why the geometric-lensflares might be a bit less performant than using textures. But like he sais: The only way to find out is testing. :)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Froyok](https://twitter.com/Froyok) created a HUGE post about lens flares: [Custom Lens-Flare Post-Process in Unreal Engine](https://www.froyok.fr/blog/2021-09-ue4-custom-lens-flare/)! Don’t get discouraged about the title, it’s not “just” about Unreal, it contains a massive amount of information on how (and why) lens flares form with great examples from the real-world, film and games. Wow!

[![](https://data.simonschreibt.de/gat053/update2/preview.gif)](https://www.froyok.fr/blog/2021-09-ue4-custom-lens-flare/)
