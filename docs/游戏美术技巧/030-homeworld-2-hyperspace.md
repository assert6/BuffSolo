# Homeworld 2 \&#8211; Hyperspace

Do you remember the days where i just mentioned *what* impressed me instead of *how* it was made? Today it’s like that. But i hope you’ll enjoy the article anyway. Oh and by the way: feel free to suggest games or tricks you think this blog should cover.

When ships jump around in Homeworld, there’s a neat **Hyperspace Effect**:

<div>

![](https://data.simonschreibt.de/gat030/blog_hyperspace_01_hq.gif)

Source: [Homeworld 2](http://www.relic.com/games/homeworld/)

</div>

I would state 3 points why this is technical kind of complicated:

- You have to “cut” the ship and render only a part of it
- You have to “fill” the cut surface
- You *can* create a white “outer glow” around the cut

Feel free to put your Sherlock hat on and guess how [Relic](http://relic.com/) did this effect. If you need some clues, here’s what i got:

**Clue I**\
I thought, maybe the ship geometry is completely there but drawn transparent behind the plane. But the wireframe tells a different story:\
![](https://data.simonschreibt.de/gat030/blog_hyperspace_01_lq_wire.gif)**Clue II**\
The ship *doesn’t* move through the plane. *The plane* moves through the ship. And it uses the ship coordinate system – or it’s just “linked” to the ship (because it moves with the ship):\
![](https://data.simonschreibt.de/gat030/blog_hyperspace_02.gif)

<div class="section">

[Kurt Russell Fan Club](http://mikeblackney.com/) mentioned, that it’s maybe done via [this technique](http://github.prideout.net/clip-planes/). But until a Homeworld Dev gets in contact with us, we won’t know.

</div>

I’m sorry about the missing background information but i can talk about one interesting thing i learned during the investigation:

<div>

DirectX or OpenGL?

</div>

None of the tools i usually use to have a deeper look were working with Homeworld. Maybe it doesn’t use DirectX? But how can i find out, which mode my graphic card is running?

I asked the [Internet](http://www.polycount.com/forum/showthread.php?t=119327) and some coders but  it seems that there’s no tool for it. But you can check which .DLLs are laying in the game directory and/or check which file are loaded with [Process Monitor](http://technet.microsoft.com/en-us/sysinternals/bb896645.aspx).

I found out that Homeworld uses OpenGL and thanks to the great [GLIntercept](https://code.google.com/p/glintercept/) i was able to force a wireframe mode.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png) Update 1

</div>

<div>

[Lino](http://linolafett.deviantart.com) just showed me a video how [Elite: Dangerous](https://www.elitedangerous.com/) does a very similar effect but covering the “cut” with a cloud (at 00:09):

<div>

[![](https://data.simonschreibt.de/gat030/thumbnail_youtube_01_forward.png)](https://youtu.be/de78Odrw6KE)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

And here are other really nice looking “jump-in” effects:

<div>

![](http://i.imgur.com/DPOQTJG.gif)

Source: [Everspace](http://everspace-game.com)

</div>

<div>

![](http://giant.gfycat.com/AlienatedScarceJuliabutterfly.gif)

Source: [Eve Online](https://www.eveonline.com/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png) Update 2

</div>

<div>

This [Space Travel Asset](https://www.assetstore.unity3d.com/en/#!/content/39843) just got mentioned in the comments and might be useful for some people! :)

<div>

![](https://data.simonschreibt.de/gat030/spaceTravelUnity.gif)

Source: [Unity Asset Store](https://www.assetstore.unity3d.com/en/#!/content/39843)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png) Update 3

</div>

<div>

This video by [Chris Murph](https://twitter.com/highlyspammable?lang=es) has a part at the beginning where he shows how to create an effect very similar to the homeworld-hyperspace-effect! Not saying it’s done like this in Homeworld, but it’s a very cool solution! :)

<div>

![](https://data.simonschreibt.de/gat030/update3/asteroid_demo.gif)

Source: [Getting Started with Technical Art in Unreal Engine 4](https://www.youtube.com/embed/WzeeXMcui_0)

</div>

This is the full video:

<div>

[![](https://data.simonschreibt.de/gat030/thumbnail_youtube_02_forward.png)](https://youtu.be/WzeeXMcui_0)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png) Update 4

</div>

<div>

Thanks [Ben](https://twitter.com/bgolus/status/902254343474241536) for mentioning [this great article](http://www.alanzucconi.com/2016/10/02/3d-printer-shader-effect-part-1/) created by [Alan Zucconi](https://twitter.com/AlanZucconi). It’s about printing stuff in 3D. :)

<div>

![](https://data.simonschreibt.de/gat030/update4/08.gif)

Source: [3D Printer Shader Effect – Part 1](http://www.alanzucconi.com/2016/10/02/3d-printer-shader-effect-part-1/)
