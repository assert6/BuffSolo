# Dark Maus \&#8211; Top Down Trees

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article or watch the movie.\
Both contain (almost) the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat061/thumbnail_youtube_01_forward.png)](https://youtu.be/2jsmlYNhzFs)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

I noticed a very interesting way how [Dark Maus](http://www.darkmaus.com) handles trees and vegetation. If you would give this assignment to me…

<div>

<div>

Assignment

</div>

<div>

Make a swaying tree.\
You’re allowed to use TWO sprites.

</div>

</div>

…I think my initial reaction would be to just use two sprites as frame animation (**left**) or maybe to separate trunk and tree and animate it (**right**):

<div>

[Video](https://data.simonschreibt.de/gat061/myTrees_01.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

<div>

<div>

Assignment

</div>

<div>

Now make it in top-down perspective.

</div>

</div>

From top … this is a bit harder. Following my first thought this might look like below … not the most convincing animation I must confess.

<div>

[Video](https://data.simonschreibt.de/gat061/myTrees_02.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

Now we’re on the same page when it comes to how my mind was working when I saw the vegetation in Dark Maus:

<div>

[Video](https://data.simonschreibt.de/gat061/smTrees_01.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

As you can see, the wind moves the two sprites around **but** they stay aligned and the parallax effect creates perspective and depth (of course it could also be two textures on planes but as far as I know the game is pure 2D).

**My** first impression was that it looks like leaf-layers visualizing a slightly bending tree. Here’s an example for what I mean:

<div>

[Video](https://data.simonschreibt.de/gat061/myTrees_03.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

<div>

<div>

Interpretation

</div>

<div>

What do you see?

</div>

</div>

You might state that the lower sprite is “just” the shadow of the tree which of course is another view on the things. I like that it’s a bit open for interpretation.\
Either way the smaller plants show this clearer because there the upper and lower layer look sometimes very different:

<div>

[Video](https://data.simonschreibt.de/gat061/smTrees_02.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

I think it’s a very nice idea and it’s fascinating how much depth is achieved by using **two** sprites instead of only one (see the example below).

<div>

[Video](https://data.simonschreibt.de/gat061/myTrees_04.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

The parallax effect sells it soooo much.

<div>

♡♡♡

</div>

Another really nice trick: If you have a big tree and look from top-down, its leafs would **occlude** the player as he walks nearby. The obvious solution is to remove the leafs and just render a trunk but this would make the tree look dried out … or you do it like in the game:

<div>

[Video](https://data.simonschreibt.de/gat061/smTrees_03.webm)

\
Source: [Dark Maus](http://www.darkmaus.com)

</div>

Isn’t that nice? Just the leaf-shadows are enough to tell the story of a leafy tree but by not showing them directly you avoid that the player gets occluded. Nicely done! :)

<div>

<div>

Side Note

</div>

<div>

A tiny additional information.

</div>

</div>

Speaking of leaf-shadows: Some time ago [Kosmonautblog](https://kosmonautblog.wordpress.com/) revealed [in this great article](https://kosmonautblog.wordpress.com/2014/03/04/tomb-raider-static-shadows-trick/) that you can **turn off all shadows** in Tomb Raider you **still** see leaf shadows!

<div>

![](https://data.simonschreibt.de/gat061/tombraider_shadows_thumb.gif)

Source: [Tomb Raider](http://www.tombraider.com/)

</div>

It seems that these are “just” projected textures and not “real” shadows.

I hope you like these little tricks as I much as I do. If not, take the assignment and show us how you would go for it. :)

Have a nice day!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Nicolae Berbece](https://twitter.com/xelubest) mentioned the great looking [Future Unfolding](http://www.futureunfolding.com/) where the trees seem to be made out of separately moving sprites similary to what I described above:

<div>

[Video](https://data.simonschreibt.de/gat061/update1/futureunfolding.webm)

\
Source: [Future Unfolding](https://youtu.be/IuSwNRS5Sy4)

</div>

In fact, reading the [dev blog](http://www.spacesofplay.com/blog/why-we-built-our-own-tech-for-future-unfolding/) of this game: everything is made via particles. Crazy! :D

<div>

![](https://data.simonschreibt.de/gat061/update1/futureunfolding-objects.jpg)

Source: [Why we built our own tech for Future Unfolding](http://www.spacesofplay.com/blog/why-we-built-our-own-tech-for-future-unfolding/)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[MeebleMeeble](https://www.youtube.com/user/MeebleMeeble) mentioned this game called [Brave Fencer Musashi](https://en.wikipedia.org/wiki/Brave_Fencer_Musashi) because they trees are done in a similar fashion (but of course in 3D):

<div>

[![](https://data.simonschreibt.de/gat061/thumbnail_youtube_01_game_forward.png)](https://youtu.be/dWnNk9cC3J8?start=42)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.
