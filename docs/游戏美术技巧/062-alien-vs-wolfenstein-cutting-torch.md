# Alien vs Wolfenstein \&#8211; Cutting Torch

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

[![](https://data.simonschreibt.de/gat062/thumbnail_youtube_01_forward.png)](https://youtu.be/NpRr2W0p9hs)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

Welcome guys to the yearly welding contest! Are you ready to show off your skills?

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ai_avatar_01.png)

</div>

<div>

With pleasure!

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ws_avatar_01.png)

</div>

<div>

Yes, Sir!

</div>

</div>

Today we’ll compare the cutting torch of Alien Isolation with the one in Wolfenstein. At first let’s see which one can cut a better shape.

![](https://data.simonschreibt.de/gat062/headline_shape.png)

In Alien Isolation you can weld on special prepared places. It looks gorgeous but it happens on a **pre-defined** path! The player can choose going left or right but that’s all freedom you get. On first look it looks almost like an interactive animation.

<div>

[Video](https://data.simonschreibt.de/gat062/ai_cut_example.webm)

\
Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

Like in Alien, you can also only weld on some exclusive areas in Wolfenstein (special metal plates). But in comparison you’re **free** to weld any shape you want and you’re **not** bound to a default path.

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_example.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ws_avatar_01.png)

</div>

<div>

Ha! I knew I have the better tools!

</div>

</div>

But careful! There **is** a limitation! Yes, the mesh is divided **dynamically** but for performance reasons there’s a restriction in precision so that you can **not** cut the metal into too tiny pieces (unfortunately I wasn’t able to capture a wireframe to visualize the dynamic splitting of the metal plate).

Here’s an example. On the **left** you can see that the cut begins at the first hole in the plate. On the **right** you can see that I’m not able to make a cut **at the exact same place** because another cut was already made really near to it.

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_precision.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

That’s the limitation – you **can’t** set the cuts too close to eachother.

<div>

<div>

![](https://data.simonschreibt.de/gat062/ws_avatar_01.png)

</div>

<div>

Restriction or not, at least I’m able to cut whatever I want. Hey Ripley, look! I made a 3-eyed alien!

</div>

</div>

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_aliencut.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ai_avatar_01.png)

</div>

<div>

…

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

Good work Blazkowicz! Now let’s look at the edge of the welding work.

</div>

</div>

![](https://data.simonschreibt.de/gat062/headline_edge.png)

In both games poly-stripes are rendered along the way which make the edge glow very nicely.

<div>

[Video](https://data.simonschreibt.de/gat062/ai_cut_tech.webm)

\
Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

In addition to all the stunning detail effects in the curves are pretty wide so there’s **no** problem creating a perfect poly-stripe.

<div>

[Video](https://data.simonschreibt.de/gat062/ai_cut_firedetail.webm)

\
Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

By the way: the small flames are animated via a flipbook texture.

The created stripe in Wolfenstein looks awesome too but seeing it side by side I must say that Ripley wins the race in this case.

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_slowmo.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

Especially at the corners you can see some interruptions which seem to be the price for the freedom of cutting whatever form you want.

<div>

![](https://data.simonschreibt.de/gat062/ws_cut_edge.png)

Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

Well done Ripley! So, how do you guys handle the transition when the cut is finished and the newly created metal falls down?

</div>

</div>

![](https://data.simonschreibt.de/gat062/headline_transition.png)

In the Alien game this is pretty straight forward: As soon as you “close” the welding cut, the poly-stripe disappears and the formerly un-damaged door gets **exchanged** with a new geometry. This time the geometry is already divided into parts so that Ripley can pull the inner part out:

<div>

[Video](https://data.simonschreibt.de/gat062/ai_geometry_01.webm)

\
Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

Within **one frame** the poly-stripe gets removed (the particles stay) and the new door geometry comes in. You can see that the welding edge still exists in the “new” door but is “cold” for one frame. You can see the bare metal. One frame later, it starts glowing again to act like it’s the welding edge from before.

<div>

![](https://data.simonschreibt.de/gat062/ai_cut_edge.png)

Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

If you look very careful you can see this happen even in motion (video is in slow motion):

<div>

[Video](https://data.simonschreibt.de/gat062/ai_cut_slowmo.webm)

\
Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

In Wolfenstein it’s similar **and** different at the same time. Here the part falls down dynamically as soon as the cut is finished. Notice the the newly created metal has **no** glowing edge anymore.

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_out_01.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

Similar to the Alien game you can see that for **one frame** the original geometry disappears and is **exchanged** (now not having a glowing edge anymore). But here it is a **dynamically** created model and not pre-defined by an artist:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_out_02.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

But that’s not the end of the story! Let’s have a close look on the glowing edge. If you have a poly-stripe around the cut it may look like that:

![](https://data.simonschreibt.de/gat062/ws_cut_edge_04_wireframe.png)

As you can see the polygons reach outwards and inwards to cover both sides of the cut. Not a problem until the inner metal plate falls down. Now you end up with a poly-stripe which “hangs” over the inner area:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_wallHardEdge.webm)

</div>

The obvious solution might be to divide the stripe in two parts and delete the inner one:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_wallRemoveEdge.webm)

</div>

But I’ve another theory how Wolfenstein did this and will show you the proof later.

I guess you guys know soft-particles, right? You can avoid having hard cuts at intersecting geometries (**left**) by fading it out **the closer it gets** to other geometries (**right**):

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_hardVSsoft.webm)

</div>

You can also **invert** this to only show geometry which is **near** to another surface. On the right you can see that my example cloud is only rendered when it’s near to the ground:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_softVSsoftInvert.webm)

</div>

What this means is, that if you have a plane with a nice glow texture and you apply this trick, you see it only if it’s near to other surfaces and gets invisible when nothing is in close distance (the black area on the right is just empty space):

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_softInvertVSedge.webm)

</div>

And if we apply this to our poly-stripe it looks like this:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_edge_wallSoftEdge.webm)

</div>

Of course **I don’t know for sure** if it was done this way but here’s why I think I’m right: When you get near to the edge with your hands in the game, the stripe gets visible again:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_edge_02.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

My guess is that the hands write into the depth buffer and therefore the stripe thinks “Oh…something is near to me. I better show up!”

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

Not bad Mr. Blazkowicz! But now I want to see how you handle the bridging.

</div>

</div>

![](https://data.simonschreibt.de/gat062/headline_bridge.png)

When you cut a hole into the two polygons (the front and the back of a metal plate) you’ll run into problems because then you can see “into” the model. It’s necessary to create new polygons to close the gap:

![](https://data.simonschreibt.de/gat062/ws_cut_edge_05_open.png)

In the Alien game this is relatively easy because an artist can close the gap manually since the mesh **isn’t** created dynamically. But in exchange the edge looks nicely frayed:

<div>

![](https://data.simonschreibt.de/gat062/ai_cut_thickness.png)

Source: [Alien: Isolation](http://www.alienisolation.com/)

</div>

Wolfenstein creates these bridge-polygons on the fly with the help of awesome code magic:

<div>

![](https://data.simonschreibt.de/gat062/ws_cut_thickness.png)

Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

But they are **not** created immediately! As you can see here I cut the surface a bit (**left**) but while I glitch through the surface (**right**) there is no polygon visible…

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_bridge_01.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

…until you set the last cut which closes the welding edge. Now all necessary polygons are created:

<div>

[Video](https://data.simonschreibt.de/gat062/ws_cut_bridge_02.webm)

\
Source: [Wolfenstein: The New Order](http://www.wolfenstein.com)

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

Thank you both! Now let me announce the winner. Ripley, your work looks incredible but it’s very static. Blazkowicz, your dynamic technology is impressive and looks great. So the winner is…

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

…

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

…me! Because I can cut through metal AND aliens!! Ripley, why did you never thought about that? Let me…

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/rs_avatar_01.png)

</div>

<div>

Hey guys! Am I too late for the exam? Just wanted to show you my skillz.

</div>

</div>

<div>

[Video](https://data.simonschreibt.de/gat062/rs_cut_example.webm)

\
Source: [Rainbox Six Siege](http://www.rainbow6.ubi.com/siege/en-us/home/index.aspx)

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ds_avatar_01.png)

</div>

<div>

(•\_•)

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ai_avatar_01.png)

</div>

<div>

(ಠ_ಠ)\_%

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat062/ws_avatar_01.png)

</div>

<div>

(ಠ益ಠ)

</div>

</div>

(Unfortunately I’ve no idea how the Rainbow Six programmers did this but there will be a [talk about it on GDC this year](http://schedule.gdconf.com/session/the-art-of-destruction-in-rainbow-six-siege)! I hope we’ll see a wireframe rendering! :)\
If you want to read more about geometry destruction you may findmy [article about slicing/destruction in Metal Gear and other games](https://simonschreibt.de/gat/metal-gear-rising-slicing/) interesting.)

Thanks for reading and feel free to drop me some feedback in the comments!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Noam Keasar](https://www.artstation.com/artwork/mAnE6E) made this cutting effect inspired by the Wolfenstein example and shares a [full breakdown on artstation](https://www.artstation.com/artwork/mAnE6E)!

<div>

[Video](https://data.simonschreibt.de/gat062/update1/torch_noam_keasar.mp4)

Source: [Laser Cutter Breakdown by Noam Keasar](https://www.artstation.com/artwork/mAnE6E)
