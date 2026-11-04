# Stylized VFX in RIME \&#8211; Water Edition

This is a talk I gave on the [Unreal Fest Europe 2018](http://unrealfesteurope.com/) about three stylized effects in [RIME](http://www.tequilaworks.com/proyectos/rime/). It’s based on the one I gave 2017 but extended about the water materials of RiME.

<div>

[![](https://data.simonschreibt.de/gat067/thumbnail_youtube_01_forward.png)](https://youtu.be/4FIDBeF_4SI)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

Thanks to [Tequila Works](http://www.tequilaworks.com/) for letting me speak about the effects and all the nice people I had the opportunity to speak to at the event. It was awesome!

Unreal Material\
To get the material working on your Unreal Version (tested with 4.13 and 4.19.1):

1.  [Download Material Package](https://cloud.simont.de/index.php/s/YwcWFnLwaZptLAp)
2.  Extract directly to your content folder (not in a subfolder!)
3.  Start Unreal and open the main material:\
    \Content\BaseMaterials\SeaShaders\Shaders\\**OceanMaster_M**\
    Or the material instance which contains all the settings for the water in Rime Level 1:\
    \Content\BaseMaterials\SeaShaders\Settings\\**Settings_SeaStage1**

Useful Links

**You can find many creations of the RiME-Fire and -Water below the “old” RiME VFX article from 2017!**\
<https://simonschreibt.de/gat/stylized-vfx-in-rime/#update1>

**The Talk from 2017 with more Information about the Fire & Smoke**\
<https://simonschreibt.de/gat/stylized-vfx-in-rime/>

**Julian Love – “Technical Artist Bootcamp: The VFX of Diablo”**\
<https://archive.org/details/GDC2013Love>

**Tutorial: Ocean Shader with Gerstner Waves**\
<https://80.lv/articles/tutorial-ocean-shader-with-gerstner-waves/>

**Fortnite Sky Optimisation**\
<https://youtu.be/1xiwJukvb60?t=41m46s>

**Chromatic Aberration**\
<https://en.wikipedia.org/wiki/Chromatic_aberration>\
<https://simonschreibt.de/gat/teleglitch-rgb-flickering/>

**Unreal Custom UVs**\
<https://docs.unrealengine.com/en-us/Engine/Rendering/Materials/CustomizedUVs>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Ninjin42](https://twitter.com/Ninjin42) just mentioned, that the Custom UVs workflow is NOT necessary anymore to move the processing from the Pixel Shader to the Vertex Shader. Since 4.16 there is a new node called “Vertex Interpolator”. You can find more information in the [Patch Log by searching for “Vertex Interpolator”](https://docs.unrealengine.com/en-us/Support/Builds/ReleaseNotes/4_16).

Here is the part from the Patch Log:

![](https://data.simonschreibt.de/gat067/update1/vertexInterpolatorNode_01.png)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

I just added a little analysis of these dust-particles since they look similar what we achieved in RiME. [You can find the update with more explanations here.](https://simonschreibt.de/gat/stylized-vfx-in-rime/#update14)

<div>

![](https://data.simonschreibt.de/gat065/update14/showdown_cut_01.gif)

[The Showdown Effect](https://www.paradoxplaza.com/the-showdown-effect/SESE01GSKtse0001.html)
