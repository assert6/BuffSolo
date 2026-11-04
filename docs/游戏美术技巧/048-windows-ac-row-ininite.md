# Windows AC/Row/Infinite

I’m neither a carpenter nor a stalker but i strongly love windows. Allow me to show you the most advanced windows i ever saw a game.

![](https://data.simonschreibt.de/gat048/banner_windows_ac.jpg)

The NPCs in [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx) definitely suspect that [Connor](http://assassinscreed.wikia.com/wiki/Ratonhnhak%C3%A9:ton) is a stalker because we made him stare at windows for hours in the [last article about windows.](https://simonschreibt.de/gat/assassins-creed-3-windows/) Just for you to remember, this is how windows looked in the game:

<div>

![](https://data.simonschreibt.de/gat012/windows_02.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

The interior is like a smooth texture which tiles and is moved via [Bump Offset Mapping](https://en.wikipedia.org/wiki/Parallax_mapping) to fake some parallax movement. At least i believe so, because there’s a guy who explains [how it can be done in UDK](https://www.youtube.com/watch?v=F7N2QDCx7kY).

For [Assassins Creed](http://assassinscreed.ubi.com/en-gb/home/) this “blurry” texture is in my eyes the perfect solution because it gives the glass a frosted/milky look which totally fits into the time where the game plays – but there are other ways to do windows and this article is about those.

![](https://data.simonschreibt.de/gat048/banner_windows_sr3.jpg)

<div>

<div>

X

</div>

<div>

Information

</div>

<div>

Thanks to [InvisGhost](https://twitter.com/InvisGhost) for hinting me to the great windows of Saints Row 3 !

</div>

</div>

[Saints Row](http://www.saintsrow.com/de) is a crazy game. Even the windows are crazy (good)! Some windows have a similar parallax effect like in Assassins Creed – but with *sharp* textures instead of smooth ones. I wouldn’t have thought that it works *that* well:

<div>

![](https://data.simonschreibt.de/gat048/sr3_window_rotating_01.gif)

Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

Texture-Time! what you see is the “Barber (Night)” texture (see below) but isn’t there something missing? Yes, the posters!

<div>

![](https://data.simonschreibt.de/gat048/sr3_window_interior_01.jpg)

Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

They are a layer on top of the room texture. Below you can find the poster-texture.

<div>

![](https://data.simonschreibt.de/gat048/sr3_window_decal_texture_01.jpg)

Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

Even now when i write this article and look at the GIF i’m just thinking “Wow…works so great!”. Only in really narrow angles it gets visible that *something* is weird with the interior.

<div>

![](https://data.simonschreibt.de/gat048/sr3_window_horizontally_01.gif)

Source: Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

Also nice: when you have closer look you can see that the texture is tiling (like in Assassins Creed) and even this looks perfectly OK, because it results in a room corner. Nothing weird about that, right? Below a non-ingame demonstration of that effect:

<div>

![](https://data.simonschreibt.de/gat048/sr3_window_interior_02.gif)

Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

Here an ingame-example. Works great, doesn’t it?

<div>

![](https://data.simonschreibt.de/gat048/window_interior_corner_01.jpg)

Source: [Saints Row 3](http://www.saintsrow.com/de)

</div>

I hope you like it as much as i do. :) But we’re not done yet! Let’s visit Elizabeth.

![](https://data.simonschreibt.de/gat048/banner_windows_infinite.jpg)

<div>

<div>

X

</div>

<div>

Information

</div>

<div>

Thanks to [Lino](http://linolafett.deviantart.com/) for hinting me to the great windows of Bioshiock Inifite!

</div>

</div>

Now let’s get to one of the most advanced windows implementations. What do you see here?:

<div>

![](https://data.simonschreibt.de/gat048/bi_window_parallax.gif)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

It just looks like a wooden room containing some objects at billboards/planes to get some nice prallax effects, right? But not only Lino suspected something here:

<div>

![](https://data.simonschreibt.de/gat048/bi_windows_elizabeth.jpg)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

Sidenode for those who don’t know the game: The level designers placed points where Elizabeth can interact with the environment – a really cool feature! But what she’s not doing (but Lino did) is looking at this from another angle:

<div>

![](https://data.simonschreibt.de/gat048/bi_window_all_sides_01.gif)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

That’s unexpected, isn’t it? If would be “just” glass + billboards, shouldn’t we

**a)** see through to the other side and\
**b)** still notice the billboards ?

Short answer: It’s another crazy shader trick. Except from looking at the geometry-wireframe i found the “proof” in one of the textures. I did a subtle mark:

<div>

![](https://data.simonschreibt.de/gat048/bi_window_texture_channel.jpg)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

I’m not sure what the other channels are about (i suspect it’s the glass distortion because you only need two channels for such a normal map) but the red channel definitely marks the eagle-area which looks like a sprite/billboard. And how does the actual texture looks, which is  controlled/masked by this channel?

<div>

![](https://data.simonschreibt.de/gat048/bi_window_texture_interior_01.jpg)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

But wait! When the eagle-area moves a bit faster than the four guys in the background (when i strafe around)…why is there no gap? Like when you photoshop an image and want to move an object, you have to cut it out, move it and then *fill* the now uncovered area with something…that’s why there’s another texture just for the background:

<div>

![](https://data.simonschreibt.de/gat048/bi_window_texture_interior_02.jpg)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

Except from the exciting double-use of (i think) bump-offsets for the *two* parallax-layers, there are two other interesting details:

**1.** If we look at the following GIF (again) we’ll see that the glass has kind of a [total-reflection](https://en.wikipedia.org/wiki/Total_external_reflection) (you can’t look “inside” anymore from narrow angles, you just see a blueish reflection). In my eyes this is a good way to

**a)** make the glass look more realistic\
**b)** avoid any visible texture-deformation at narrow angels like we could observe in SR3.

<div>

![](https://data.simonschreibt.de/gat048/bi_window_all_sides_01.gif)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

**2.** The eagle-area turns at the player-camera even if it’s not a “real” billboard! How cool is that? Look carefully and you’ll see that it’s always oriented to you:

<div>

![](https://data.simonschreibt.de/gat048/bi_window_billboarding_01.gif)

Source: [Bioshock Infinite](http://www.bioshockinfinite.com/home)

</div>

So we saw epic shaders crafted by code magicians but … why? Why not just use a “simple” glas shader and build the interior by hand? I’m sure there are more answers to this but i see two major reasons:

**1.** Adding such a shader to a surface and let the code do the rest is surely extremely time saving in comparison to building all this by hand. Especially when it comes to global changes where you want to change all windows/interiors at once.

**2.** Transparency. To render transparent objects is expensive and produces artifacts e.g. in combination with fog (see [this article](https://simonschreibt.de/gat/assassins-creed-3-lod-blending/) as an example). I don’t know if the above shaders are cheaper than doing it with real transparency, but at least i would assume that you don’t run into sorting problems – which would be a good thing, right? :)

As every time, feel free to comment or [mail](/cdn-cgi/l/email-protection#1b68727674755b6872767475687873697e72796f357f7e) or [twitter](https://twitter.com/simonschreibt) me and share your knowledge. :) I’m sure there are a lot people out there which can explain in detail why it’s better to do it the mentioned way.

<div>

<div>

Thanks for reading

</div>

You got to the end of this article. Thank you very much for taking the time!

\* Thx again to InvisGhost and Lino for suggesting the topic\
\* Thx Knobby and Minimaul for all the help in the SR3 Forum\
\* Thx to all for reading, commenting and supporting me :,)

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

The Youtuber [Punished Dartjuk](https://www.youtube.com/channel/UC5e4ilh6Tf0U85piz4A0ATQ) discovered a mysterious window in Overwatch. I think we know what’s going on, don’t we? ;)

<div>

[![](https://data.simonschreibt.de/gat048/thumbnail_youtube_01_overwatch_forward.png)](https://youtu.be/dfWxshvTo60)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Just saw [this Polycount Post](http://polycount.com/discussion/comment/2571581#Comment_2571581) about an Interior-Shader in Unity made by [Amplify Creations](https://twitter.com/amplifycreates). Looks amazing!

<div>

![](https://data.simonschreibt.de/gat048/update2/windows_01.gif)

Source: [Amplify Creations](http://polycount.com/discussion/comment/2571581#Comment_2571581)

</div>

<div>

![](https://data.simonschreibt.de/gat048/update2/windows_02.gif)

Source: [Amplify Creations](http://polycount.com/discussion/comment/2571581#Comment_2571581)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

More interior mapping incoming! First [bgolus made a post](https://twitter.com/bgolus/status/764746158145101825) how he re-created the interior mapping of Sim City 5:

<div>

![](https://data.simonschreibt.de/gat048/update3/bgolus_01.gif)

Source: [Interior Mapping in Unity by bgolus](https://twitter.com/bgolus/status/764746158145101825)

</div>

Then Layla ported it to Unreal and [posted about it here:](https://twitter.com/LaylaCode/status/765894999552716800)

<div>

![](https://data.simonschreibt.de/gat048/update3/layla_01.gif)

Source: [Interior Mapping in Unreal by Layla](https://twitter.com/LaylaCode/status/765894999552716800)

</div>

In the meantime, [dekaf](https://twitter.com/dekaf/status/907702515105329152) shared [this link](http://www.andrewwillmott.com/talks/from-aaa-to-indie) where you can get details about how the interior mapping was done in Sim City 5. Here is the video (slides are linked in the description):

<div>

[![](https://data.simonschreibt.de/gat048/thumbnail_youtube_01_indieToAAA_forward.png)](https://youtu.be/_x88tvkAGuo)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

And as if this wouldn’t be enough already, [Alex S posted this](https://twitter.com/aStrkl/status/859800496751747074) nice interior mapping based on a reflection probe:

<div>

![](https://data.simonschreibt.de/gat048/update3/alexs_01.gif)

Source: [Interior Mapping in Unity by Alex S.](https://twitter.com/aStrkl/status/859800496751747074)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 4

</div>

<div>

[Thomas Schrama](https://twitter.com/th00mmas) posted another great example for a faky-faky-interior! This time it’s from [Destiny 2](https://www.destinythegame.com/de/home).

[Link to his tweet.](https://twitter.com/th00mmas/status/924356029210611712)

<div>

![](https://data.simonschreibt.de/gat048/update4/destiny2.gif)

Source: [Destiny 2](https://www.destinythegame.com/de/home)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 5

</div>

<div>

Thanks to [Ian](https://twitter.com/PolygonCherub) for giving is the Shader Forge Code and a huge image of the whole shader network which shows the implementation of the interior mapping.

[Shader Forge Code](https://data.simonschreibt.de/gat048/update5/InteriorMap_SF.shader) (right-click, save as)\
[Shader Forge Network as JPG](https://data.simonschreibt.de/gat048/update5/shader_full.jpg)\
[interior_2d.png](https://data.simonschreibt.de/gat048/update5/interior_2d.png)\
[interior_2d_Atlas.png](https://data.simonschreibt.de/gat048/update5/interior_2d_Atlas.png)

<div>

[![](https://data.simonschreibt.de/gat048/update5/shader_full.jpg)](https://data.simonschreibt.de/gat048/update5/shader_full.jpg)

Source: [Ian’s Shader Forge Network](https://data.simonschreibt.de/gat048/update5/shader_full.jpg)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 6

</div>

<div>

[Ivan Mathy](https://twitter.com/OKatBest) just posted a cool improved version for parallax mapping. [This tweet](https://twitter.com/OKatBest/status/1603540893742424064) also contains a lot more videos to demonstrate how much better his version looks.

<div>

[Video](https://data.simonschreibt.de/gat048/update6/ivan_mathy_demo.mp4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 7

</div>

<div>

[Mohammad Reza Arashiyan](https://www.linkedin.com/in/mrarashiyan/) just posted his version for an interior shader and also offers a download link for the source on github!

- [Visit his post about the shader on LinkedIn](https://www.linkedin.com/feed/update/urn:li:activity:7161462113885003776?utm_source=share&utm_medium=member_desktop)
- [Download Source on GitHub](https://github.com/mrarashiyan/Fake-Interior-Shader)

<div>

[Video](https://data.simonschreibt.de/gat048/update7/Fake_Interior_Shader_in_Unity_cropped.mp4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 8

</div>

<div>

[Froyok](https://www.froyok.fr) just made me aware, that there has been an amazing new technique for interior mapping in the Matrix Demo. How did I miss that?! Had to add it here as an update!

- [Watch on Youtube: The Matrix Awakens: Creating a World \| Tech Talk \| State of Unreal 2022](https://www.youtube.com/watch?v=xLVJP-o0g28&t=2355s)

<div>

[Video](https://data.simonschreibt.de/gat048/update8/interior_mapping_01.mp4)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 9

</div>

<div>

SCS, makers of American Truck Simulator, made [a long post about their interior mapping](https://blog.scssoft.com/2025/02/under-hood-parallax-interiors.html)! They made a ton of research and even a new tool so that the artists can easily define the UVs for all those windows.

<div>

[![](https://data.simonschreibt.de/gat012/update3/preview.gif)](https://youtu.be/GrQT_x3ZDs0)

Under the Hood: Parallax Interiors
