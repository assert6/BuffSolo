# Teleglitch \&#8211; Viewcones

<div>

<div>

<div>

</div>

<div>

![](https://data.simonschreibt.de/assets/flag_ch.png)

</div>

<div>

[Chinese Version](http://qiankanglai.me/2016/04/09/teleglitch-viewcones/) by [Kanglai Qian](http://qiankanglai.me)

</div>

<div>

</div>

</div>

</div>

[**Nox**](https://en.wikipedia.org/wiki/Nox_%28video_game%29) had a very nice feature: dynamic view cones! When the player moved, they were updated in real time. What an eye catcher!

<div>

![](https://data.simonschreibt.de/gat002/nox.gif)

Source: [Nox PC Gameplay – Conjurer Chapter 1-2 HD](https://www.youtube.com/watch?v=0OXvIj8l5Sk) by [marquis0r](https://www.youtube.com/user/marquis0r?feature=watch)

</div>

The indie game [Teleglitch](http://teleglitch.com/) also has this feature. “Awesome Simon, thank you for pointing this out. Next!”. Not so fast, little Padawan! I mention this, because they fake the view cones in a very interesting way! At first I also thought “Oh ok, they have this Nox-Effect nice.” but after a while i noticed, that they move a bit differently. And then i saw how it works.

<div class="section">

<div>

![](https://data.simonschreibt.de/gat002/teleglitch.gif)

Source: [Let’s Look At: Teleglitch! \[PC\]](https://www.youtube.com/watch?v=Y4IwpXsx2JE) by [NorthernLion](https://www.youtube.com/user/Northernlion?feature=watch)

</div>

No I didn’t! Twice. I was corrected via mail and also now via a comment from johann and i have no idea why i didn’t updated the article… but better later then never, right? \*correct mode on\*

~~The code extrudes black “walls” above some objects and the walls upwards to the camera. Simple but awesome. But they don’t let the black walls start directly at the top of the objects. There’s a small gap in between so you can still see the top areas of the objects/walls. I love it.~~

Here’s the quote of the mail i got:

> Actually, the line of sight shadows aren’t done with perspective. They are just black polygons extruded from the walls away from the player. The math is similar to black 3d walls extruding towards the camera, but if you really look at them, they aren’t.

Since my originally thoughts are at least *similar* to the actual technique, i think i can let the following stay in the article:\

</div>

Because i have no idea about math and coding, and it’s hard for me to imagine things which i can’t see. So i checked the difference of “real” view cones vs. extruded walls (which isn’t what they actualy did, but at least it’s similar). What i saw was, that the columns aren’t 100% correct, but definitely good enough. Have a look Mr. Bond:

![](https://data.simonschreibt.de/gat002/cone_vergleich.gif)

I can only speak for myself but this impressed me a lot. This is a great idea to save the time which would be necessary to code “real” view cones. Oh and if you’re a coder and interested, one of the developers sent me a link to [the code](http://pastebin.com/x7LV33Ft).

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png) Update 1

</div>

<div>

I thought about [Diablo 2](http://eu.blizzard.com/de-de/games/d2/) one day and they had also some of these view cones. Really interesting because they don’t have any 3D information to calculate these.

<div>

![](https://data.simonschreibt.de/gat002/diablo2_schatten.gif)

Source: [Diablo 2](http://eu.blizzard.com/de-de/games/d2/)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Eric Tahiri](https://twitter.com/TheRealEriction) created the effect in Unreal and [showed his results here](https://twitter.com/TheRealEriction/status/1038467115613704192). Nice! :)

<div>

[Video](https://data.simonschreibt.de/gat002/update2/Dmlfe3jV4AEsBm3.mp4)

\
Source: [Viewcones by Eric Tahiri](https://twitter.com/TheRealEriction/status/1038467115613704192)
