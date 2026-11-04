# Left 4 Dead 2 \&#8211; Puke

We have liquids in our stomachs and some people like the play around with them. I never understood that. Until i saw the Boomer bile/puke flask in [Left 4 Dead 2](http://www.l4d.com/game.html). It’s a detail (at the characters belt, there is a high quality version of it for holding it in the hand in 1st person view). But, *what* a detail! It has some kind of physics!

<div>

![](https://data.simonschreibt.de/gat015/puke01.gif)

Source: [Left 4 Dead 2 Authoring Tools](https://developer.valvesoftware.com/wiki/Authoring_Tools/SDK_%28Left_4_Dead_2%29)

</div>

The solution is “simple” but not less stunning to me. Thanks to [Lino](http://lino3d.wordpress.com/) (he told me about these [L4D2 Authoring Tools](https://developer.valvesoftware.com/wiki/Authoring_Tools/SDK_%28Left_4_Dead_2%29)) i can bring you good pictures of the investigation.

Here you can see how they did it. They have one bone which reacts the your movement. This bone controls the upper verts of the liquid. The rest is skinned to the second bone. You can see how the cylinder deforms at the side during strong movement.

<div>

![](https://data.simonschreibt.de/gat015/puke02.gif)

Source: [Left 4 Dead 2 Authoring Tools](https://developer.valvesoftware.com/wiki/Authoring_Tools/SDK_%28Left_4_Dead_2%29)

</div>

I’m happy that the did this “cheap” trick, ignoring that there is some deformation which wouldn’t appear with a *real* fluid simulation. Because so i could understand it. :)

It would have been totally OK if they would have pre-animated this. Or just do nothing with the liquid inside of the flask. So why I’m so exited?\
When i worked on [Sacred 2](http://www.sacred2.com/),we tried to make some eyes (growing at the ground, it was a spooky forest) look at you. The idea was to add a bone and let them always point at the player. This never made it into the game. It was too complicated to put this feature into the renderer for the short amount of time we had left. Of course we had other more important things to do that short before the release date.\
That’s why I’m always impressed when such details make it into games. Because i know, that (almost) nothing is easy and the most cool things need a lot of time to implement.

<div>

![](https://data.simonschreibt.de/gat015/sacred2_01.gif)

Source: [Sacred 2 “Ice & Blood”](http://sacred2.com/)

</div>

But on the other side, we made it possible pretty fast to destroy these eyes. Then, a new eyeball spawned but this time with physic. This means you could play football with it. :) This example shows, that sometimes it *is* easy to implement stuff. (Sorry for the bad performance of the following GIF, my machine isn’t that strong):

<div>

![](https://data.simonschreibt.de/gat015/sacred2_02.gif)

Source: [Sacred 2 “Ice & Blood”](http://sacred2.com/)

</div>

[Valve](http://www.valvesoftware.com/), you have my great respect! And if you would be a men and i would be a woman, i would like to have a baby with you.

P.s. If you’re interested in the wireframe of the bad boy:

<div>

![](https://data.simonschreibt.de/gat015/puke_wireframe.jpg)

Source: [Left 4 Dead 2 Authoring Tools](https://developer.valvesoftware.com/wiki/Authoring_Tools/SDK_%28Left_4_Dead_2%29)

</div>

<div>

P.s.s. If you have problems with the tools because they say that something doesn’t exist, try [this workaround](http://forums.steampowered.com/forums/showpost.php?p=20861265&postcount=4).

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Tyler]() demonstrates his great Unreal 4 shader [in this post](http://polycount.com/discussion/134716/faking-fluid-in-a-container-ue4) to create a similar effect like shown above.

<div>

![](https://data.simonschreibt.de/gat015/update1/D7696.png)

Source: [Faking fluid in a container \[UE4\]](http://polycount.com/discussion/134716/faking-fluid-in-a-container-ue4)

</div>

And here’s his Shader-Network. Thanks for sharing Tyler!! :)

<div>

[![](https://data.simonschreibt.de/gat015/update1/fw09L.png)](https://data.simonschreibt.de/gat015/update1/fw09L.png)

Source: [Faking fluid in a container \[UE4\]](http://polycount.com/discussion/134716/faking-fluid-in-a-container-ue4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Jay](https://twitter.com/watchyrstep) and [Michael](https://twitter.com/Juicefoozle) create very cool liquid stuff!

<div>

[Video](https://data.simonschreibt.de/gat015/update3/liquid_01.mp4)

\
Source: [Liquid done by Jay](https://twitter.com/watchyrstep/status/892130669689753601)

</div>

</div>

<div>

[Video](https://data.simonschreibt.de/gat015/update3/liquid_02.mp4)

\
Source: [Liquid done by Michael](https://twitter.com/Juicefoozle/status/892498515028574208)
