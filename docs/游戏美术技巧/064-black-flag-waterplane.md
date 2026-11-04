# Assassin\&#8217;s Creed: Black Flag \&#8211; Waterplane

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

[![](https://data.simonschreibt.de/gat064/thumbnail_youtube_01_forward.png)](https://youtu.be/euQw6IYe6Nw)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

![](https://data.simonschreibt.de/gat064/flag_introduction_01.png)

If your game demands for having boats swimming in water you might get interesting problems to solve. Since boat-water-interaction is pretty expensive to simulate, normally the water-plane just cuts through the boat-geometry like in this example:

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_boat_01.webm)

</div>

Today we’ll look at some smart solutions how to hide that artifact from the players eye.

![](https://data.simonschreibt.de/gat064/flag_bigboats_01.png)

Big boats usually don’t have this problem – at least if you’re standing on deck or the camera shows the ship from the outside. In these cases you can’t see into the ships “belly” and wouldn’t notice the water-plane.

But one day I saw this funny bug-video recorded from [Back Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx) which shows really obvious, that the developers actually pushing the water away below the boat!

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_big_01_bug.webm)

\
Source: [AC IV Black Flag – VERY FUNNY BUG – Ship rising out of the water.](https://www.youtube.com/watch?v=46lYE4EeRF8)

</div>

So I got the game to investigate this issue and even if the effect is way less drastic, if you look closely you can see how the ships interacts with the water:

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_big_01_displace.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

Unfortunately I couldn’t find too much detail about this. This is one of the few quotes I got (note that this is from about Assassins Creed **III** \[not Blag Flag!\]):

> Full detailed collision detection with fluid dynamics and rigid body interactions would be impossible in realtime, but it is effectively simulated by the use of multiple partitioned boxes or ‘buoyancy spheres’.\
> [Assassin’s Creed III: The tech behind (or beneath) the action](https://www.fxguide.com/featured/assassins-creed-iii-the-tech-behind-or-beneath-the-action/)

The article came with this picture. But by looking at the bug video and the accurate ship-shaped hole in the water I can’t believe, that the job would be done by only these spheres…

<div>

![](https://data.simonschreibt.de/gat064/ac_boat_big_01_spheres.png)

Source: [Assassin’s Creed III: The tech behind (or beneath) the action](https://www.fxguide.com/featured/assassins-creed-iii-the-tech-behind-or-beneath-the-action/)

</div>

After releasing this article someone (he/she wanted to stay anonymous) brought light into the dark:

> “The buoyancy spheres are probes used to measure the velocity of the ship entering the water at that location, it tells the particle splashes when and how big to spawn.\
> The water is pushed downwards based on a small displacement mask that’s projected onto the water. You’re right about the clipping plane on the small boats.”\
> – A nice but anonymous developer

Anyway, the engine does an impressive job with that simulation – but something else catched my attention during the investigation. It was the **small** boats in the game.

![](https://data.simonschreibt.de/gat064/flag_smallboats_01.png)

Like explained above, big boats can hide the water-plane by not showing the insides of their “belly” to the player. Smaller boats often don’t have this luxury but as you can see in this evidence-video, somehow the water-plane is not visible even the boat “sticks” in the water:

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

Before I present my theories about the solution, here is how it looks in some games where this problem wasn’t a big priority:

<div>

[Video](https://data.simonschreibt.de/gat064/s2_boat_01.webm)

\
Source: [Sacred 2](http://www.sacred2.com/)

</div>

Sure, if your boats are damaged anyway they are allowed to be filled with water like below. Bot let’s look at solutions to this issue without having to physically simulate all the water!

<div>

[Video](https://data.simonschreibt.de/gat064/f4_boat_01.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

![](https://data.simonschreibt.de/gat064/flag_fylingdutchman_01.png)

If your game-camera always looks from **above** (like for example in most action-rpgs) a common workaround might be to let the boat just float a bit which shouldn’t be that visible (except the boat drops a shadow on the water). It’s a dirty hack but Mr. Pirate doesn’t care as long as his feet are dry. :D

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_pirateOutWater_01.webm)

</div>

![](https://data.simonschreibt.de/gat064/flag_hiddenbelly_01.png)

Inspired by the big boats you can add some geometry to the boat to hide the inside of the “belly”. So the water actually **is** in the boat but as long as it is not higher than the added geometry nobody will notice. Job done. Arrrr!

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_pirateOutWater_02.webm)

</div>

Here you can see exactly that done in Fallout 4:

<div>

[Video](https://data.simonschreibt.de/gat064/f4_boat_02.webm)

\
Source: [Fallout 4](https://www.fallout4.com/)

</div>

![](https://data.simonschreibt.de/gat064/flag_vodoomagic_01.png)

Now back to the boat in Black Flag. Clearly the water-plane is high enough so than we *should* see the water in the boat.

The magic seems to be coming from an invisible geometry which is covering the top of the boat like a lid:

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01_wire.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

At first I thought this plane might be used as a mask/stencil buffer so that the game just would **not** render any water in **front** of this plane but this would be problematic if you would have a big wave like this looking at the boat from the other side:

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_boatWave_01.webm)

</div>

If you would **not** draw any water, the wave would have a “hole” where the lid-geometry of the boat sits seen from the pirates point of view.\
Then [Attila](https://twitter.com/ATTILAM) mentioned a technique called “DepthMask” ([read more about it here](http://wiki.unity3d.com/index.php/DepthMask)) and this seems to be the key:

You first render your terrain, pirate, boat, etc. and then – and this is the secret weapon here – you draw the invisible plane **but you draw it only into the depth buffer!**

If you don’t know what a depth buffer is, I tried to visualize it here. Basically it’s used to store the distance to the camera (per pixel) and is used for sorting. With that you can (but don’t have to) discard pixels behind other pixels before executing the pixel shader:

<div>

[Video](https://data.simonschreibt.de/gat064/depthbuffer_example.webm)

</div>

Now you can render the water-plane which will only be visible in those areas which aren’t already obstructed (based on the information in the depth buffer).

Here you can see this in action:

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01_depth.webm)

</div>

What’s happening?

1.  There’s no water and no invisible plane (you can see then inside of the boat in the depth buffer).
2.  Invisible plane is rendered into depth buffer. Now you can’t see the inside of the boat in the depth buffer. No **new** pixel below the invisible plane will be rendered anymore.
3.  Water is rendered where no other pixels of the depth buffer obstruct it.

<div>

[Video](https://data.simonschreibt.de/gat064/depthbuffer_example_02.webm)

</div>

And here comes some evidence for all this:

![](https://data.simonschreibt.de/gat064/flag_1_01.png)

1\. Sometimes you see artifacts like in the example from the beginning of this article. When the waves are higher than the lid-geometry you can see this:

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01_bug_01.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

![](https://data.simonschreibt.de/gat064/flag_2_01.png)

2\. Sometimes you can see foam **inside** the boat which leads to the suspicion that the water-plane is still there (even if we can’t see it) and the logic reacts the to player spawning foam.

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01_bug_02.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

![](https://data.simonschreibt.de/gat064/flag_3_01.png)

3\. When we disable the draw call, which draws the magic lid-geometry, it looks like below. Look at this, I guess we’ve found the water!

<div>

[Video](https://data.simonschreibt.de/gat064/ac_boat_small_01_disabledDrawCall.webm)

\
Source: [Assassins Creed: Black Flag](http://assassinscreed.ubi.com/de-de/games/assassins-creed-black-flag.aspx)

</div>

Isn’t that beautiful?\
By the way, while working on this article I remembered another game which might be worth a look:

![](https://data.simonschreibt.de/gat064/flag_amphibian_01.png)

In Battlefield 2 you could have these amphibian vehicles where players could sit in the “belly” of the car.

<div>

[Video](https://data.simonschreibt.de/gat064/bf2_amphibie_01.webm)

\
Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

So I wondered how they would cut away the water-plane for those players to avoid that:

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_pirateInAPC_01.webm)

</div>

This is how it looks when you’re sitting inside this car. As you can see, there’s no water inside which surely makes the soldiers happy.

<div>

[Video](https://data.simonschreibt.de/gat064/bf2_amphibie_02.webm)

\
Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

I tried to investigate this so here’s what I found out. Just to recap, this is our result:

<div>

![](https://data.simonschreibt.de/gat064/bf2_original.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

To get there, very early (in my case it was the 13th drawcall of ~280) the geometry of the windows is rendered (here he lower left corner):

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_01.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Just for better understanding, here’s how this geometry looks like from further away:

<div>

![](https://data.simonschreibt.de/gat064/bf2_geometry.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Note: Nothing is visible yet! I suspect that this just serves as a **mask** to know what needs to be rendered so that you can discard everthing in the black area:

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_02.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Then the terrain and water is rendered and the mask seems to keep the water out.

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_03.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Just a side-node: If you disable the drawcall for the windows-geometry right now, it looks like this:

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_04.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

You may think that everything is fine but wait until they render the foam on the water:

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_05.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Luckily they render the window-geometry again! This time we even see the geometry (i increased the contrat a bit to make the geometry better visible):

<div>

![](https://data.simonschreibt.de/gat064/bf2_dc_06.png)

Source: [Battlefield 2](https://www.battlefield.com/de-de/games/battlefield-2)

</div>

Basically that’s it. Of course the UI is rendered next but this isn’t really important right now. :)

So the truth is that the soldiers having a bath all the time but this is basically done to them:

<div>

[Video](https://data.simonschreibt.de/gat064/handmade_pirateInAPC_02.webm)

</div>

![](https://data.simonschreibt.de/gat064/flag_theend_01.png)

I really hope you like the new article/video and I would love to hear your opinion, tips, ideas, theories and whatever else you want to tell me. Have a nice day!

Links & Resources

\[a01\] [Assassin’s Creed III: The tech behind (or beneath) the action](https://www.fxguide.com/featured/assassins-creed-iii-the-tech-behind-or-beneath-the-action/)\
\[a02\] [Assassin’s Creed IV: Black Flag Ocean Technology Talk](http://www.gamedev.net/topic/652966-assassins-creed-iv-black-flag-ocean-technology-talk/)\
\[a03\] [Assassin’s Creed IV: Black Flag Has The Most Beautiful Bug I’ve Seen](http://www.kotaku.com.au/2013/11/assassins-creed-iv-black-flag-has-the-most-beautiful-bug-ive-seen/)\
\[a04\] [Interactive Water Surfaces](http://jtessen.people.clemson.edu/papers_files/Interactive_Water_Surfaces.pdf)\
\[a05\] [5 things you need to know about the tech of AC4](https://www.fxguide.com/featured/5-things-you-need-to-know-about-the-tech-of-assassins-creed-iv-black-flag/)\
\[a06\] [AC4: Black Flag Graphics Tech Explained](http://www.gamersnexus.net/gg/1205-assassins-creed-4-black-flag-graphics-analysis)\
\[a07\] [Unity 3D Wiki: DepthMask](http://wiki.unity3d.com/index.php/DepthMask)\
\[a08\] [Wikipedia: Z-buffering/Depth Buffer](https://en.wikipedia.org/wiki/Z-buffering)\
\[a09\] [A trip through the Graphics Pipeline 2011, part 7](https://fgiesen.wordpress.com/2011/07/08/a-trip-through-the-graphics-pipeline-2011-part-7/)

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[GameDevIvan](https://www.youtube.com/user/phlexonance) mentioned his very interesting video in the Youtube comments:

<div>

[![](https://data.simonschreibt.de/gat064/thumbnail_youtube_01_ship_forward.png)](https://youtu.be/tOI8jKDsjFM)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Gil](http://www.ignishot.com/) mentioned [in his comment](https://simonschreibt.de/gat/black-flag-waterplane/#comment-1067) how this could be done with a stencil buffer and shows an example picture:

![](https://data.simonschreibt.de/gat064/update2/BoatStencil.png)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

[Felix Jones](https://twitter.com/xilefian?lang=de) wrote [in his comment](https://simonschreibt.de/gat/black-flag-waterplane/#comment-1073) about the boat-history of Minecraft. And how his suggestion led to the implementation of a “real” solution instead of the “hidden belly”-approach.

[![](https://data.simonschreibt.de/gat064/update3/minecraft-boat-history.gif)](http://imgur.com/a/xxOUw)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Max McGuire](https://twitter.com/max_mcguire/status/845016694418358272) mentioned that they use “signed distance field to clip the water from inside the escape pod” in their project [Subnautica](https://twitter.com/Subnautica).

![](https://data.simonschreibt.de/gat064/update4/subnautica.gif)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

[Vadim showed on Twitter](https://twitter.com/YellowAfterlife/status/809029566178197504) his use of transparent polygons which are only wrote into the depth buffer. \<3

<div>

[Video](https://data.simonschreibt.de/gat064/update5/pooltable.mp4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 6

</div>

<div>

[David Evans](https://twitter.com/phosphoer/status/1365374698373017602) created an article describing a similar technique to make sure your boat interior stays dry. [Here is the link to his article](https://phosphoer.medium.com/tech-breakdown-hiding-water-in-boat-interiors-26e0f03b5b0e). :)

![](https://data.simonschreibt.de/gat064/update6/preview.gif)
