# Diablo 3 \&#8211; Wings of Angels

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

[![](https://data.simonschreibt.de/gat060/thumbnail_youtube_01_forward.png)](https://youtu.be/QlmxhCuD31o)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

I really like the design of Tyrael in the Diablo games and I **LOVE** the design and animation of his wings:

<div>

[Video](https://data.simonschreibt.de/gat060/d2d3_cutscene_01.webm)

\
Source: [Diablo II](http://eu.blizzard.com/en-gb/games/d2/) & [Diablo III](http://us.battle.net/d3/en/)

</div>

Not only in the great cutscene but also directly in [Diablo II](http://eu.blizzard.com/en-gb/games/d2/) it was possible to admire them:

<div>

![](https://data.simonschreibt.de/gat060/d2_tyrael.gif) Source: [gamepedia.com](http://diablo.gamepedia.com/Tyrael_(Diablo_II))

</div>

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

Left and right wings are **not** mirrored! Both wings are stored in single files each containing 60 frames for the animation. If you own the game you can use **[Dr. Tester](http://www.diablofans.com/forums/site-related/diablowiki/3711-dr-tester-guide)** to see the animation by yourself.

</div>

</div>

When Blizzard announced [Diablo III](http://us.battle.net/d3/en/) I was very very very interested how they would realize those wings in a 3D engine. Let’s look at how it turned out:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_ingame_02.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Wow…this looks amazing!

But how is it done? Sure, they could use an animated texture and map it to a plane but that would cost a lot texture memory. Using skinned geometry (like I did below as example) might be a possibility but would cost many bones.

![](https://data.simonschreibt.de/gat060/headline_primeevils.png)

However it’s made: there are several problems to solve:

- The starting point of the wing must be fixed
- You need a nice wavy movement
- The wing should get thinner towards the tip

<div>

[Video](https://data.simonschreibt.de/gat060/d3_theory_01.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

I looked at their assets and to be honest at first I had no idea how they made such beautiful wings out of these “simple” textures:

<div>

![](https://data.simonschreibt.de/gat060/d3_textures_01.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

**Important:** I’m just **assuming** here and I **don’t really know** if my thoughts are correct!

</div>

</div>

![](https://data.simonschreibt.de/gat060/headline_motion.png)

OK, it’s easy to understand that you get a nice wavy movement by using a sine wave texture and moving it along a plane. **BUT** the starting point **moves up and down** and as I just mentioned: we need a **fixed** point:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_01.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

By looking at the in-game geometry I could see the trick: They deformed the plane so that the up-down-movement gets reduced on one side. Adding some subdivisions avoids that the texture stretches in a weird way like you can see on the **left**:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_02.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

This is good enough because the area where the wings connect is pretty big and allows at least **a bit** movement. This avoids that the wings look disconnected when the sine curve is at its minimum/maximum:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_ingame_01.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

By the way: The additional subdivisions let you add more deformation which can result in better and more interesting looking curve movement (faster/stretched at the beginning, slower/compressed at the end):

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_03.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

Instead of deforming the geometry you could modify its UVs in the same matter but for better presenting what’s going on I decided to deform the plane directly.

</div>

</div>

![](https://data.simonschreibt.de/gat060/headline_masking.png)

Now we need to get rid of the opaque blue areas and here the texture’s alpha channel comes into play:

<div>

![](https://data.simonschreibt.de/gat060/d3_textures_01_waveAlpha01.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Applying this gives us a nice animated wing “string”. It’s interesting to see that these plasma-like “fringes” seem to have a bit of life already:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_04.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

The only problem is that you can see the hard cut on the right side of the plane where the wave texture ends very abrupt (the left side isn’t a problem because there it connects to the angel’s armor which hides the harsh cut).

![](https://data.simonschreibt.de/gat060/headline_thinner.png)

But this problem can be solved by using a second texture as mask (see below). Another idea is to use **vertex color** as transparency mask but of course a texture mask gives more control with details.

<div>

![](https://data.simonschreibt.de/gat060/d3_textures_01_mask01.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

To the right you can see how the applied mask improves the wing experience. Very interesting: the transparency in addition with the slightly squashed geometry makes the end of the wing look **thinner** which was one of the three mentioned problem zones!

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_05.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_variation.png)

Now we can duplicate the plane several times to make the wings look like in the Diablo game. And to get some variation we can offset the UVs of the planes a bit:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_06.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

But as you can see this produces several problems. We’ll talk about some solutions below:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_07.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_clamp.png)

One problem is that the texture tiles/wraps and therefore “starts again” when the UV shell is reaching over the 0-1 border.

<div>

![](https://data.simonschreibt.de/gat060/d3_demostep_07_maskProblem.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

This can be solved by setting the texture tiling mode to : **Clamp**.

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_08.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Clamping basically means that the border values of the texture are repeated forever instead of the whole texture (like it happens when you tile/wrap it):

<div>

![](https://data.simonschreibt.de/gat060/d3_demostep_08_clamp.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_stretch.png)

To avoid the last problem with the harsh cut at the right side (see above) you can stretch your UVs so that it aligns with the mask again:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_08_stretch.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_uv2.png)

Another solution I really like is using one UV set for the wave texture and **another** one just for the mask (without any offsets in the UV shells). I don’t know if they did this in the game because I couldn’t find such a 2nd UV set in the assets.

<div>

![](https://data.simonschreibt.de/gat060/d3_demostep_07_maskSolution.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

By using a 2nd UV set you don’t get any problem which we talked about above **but** clamping the mask texture might come in handy anyway even if the UV shells don’t overlap the 0-1-area some pixel bleeding might happen:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demostep_08_bleed.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_advancedgeometries.png)

However you solved the problems, if you now don’t use boring planes like in my examples but pimp it up a bit then you end up with a beautiful geometry like this which is used in the game:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demowings_01.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

The curved surfaces add volume and even if it looks a bit complicated you should remember that it’s “just” made of subdivided and deformed planes:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demowings_02.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

As you can see there are some planes **without** subdivisions which actually **do** suffer from some “weird” texture stretching (like explained at the beginning of the article) but this gets very well hidden by all that other movement going on.\
And these planes seem to use a different texture for the masking (I named it “Mask 2”). But I might be wrong here.

If you’re interested in seeing the UVs, here you go:

<div>

![](https://data.simonschreibt.de/gat060/d3_demowings_01_uvs.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

![](https://data.simonschreibt.de/gat060/headline_together.png)

If we apply our material to this wonderful geometry (and push the intensity a bit) it looks really similar to what you can see in-game:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demowings_03.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Do you remember the “Pattern” texture (mentioned at the beginning of the article)?

<div>

![](https://data.simonschreibt.de/gat060/d3_textures_01_maskDetail01.png)

Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

I wasn’t sure how it’s used in the material but [luos_83](https://twitter.com/Luos_83) suggested it could be multiplied with the mask texture which looks very reasonable:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demowings_04_mask.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

This adds a nice additional detail to the whole effect:

<div>

[Video](https://data.simonschreibt.de/gat060/d3_demowings_04_detail.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Here’s my final material. But as I said: It’s only an assumption!

![](https://data.simonschreibt.de/gat060/d3_unrealMaterial_01.png)

![](https://data.simonschreibt.de/gat060/headline_secondarymotion.png)

Again I’m totally in love with how Blizzards artist combine several “simple” steps to create something stunning. Only one thing I **don’t like** that much: When the characters move, the wings follow immediatelly without [secondary motion](https://en.wikipedia.org/wiki/Secondary_animation):

<div>

[Video](https://data.simonschreibt.de/gat060/d3_ingame_03.webm)

\
Source: [Diablo III](http://us.battle.net/d3/en/)

</div>

Not a major issue but got handled later – in a different BLizzard game: [Heroes of the Storm](http://eu.battle.net/heroes/en/) improved the wings in that regard:

<div>

[Video](https://data.simonschreibt.de/gat060/hos_menu_01_movement.webm)

\
Source: [Heroes of the Storm](http://eu.battle.net/heroes/en/)

</div>

You can admire the dynamic wings in the menu as well as directly in the game:

<div>

[Video](https://data.simonschreibt.de/gat060/hos_ingame_01.webm)

\
Source: [Heroes of the Storm](http://eu.battle.net/heroes/en/)

</div>

The textures look similar to what was used in [Diablo III](http://us.battle.net/d3/en/) but in addition to the wave texture they actually transform the geometry!

<div>

![](https://data.simonschreibt.de/gat060/hos_textures_01.png)

Source: [Heroes of the Storm](http://eu.battle.net/heroes/en/)

</div>

Here you can see the wings in the main menu:

<div>

[Video](https://data.simonschreibt.de/gat060/hos_menu_01.webm)

\
Source: [Heroes of the Storm](http://eu.battle.net/heroes/en/)

</div>

And here you can see how the geometry gets transformed:

<div>

[Video](https://data.simonschreibt.de/gat060/hos_menu_01_wireframe.webm)

\
Source: [Heroes of the Storm](http://eu.battle.net/heroes/en/)

</div>

In my eyes these wings are a great example how game development works: We constantly have to overcome problems which look intimidating at first but can be beaten by using several small and creative solutions.

Thanks for reading and I hope you like what saw. Have a nice day! :)

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

How awesome is that? **Jill Harrington**, the creator of the wings for Diablo III, said hello and revealed some more details for us:

<div>

Bloom Amount

</div>

> “The second, darker mask texture is to modulate the bloom amount. Without it, the wings were still too bright at the tips. It also tints the bloom a bit.”

<div>

Fill Planes

</div>

> “Those little planes that aren’t subdivided are just there to fill in the wing base a bit without adding too many polys. The not-so-great texture artifacts don’t show in the whole wing, I think!”

<div>

Secondary Motion

</div>

> “There actually is a small amount of secondary motion in the wings on NPC angels. They have a rig with a handful of joints controlled by limited ragdoll. When they were created, we couldn’t set a gravity that wasn’t either “up” or “down”, so stronger physics would have basically made droopy broken wings and killed the illusion.”

<div>

Overdraw

</div>

> Of course the amount of overdraw with all those layered planes with soft alpha makes me wince, but they never caused a performance hit so they got to stay that way!

</div>

Thanks a lot Jill for sharing all those information with us! :)\

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Zeratu](https://twitter.com/ZeratuJiang) took some time to write a post about giving a wing-mesh dynamic secondary motion in Unity! He even shares his project files. Awesome! Thank you so much!

[Link to the Article.](https://zhuanlan.zhihu.com/p/30524160)\
[Link to the Project Files.](http://link.zhihu.com/?target=https%3A//github.com/Zeratu/NiYongYuanCaiBuDao/tree/master/WingsRevo) (he also linked to them at the bottom of his article!)\

![](https://data.simonschreibt.de/gat060/update2/preview.gif)

\

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Okami](https://twitter.com/okami29) mentioned in the comments that he made these cool wings for Grim Dawn! :) \<3

![](https://data.simonschreibt.de/gat060/update3/wings_by_okami.gif)

\

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Kmitt91](https://twitter.com/kmitt91/status/1373363057473245188) has re-created this effect in Godot. Even better, he also provides a Tutorial – super cool! Thank you so much for taking the time! I’m sure the Godot-Community will l❤ve it!

<div>

[![Preview thumbnail showing a preview for the tutorial](https://data.simonschreibt.de/gat060/update4/thumbnail_youtube_01_update4.gif)](https://youtu.be/yzebLxgVAxM)\
Source: [How to make Stylized Wings in Godot 3.2](https://youtu.be/yzebLxgVAxM)
