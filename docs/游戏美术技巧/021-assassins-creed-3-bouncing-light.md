# Assassins Creed 3 \&#8211; Bouncing Light

A basic outdoor light setup would contain a reddish sun and a blueish ambient light to fake some global illumination of the sky. But in [AC3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx) i noticed a third source of light: bouncing light. It’s just the sun light coming back from the ground.

<div>

![](https://data.simonschreibt.de/gat021/ac_bounclight.jpg)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

I don’t know how they did it, but i would guess they just created a third light on the opposite site of the sun & below the ground. Because you don’t want to have the ground shadows affected by this light.\
![](https://data.simonschreibt.de/gat021/ac_scene.jpg)I tried this in a small render and i think the third light gives a very nice contrast and more volume. I used the same color as the sun had, but with less intensity but more saturation instead.

<div>

![](https://data.simonschreibt.de/gat021/lighttest_500.jpg)

**Left**: Sun + blue ambient light source. **Right**: Sun + Ambient + “Bounce” light source.

</div>

I tried to find out if UDK has something like this in their light settings so you wouldn’t need to create a 3rd light source but i couldn’t find it on the first look. Feel free to drop a comment if you know how this is done on modern engines.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Thanks to [gamepat](http://gamepat.de/portfolio/) & [Félix](http://felixenfeu.blogspot.de/) we have some links to look at! Visit the comment section (also for their text) or check the links directly:

[Crytek Global Illumination Paper](http://www.crytek.com/download/20100301_lpv.pdf)\
[UDK GI Movie](https://www.youtube.com/watch?v=vPQ3BbuYVh8)\
[Crytek GI Movie](https://www.youtube.com/watch?v=9WyOH23-fwo)\
[Blender GI Movie](https://www.youtube.com/watch?v=xsV9Ln_TLa8)\
[Mirrors Edge Light Presentation](http://fr.slideshare.net/DICEStudio/henrikgdc09-compat)
