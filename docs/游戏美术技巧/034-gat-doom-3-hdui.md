# Doom 3 \&#8211; HDUI

[Doom 3](http://www.idsoftware.com/games/doom/doom3) was awesome but i only saw the first 10 minutes of the game since it scared me. Luckily all what i needed for [the last](http://simonschreibt.blogspot.de/2013/05/doom-3-volumetric-glow.html) and this article can be found in these first 10 minutes, before the first monster appears.

This screen shot shows what i want to point at this time:

<div>

![](https://data.simonschreibt.de/gat034/blog_intro_01.jpg)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

Older games often had to reduce the texture resolution to match the hardware limits. The quality of the “Information” label is what you would expect from older games but look at the lower part of the screen shot: This text is sharp like a razor blade!

I was always impressed by the sharpness of their UI on displays and monitors and thought that it was maybe done via real fonts and vector shapes.

<div>

NOPE

</div>

Surprise! I was wrong. Long story short: The game doesn’t use *one* texture for the whole UI element. Instead [there’s a script language](https://www.iddevnet.com/doom3/guis.html) like HTML (but more powerful!) where one panel consists of smaller elements. The content is stored in several textures. Most of the elements are  placed manually but the text-quads are created by the engine (you just enter some text).

<div>

![](https://data.simonschreibt.de/gat034/blog_ui_wireframe_01.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

<div>

The script language is able to animate elements and with this feature you can…

</div>

<div>

</div>

<div>

…fake a rotating logo by stretching/contracting it…

</div>

<div>

![](https://data.simonschreibt.de/gat034/blog_ui_rotate_wire.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

<div>

…visualize keyboard typing…

</div>

![](https://data.simonschreibt.de/gat034/blog_ui_typing.gif)

<div>

![](https://data.simonschreibt.de/gat034/blog_ui_typing_wire.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

…and of course, all this can be interactive which is another awesome feature of the Doom 3 GUI. You can actually “played” this turkey game by pointing & clicking at the monitor – it’s not just an animation!

<div>

![](https://data.simonschreibt.de/gat034/blog_ui_puncher.gif)

Source: [Doom 3](http://www.idsoftware.com/games/doom/doom3)

</div>

Thanks for reading! Feel free to contact me and if you know a mod which deletes all monsters in Doom 3, i would love to “play” it and just enjoy the graphics. :)

**Links**:

[Some crazy guys ported the original Doom on the UI of Doom 3](http://www.battleteam.net/tech/fis/index.html) (Thx to Felix Jones)
