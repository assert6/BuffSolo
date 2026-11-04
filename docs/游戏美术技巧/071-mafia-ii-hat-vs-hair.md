# Mafia II \&#8211; Hat vs. Hair

This article was updated. Jump to [Update 1](#update1).

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article or watch the movie. Both contain (almost) the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat071/thumbnail_youtube_01_forward.png)](https://youtu.be/QkgEWgjPVS0)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

I stumbled across this funny video and after a short period of lolling I was thinking… maybe this isn’t a bug at all!

<div>

[Video](https://data.simonschreibt.de/gat071/gameFails_01.mp4)

Source: [Artificial Stupidity (Game Fails \#305)](https://youtu.be/_mXAL4HjRQY)

</div>

What we see here is **either** the result of a little torture fun of an opposing Mafia family or it’s a neat little trick to avoid **clipping** between hat and hair (only that the guy in the video has no hat – which is the **actual** bug).

Here is how it looks when you just put a hat on a Mafia II guy:

<div>

[Video](https://data.simonschreibt.de/gat071/blender_clipping_head_604.mp4)

</div>

What can we do about the clipping? We already saw the solution in the first video. They just compress the upper head a bit:

<div>

![](https://data.simonschreibt.de/gat071/clippingOK_01.png)

[Mafia II](https://en.wikipedia.org/wiki/Mafia_II)

</div>

But how did they do it? At first I thought it’s a vertex shader pushing the vertices a bit but I couldn’t find proof by studying the draw calls.\
So I got some mod tools ([M2Toolkit](https://mafiamods.com/mods/mafia-2-toolkit/) and [M2CharMC](https://cgig.ru/en/2011/01/converting-3d-model-from-mafia-2-en/comment-page-1/)), extracted the meshes and found something! There is a bone called “**HairScale**” in the rig and this is how it looks when scaling it up and down:

<div>

[Video](https://data.simonschreibt.de/gat071/blender_scaling_01_604.mp4)

</div>

Voilà! With that, we can put the hat on, scale the hair bone down and schwups, our little Mafia men is happy!

<div>

[Video](https://data.simonschreibt.de/gat071/blender_scaling_02_604.mp4)

</div>

I hope you liked the article! Feel free to follow me on [Twitter](https://twitter.com/simonschreibt), check out my [Artstation](https://www.artstation.com/simont) and/or leave me a comment.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Found this video [Inside Disco Elysium – graphics studies](https://youtu.be/vp5mtj2tJMQ?si=i4x4_9XnK4oHi3F3&t=188) which reveals a similar technique in Disco Elysium: Here, parts of the body are scaled depending on the cloth.

Putting pants on makes the legs thinner (orange outline):

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_pants_small.gif)](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_pants_small.gif)

*Source: [Disco Elysium](https://de.wikipedia.org/wiki/Disco_Elysium)*

</div>

<div>

[Video](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_02_pants_slim.mp4)

</div>

</div>

Adding a shirt scales torso (orange outline):

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_shirt_small.gif)](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_shirt_small.gif)

*Source: [Disco Elysium](https://de.wikipedia.org/wiki/Disco_Elysium)*

</div>

<div>

[Video](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_02_shirt_slim.mp4)

</div>

</div>

Interesting: Putting a jacket **on top of the shirt**, makes the shirt scale as well (blue outline). Also look how the feet deforms when a show is put on it (orange outline, in the shot only 1 shoe is worn):

<div>

<div>

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_everything_small.gif)](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_everything_small.gif)

*Source: [Disco Elysium](https://de.wikipedia.org/wiki/Disco_Elysium)*

</div>

</div>

<div>

[Video](https://simonschreibt.de/wp-content/uploads/2023/12/wearing_animation_02_everything_slim.mp4)

</div>

</div>

There is one open question, though: How exactly does the scaling work? In the Mafia game, a bone was scaled.\
For Disco Elysium, we either have several additional bones as well, or it’s done via vertex shader (pushing the vertices inward along their normal orientation). If so, I guess the body is painted with different vertex color masks to allow for scaling different parts (e.g. legs) and leaving others untouched (e.g. torso).\
Or could there be another solution? What do you think?
