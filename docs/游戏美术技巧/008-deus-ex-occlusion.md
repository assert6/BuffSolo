# Deus Ex \&#8211; Occlusion

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2).

Occlusion: Too much, yes! But more important, they thought about how light works. More or less. And even if the effect is a bit too strong, I really like that the corners of the walls are darkened. I’m not sure how they did this, because the occlusion shadow looks very straight. Maybe a light map? But maybe they used vertex color? I have no idea.

<div>

![](https://data.simonschreibt.de/gat008/occlusion01.jpg)

*Source: [Games of Might and Magic](http://gamersofmightandmagic.blogspot.de/2011/05/deus-ex-pc.html)*

</div>

Because of Deus Ex impressed me a lot with this occlusion stuff (besides of the great gameplay & story), I forgive the new “Deus Ex: Human Revolution” that they overuse the occlusion again. I see it as their style:

<div>

![](https://data.simonschreibt.de/gat008/occlusion02.jpg)

*Source: [Eurogame.net](http://www.eurogamer.net/articles/deus-ex-human-revolution-face-off)*

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[This in-depth article](https://nothings.org/gamedev/ssao/) about occlusion was posted in the comment section, and I think it deserves to be mentioned as a new update.

<div>

![](https://nothings.org/gamedev/ssao/IMG_0050.JPG)

*Source: [Corners Don’t Look Like That](https://nothings.org/gamedev/ssao/)*

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

I just realized that Sims 4 uses a mixture of the usual SSAO and also another layer of Ambient Occlusion by placing **custom meshes**:

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_occlusion_01.mp4)

*Source: [Sims 4](https://store.steampowered.com/app/1222670/The_Sims_4/)*

Here the same but as closer view:

[Video](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_occlusion_02.mp4)

*Source: [Sims 4](https://store.steampowered.com/app/1222670/The_Sims_4/)*

There is something unclear to me, though. The game renders the whole scene into a depth buffer first and then generates an SSAO buffer from that data (see below). When the wall is rendered, we do actual see **some** of that AO being applied (green boxes) but we also see areas where the AO is **not** applied (red boxes). I don’t know why that is:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_wall-946x1024.jpg)](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_wall-scaled.jpg)

*Source: [Sims 4](https://store.steampowered.com/app/1222670/The_Sims_4/)*

</div>

By the way: This is the AO texture for the manual setup. I did **not** put the red font in there. It’s like this in the original texture! :)

<div>

[![](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_texture.png)](https://simonschreibt.de/wp-content/uploads/2013/01/sims4_texture.png)

*Source: [Sims 4](https://store.steampowered.com/app/1222670/The_Sims_4/)*
