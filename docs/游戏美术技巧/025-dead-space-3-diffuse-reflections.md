# Dead Space 3 \&#8211; Diffuse Reflections

The reflections in [Dead Space 3](http://www.deadspace.com/) got my interest because they “fade out” the “deeper” they reach into the ground. This is an effect i already tried to understand in [reality](https://en.wikipedia.org/wiki/Reality) and if you have knowledge or links about it, feel free to contact me! I would love to learn more about it.

<div>

![](https://data.simonschreibt.de/gat025/deadspace3.jpg)

Source: [Dead Space 3](http://www.deadspace.com/)

</div>

As far a i know (pls correct me if I’m wrong) this is called [diffuse reflection](https://en.wikipedia.org/wiki/Diffuse_reflection) in the real world.

[e-freak](http://www.polycount.com/forum/member.php?u=22223) mentioned, that this is maybe a tech they call Screenspace-/Real Time Local Reflections in the [CryEngine 3](http://www.mycryengine.com/). Feel free to checkout the [presentation slides](http://www.crytek.com/download/S2011_SecretsCryENGINE3Tech.ppt) (slide 29) about this topic on [their website](http://www.crytek.com/cryengine/presentations).

It’s the opposite of a “perfect” reflection which you can see in a real mirror or [Deus Ex 1](https://en.wikipedia.org/wiki/Deus_Ex):

<div>

![](https://data.simonschreibt.de/gat025/nofade.jpg)

Source: [Games of Might and Magic](http://gamersofmightandmagic.blogspot.de/2011/05/deus-ex-pc.html)

</div>

I would love to know how exactly they did it, but for now i can only guess. For me it seems like a “last rendered frame” fake (i wrote about this [here](http://simonschreibt.blogspot.de/2013/02/sacred-2-crystal-reflexion.html)) because of two points:

***\#1*** Look at the chair to the right. The reflection looks like the image was stretched “down”. This works perfect on objects with mostly vertical edges, but these concave forms say to me “Simon, I’m not raytraced”.

<div>

![](https://data.simonschreibt.de/gat025/deadspace3_2.jpg)

Source: [Dead Space 3](http://www.deadspace.com/)

</div>

***\#2*** You (not you, but Isaac Clarke, the guy on the picture) has a weird influence on the reflection. It looks like he is also “stretched” into the reflection.

<div>

![](https://data.simonschreibt.de/gat025/fake.gif)

Source: [Dead Space 3](http://www.deadspace.com/)

</div>

For the real world, I already could collect two interesting information about diffuse reflections:

***\#1*** They are angle depended. The smaller the angle between the viewer and the reflecting surface, the stronger the reflection. This is why the reflection fades out. It’s called [Fresnel equation](https://en.wikipedia.org/wiki/Fresnel_equations). By the way: the “s” in Fresnel is *not* spoken because this guy was French. So just say “Frenel”.

<div>

![](https://data.simonschreibt.de/gat025/angle.jpg)

</div>

This effect is visible very well in the game when you see it in movement. For that, they get a “Fox Point” because of their smartness. Look how the reflections get stronger the more the camera decreases its angle to the ground:

<div>

<div>

![](https://data.simonschreibt.de/gat025/angle.gif)

Source: [Dead Space 3](http://www.deadspace.com/)

</div>

</div>

***\#2*** They get blurred**.** I’m not sure if this is true, but for me it seems that the reflection is not only faded in their intensity but also blurred the “deeper” it goes. But this isn’t made in Dead Space as far as i see.

<div>

<div>

![](https://data.simonschreibt.de/gat025/blur.jpg)

Source: [pdfcast.net](http://pdfcast.net/foam-gym-floor.html)

</div>

</div>

I really like that the developers invested time into this effect because i liked it already in reality and to see this in a game makes me happy. I hope for more stuff like this on the upcoming next gen consoles.

<div class="section">

I got some nice links which i want to share:\
[Local Image-based Lighting With Parallax-corrected Cubemap](http://seblagarde.wordpress.com/2012/11/28/siggraph-2012-talk/)\
[James made a tech demo of diffuse reflections](http://lightway3d.blogspot.de/2012/05/glossy-screen-space-reflections.html)\
[Litheon does some experiments with real time local reflections](http://www.gamedev.net/blog/1323/entry-2254101-real-time-local-reflections/)

</div>

<div class="section">

[Physical Based Lighting of the new Killzone (PS4)](https://www.youtube.com/watch?v=_29M8F-sRsU&feature=youtu.be)\

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Nicolae](https://twitter.com/xelubest) recorded this video for us and shows how the reflections in Deus Ex were made! The classic mirrored-geometry trick! \<3

By the way, he also shared the console command to actually enable the wireframe:

In order to get this effect set launch option on the game on steam **“-hax0r”** then in-game, press **“Y”** for chat, and press **backspace** until you delete the **“TeamSay”** and then just enter the command after the the ones you need are:

- **“ghost”** for noclip
- **“set DeusEx.JCDentonMale Airspeed 10”** for better movement control
- **“rmode 1”** to make wireframes visible

And to get rid of the **HUD**:

togglecrosshair\
togglehitdisplay\
togglecompass\
toggleaugdisplay\
toggleobjectbelt\
toggleammodisplay

<div>

[Video](https://data.simonschreibt.de/gat025/update1/reflections_01.mp4)

\
Source: [Deus Ex 1](https://en.wikipedia.org/wiki/Deus_Ex)

</div>

And he provided this video from a game, we’re not exactly sure about how it is named. If you know the name, let us know!

<div>

[Video](https://data.simonschreibt.de/gat025/update1/reflections_02.mp4)

\
Source: [Wii Sports Resort](https://de.wikipedia.org/wiki/Wii_Sports_Resort)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

If you’re interested in Sceen Space Reflections, there is [this super cool article](https://www.gamasutra.com/blogs/JoostVanDongen/20201022/372121/Screen_Space_Reflections_in_Blightbound.php) about Blightbound’s SSR with many images and tricks.

<div>

![](https://data.simonschreibt.de/gat025/update2/4YkxjN8Ec8.gif)

Source: [Screen Space Reflections in Blightbound](https://www.gamasutra.com/blogs/JoostVanDongen/20201022/372121/Screen_Space_Reflections_in_Blightbound.php)
