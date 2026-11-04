# Airborn \&#8211; Trees

I like trees. Of course there are many ways of creating them (e.g. [explained in this wiki article from polycount](http://wiki.polycount.com/wiki/Foliage)) but the tree of [Airborn](https://www.moddb.com/mods/airborn) got my special attention because when I saw it the first time, I thought:

> **“Wow, this looks soo *fluffy*!”**
>
> <div>
>
> ![](https://data.simonschreibt.de/gat022/0909_500.jpg)
>
> *Source: [Airborn](https://www.moddb.com/mods/airborn)*
>
> </div>
>
> I asked in [their polycount thread](http://polycount.com/discussion/62779) how it’s done and the solution is pretty “simple”. [KatziImSack](http://www.mvirks.com/) [replied](http://polycount.com/discussion/comment/1665243/#Comment_1665243) and here is the picture:
>
> <div>
>
> ![](https://data.simonschreibt.de/gat022/1109_500.jpg)
>
> </div>

Another thing I like about trees: you have to care about the leafs, because normally the shading would make their unlit faces pretty dark. So you need some kind of “translucency”.\
I asked [Neox](http://www.polyphobia.de/) and the answer is: They modified the normals. This means they used the inner “bubble” object as a base and “projected” the normal orientation of it to the leaf “cloud”. So you don’t get too dark/bright faces in the wrong place, but a very nice and soft shadow gradient all over the leafs.

<div>

![](https://data.simonschreibt.de/gat022/normalthief.jpg)

*Normal Transfer Script: [SlideNormalThief](http://slidelondon.com/_downloads/SlideNormalThief/SlideTools-SlideNormalThief.rar) @ [Slide London](http://slidelondon.com/)*

</div>

If you think i didn’t explain it good enough, feel free to [read more about this in the polycount wiki](http://wiki.polycount.com/wiki/VertexNormal). There you also find the mentioned script which makes the copy process possible. And of course this link, which is so awesome I have to post it here: [It’s about the shading of grass](https://translate.google.com/translate?hl=en&ie=UTF8&prev=_t&rurl=translate.google.com&sl=pl&tl=en&twu=1&u=http://wypierpapier.blogspot.com/2010/02/vertex-normal-tutorial.html).

[Warby](http://www.warby.de/) told me another very pleasant advantage about this technique: You avoid too many transparent planes being rendered over each other. The big blob mesh in the middle culls most of them, so you only need to care about the stuff of the front/sides.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Megan Varde](https://twitter.com/mvardeparty) was so inspired that she made these cool trees. \<3 \<3 \<3

![](https://data.simonschreibt.de/gat022/update1/treeexample01.jpg)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Dave](https://makeitjellybit.tumblr.com/) mentioned another great example for trees using a similar tech:

![](https://data.simonschreibt.de/gat022/update2/treeexample02.jpg)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Emory](https://twitter.com/EmoryIsMe) has [created a TUTORIAL](https://forums.unrealengine.com/showthread.php?152750-Spherical-Normals-for-Trees-(Blender)&p=751757) about how to adjust the Normals in Blender, to achieve similar results like the Airborn tree. Should this tutorial-link be dead or offline in the future for some reason, I stored it as a picture [on my server](https://data.simonschreibt.de/gat022/update3/tutorial_01.png).

![](https://data.simonschreibt.de/gat022/update3/emory_01.jpg)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

Just found [this great tutorial](https://80.lv/articles/creating-stylized-leaves-in-maya/) (also [available on Gumroad](https://rdurand.gumroad.com/l/BoFGo)) by [Romain Durand](https://www.artstation.com/romaindurand) and had to post it here! :)

<div>

![](https://data.simonschreibt.de/gat022/update4/romain_tree_01.PNG)

*Source: [Romain Durand](https://www.artstation.com/artwork/9QGVy)*

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

There is a massive amount of programming magic presented in the fresh talk [“Rendering Tiny Glades With Entirely Too Much Ray Marching”](https://youtu.be/jusWW2pPnA0) by [Tomasz Stachowiak](https://bsky.app/profile/h3r2tic.bsky.social), but the trees stuck out to me. Instead of having an artist place little cross-plane-meshes all around a blob-mesh, here are the faces themselves are turned into camera facing billboards!

<div>

![](https://data.simonschreibt.de/gat022/update5/tinyglade_tree.gif)

*Source: [Rendering Tiny Glades With Entirely Too Much Ray Marching](https://youtu.be/jusWW2pPnA0)*

</div>

I tried to find out a bit more about this, and indeed there is [this reddit thread by pomperi](https://www.reddit.com/r/Unity3D/comments/jhwfkj/fluffy_trees_using_custom_shader_that_turns_quad/) with some more information in the comments:

[Video](https://data.simonschreibt.de/gat022/update5/pomperi%20_tree_cut.mp4)

*Source: [Fluffy trees, using custom shader that turns quad mesh into billboards](https://www.reddit.com/r/Unity3D/comments/jhwfkj/fluffy_trees_using_custom_shader_that_turns_quad/)*

> The tree crown consists of a quadrangulated mesh, where each quad face is unwrapped individually to 0-1 in uv space. The shader remaps the uv to -1 to 1 and is then multiplied with the view matrix to transform the uvs into view space, and are then used as a vertex offset in the vertex shader, which makes each face look towards the camera.

Oh, and thank you very much [Belzecue for mentioning](https://bsky.app/profile/belzecue.bsky.social/post/3lcun72xrtk2b), that Pontus actually made a full tutorial about that process! Click below!

<div>

![](https://data.simonschreibt.de/gat022/update5/youtube_thumbnail.jpg)

*[Source: Fluffy stylized trees tutorial, using quadmesh-to-billboards shader in Unity](https://youtu.be/iASMFba7GeI)*

</div>

And [Arvin mentioned](https://www.linkedin.com/feed/update/urn:li:ugcPost:7271840298459176960?commentUrn=urn%3Ali%3Acomment%3A%28ugcPost%3A7271840298459176960%2C7271898519840419840%29&dashCommentUrn=urn%3Ali%3Afsd_comment%3A%287271898519840419840%2Curn%3Ali%3AugcPost%3A7271840298459176960%29), another tutorial:

<div>

![](https://data.simonschreibt.de/gat022/update5/youtube_thumbnail_2.jpg)

*[](https://youtu.be/flbnFFZWcsc)Source: [Fluffy Foliage, Wind and Subsurface Scattering](https://youtu.be/flbnFFZWcsc)*

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 6

</div>

<div>

I just found [this article](https://kidswithsticks.com/creating-stylized-art-inspired-by-ghibli-using-unreal-engine-4/) about the process of creating stylized foliage using the methods above, but described for Blender.

<div>

[![](https://simonschreibt.de/wp-content/uploads/2013/02/example.png)](https://simonschreibt.de/wp-content/uploads/2013/02/example.png)

*Source: [Kids with Sticks](https://kidswithsticks.com/creating-stylized-art-inspired-by-ghibli-using-unreal-engine-4/)*

</div>

[Video](https://simonschreibt.de/wp-content/uploads/2013/02/tree_shading_small.mp4)

*Source: [Kids with Sticks](https://kidswithsticks.com/creating-stylized-art-inspired-by-ghibli-using-unreal-engine-4/)*
