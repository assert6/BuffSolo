# What is Color Banding? And what is it not?

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article **or** watch the movie.\
Both contain the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat055/thumbnail_youtube_01_forward.png)](https://youtu.be/PnUQ80zJXoU)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

I didn’t believe in color banding. I trusted some half-knowledge for years and now I write about it so that you don’t make the same mistake.

I’ll explain what color banding is and that texture-compression might look very similar – it’s important to recognize the difference to choose the right tools to fight it. But first I’ll give you a short overview why I got trapped in half-knowledge.

<div class="section">

</div>

My Struggle

![](https://data.simonschreibt.de/gat055/intro_comic.png)

I was like the dudes above when it came to Color Depth. With 24 Bit per pixel (smart people say 24 **bpp**) you get freakin’ **16.7 million** colors!

[Depending on where you look](http://hypertextbook.com/facts/2006/JenniferLeong.shtml) they say that the human eye can distinguish up to **“only”** 10 Million colors. Without any clue about color depth and **RGB** color channels I said things like:

![](https://data.simonschreibt.de/gat055/intro_comic_moreThanWeCanSee.png)

This let me struggle when suddenly graphic cards where able to calculate with **32**bpp. I still wouldn’t have any idea about color channels and especially not what an alpha channel could be. But I had enough half knowledge to say stuff like:

![](https://data.simonschreibt.de/gat055/intro_comic_32bit.png)

Nobody else in my “hood” would know more so my statement sounded well-grounded. Unfortunately with such a thinking it was **impossible** for me to explain these abrupt changes in the color:

<div>

![](https://data.simonschreibt.de/gat055/intro_colorBanding.png)

Source: [Homeworld Remastered Mod](https://www.google.de/imgres?imgurl=http%3A%2F%2Fmedia.moddb.com%2Fimages%2Fmods%2F1%2F19%2F18530%2Fss00258.jpg&imgrefurl=http%3A%2F%2Fwww.moddb.com%2Fmods%2Fhomeworld-remastered%2Fimages%2Fscreenshot&h=768&w=1360&tbnid=_3y_Rl9QOIUm7M%3A&docid=M0b_3S_x9ycVTM&ei=QlohVpCUKImGU4nbtbAI&tbm=isch&iact=rc&uact=3&dur=1264&page=1&start=0&ndsp=24&ved=0CCAQrQMwAGoVChMIkL2O3ObHyAIVCcMUCh2JbQ2G)

</div>

I mean … we’re talking 24bpp bro’ – **more colors than you can see**!!!!111 How is this even possible?! With the years and by stopping myself from hiding behind half knowledge I found an answers:

<div class="section">

</div>

24/32bpp isn’t enough, bro’!

24/32bpp is just the sum of 8bit for every of the three color channels (red, green and blue) and maybe an alpha channel.

8 Bits per channel.

That’s a maximum of 256 colors per channel – doesn’t sound **that** much anymore, right?

<div>

[Video](https://data.simonschreibt.de/gat055/colorBanding_rgbaExample.webm)

</div>

And if you now imagine a gradient reaching from black to white on a monitor with a resolution of 1920 pixels width you’ll quickly learn that you have to stretch your 256 colors so that you get ~8 pixels wide color bands (1920 pixels / 256 colors = 7.5 pixels per color).

![](https://data.simonschreibt.de/gat055/colorBanding_255colorsOn1920pixels.gif)

8 Pixels isn’t that much but most times you don’t have gradients going from one extreme to another. Here’s another gradient with only 30 shades and you can already see some banding.

![](https://data.simonschreibt.de/gat055/colorBanding_30colorsOn1920pixels.gif)

You can find all this dry theory in many other articles and after reading about the 256-colors-per-channel-limitation I though:

![](https://data.simonschreibt.de/gat055/intro_comic_theresNothingYouCanDo.png)

<div class="section">

</div>

Fight Color Banding

If the problem really depends on the limitation of colors (and not from texture compression which is explained later) you can’t magically create more of them **but** you can use [Dithering](https://en.wikipedia.org/wiki/Dither) to hide the limitations!

> “Dither is an intentionally applied form of noise \[…\]” “\[…\] to ease the transition between two colors, without adding any new colors to the palette.”\
> – [wikipedia.org](https://en.wikipedia.org/wiki/Dither) & [pixeljoint.com](http://pixeljoint.com/forum/forum_posts.asp?TID=11299&PID=139320#139320)

<div>

![](https://data.simonschreibt.de/gat055/dithering_example_01.png)

Source: [pixeljoint.com](http://pixeljoint.com/forum/forum_posts.asp?TID=11299&PID=139320#139320)

</div>

What this basically does is shown below. I guess especially Retro-Pixel-Artists do such stuff every day but isn’t this amazing? What a great way to hide the actual color limitation.

<div>

![](https://data.simonschreibt.de/gat055/dithering_example_02.png)

Source: [Banding in Games: A Noisy Rant](http://loopit.dk/banding_in_games.pdf)

</div>

Note that we game developers are in the lucky position that we can use such tricks while other industries really depend in accuracy. Here’s an interesting example:

> “While dithering produces a visually smooth image, the pixels no longer correlate to the source data. This matters in mission critical applications like diagnostic imaging where a tumor may only be one or two pixels big.”\
> Source: [30-Bit Color Technology for NVIDIA® Quadro®](http://www.nvidia.com/docs/IO/40049/TB-04701-001_v02_new.pdf)

If you are interested in technical details about dithering, make sure you read [Banding in Games: A Noisy Rant](http://loopit.dk/banding_in_games.pdf) and all the other links I posted in the “Links & Resources” section. But now let’s talk about a similar looking phenomenon:

<div class="section">

</div>

It looks like Color Banding but it’s not!

It’s important too see what “real” color banding is and what only might **look** like it. Here are some examples for color banding imitators:

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

If you have more examples like these, feel free to let me know!

</div>

</div>

Example 1: Texture Compression

Now let’s get to a bigger part which might be a bit more common. If you take the texture blob below and use it even for **huge** effects like the haze around a sun or an aura around an explosion, all will be **fine**, even if this smallish texture gets scaled up drastically:

![](https://data.simonschreibt.de/gat055/blob_small.png)

You might see some color banding but this is because of the limitations of the 256-color-per-channel-limitation (explained [above](#24bitIsntEnough)):

![](https://data.simonschreibt.de/gat055/blob_example_uncompressed.png)

In the upper case you can’t do much but it gets ugly when game engines use **compressed** texture data (should be almost always the case) which means for [DXT1](http://blogs.msdn.com/b/shawnhar/archive/2008/10/28/texture-compression.aspx) for example that the texture will have 65536 colors (16bpp) instead of the possible 16.7 million (24bpp) and get some compression artifacts. The good news: The texture will need way less memory and most of the times still look pretty good.

Most of the times. In this example you can clearly see how the texture got more “wobbly” due the compression:

![](https://data.simonschreibt.de/gat055/blob_example_compressed.png)

In this case it’s easy to see that the compression is the problem. But with a shiny background and maybe seeing only a part of the texture (because it’s for example used as a huge haze) you might think:

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

**“Oh, that’s color banding. I can not do anything about it. It’s the limitation of the 24bpp!”**

</div>

</div>

But if you actually notice that in **THIS** case it is the **compression** which steals your colors, you can fight against it!

Four ways of fighting compression

Here I’ll present you some ways about what you can do against the compression problems:

1\. The way of the smart Fox

You can read [this article](http://www.gamasutra.com/view/feature/130877/making_quality_game_textures.php?print=1) which describes really well how to optimize your image so that it looks well even **with** compression by using noise and precise color shifts.

<div>

![](https://data.simonschreibt.de/gat055/compression_article_01.png)

Source: [Making Quality Game Textures](http://www.gamasutra.com/view/feature/130877/making_quality_game_textures.php?print=1)

</div>

2\. No way. No compression.

If you have control over your pipeline you could **not** compress this special texture to avoid any compression artifacts and color shifts. This costs more space but if your texture isn’t too big and you don’t do this too often, it should be fine. Even if the texture is small and therefore contains not many color information, the graphic card will interpolate the values in-between very well. That’s why even small (uncompressed) textures work well for gradients.

![](https://data.simonschreibt.de/gat055/blob_example_uncompressed3DsMax.png)

3\. The Way of the furious Programmer

I **don’t** recommend this but of course you could just use a huge 2048x2048px blob texture to make the artifacts visually smaller. Besides of that programmers will give you a death-stare you can’t avoid tiny artifacts which might be visible when the texture is scaled up a lot. In addition there some greenish/reddish color shifting going on which can also be a distraction:

![](https://data.simonschreibt.de/gat055/blob_example_compressed2048.png)

Actually it’s really interesting that these color shift happen because not every color channel gets compressed with the same quality. With DXT1 for example the green channel gets 6 bit while red and blue only get 5 bit (makes 16 bit in total). This is because [the human eye is more sensitive when it comes to green values](https://en.wikipedia.org/wiki/High_color).

<div class="section">

</div>

4\. The way of the not existing texture

I learned a really smart trick from [Alex](http://www.abalakin.de/) which is to not use textures at all. Details are written down in an other article: [X:Rebirth – Geometric Lensflares](https://simonschreibt.de/gat/xrebirth-geometric-lensflares/). But for those who don’t like clicking links, here’s a preview:

<div>

[Video](https://data.simonschreibt.de/gat053/lensflare_wireframes.webm)

\
Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

And not to forget, the backgrounds in Homeworld were done via Vertex Color too! I wrote about this [here](https://simonschreibt.de/gat/homeworld-2-backgrounds/).

<div>

![](https://data.simonschreibt.de/gat055/vertexColor_homeworld.png)

Source: [Homeworld](https://en.wikipedia.org/wiki/Homeworld)

</div>

Example 2: Faceted Geometry

Another nice example which has nothing to do with color banding but with the shading of narrow polygons. Here’s what the author described it as:

> “what the… oh”….not banding, just faceted geometry…\
> – [Banding in Games: A Noisy Rant](http://loopit.dk/banding_in_games.pdf)

<div>

![](https://data.simonschreibt.de/gat055/problem_facetedGeometry.png)

Source: [Banding in Games: A Noisy Rant](http://loopit.dk/banding_in_games.pdf)

</div>

That’s it!

Thank you for reading and let me know if you like the content of this article or if something is wrong or needs to be added.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Thanks [MrEiwe](https://twitter.com/MrEiwe) for this link about [hardware-dithering and framerate control in monitors](http://www.tftcentral.co.uk/featurescontent.htm#dithering). And here’s a huge article about [realtime-compression and a lot explanation about DXT](http://www.nvidia.com/object/real-time-ycocg-dxt-compression.html) – Thanks for the link [p1xelcoder](https://twitter.com/p1xelcoder).

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Konrad – a friend of mine –](http://www.konradhoeffner.de) had an interesting idea which I would love to hear your opinion about. Instead of increasing all three of the RGB values simultaneously by +1 for creating a gradient, he mentioned to split it up and first add +1 to one channel, then add +1 to the next channel. Here’s an example:

![](https://data.simonschreibt.de/gat055/update2/gradient_example.png)

At the top you see a standard color gradient (increased contrast for better visibility) where gray values are brightened up by adding +1 to all of the RGB channels.

At the bottom you see smaller color stripes where first the green channel gets +1 and then the blue channel. Of course this creates color where you intend to have only grey values but seeing it from far makes this detail less prominent.

![](https://data.simonschreibt.de/gat055/update2/gradient_full.png)

Here’s an [example with 1920 pixels width](https://data.simonschreibt.de/gat055/update2/gradient_full.png) (click the link or Right-Click on the image and choose “Open in Tab”). The upper area of the image is a standard gradient and the lower area is a version created with the mentioned method. To me it looks a bit more smoother seeing it from far.

What do you think about this method? Was it used somewhere already – Is there a name for it? Or is it not usable because of problems with compression, post-effects or something else?

p.s. after tweeting this update [pixelmager](https://twitter.com/pixelmager) responded with this [shaderToy link](https://www.shadertoy.com/view/4sjXWw) showing of several approaches to this topic. :,)

<div>

![](https://data.simonschreibt.de/gat055/update2/gradient_shadertoy.png)

Source: [lut gradient \[-1:1\] (tweaked)](https://www.shadertoy.com/view/4sjXWw)

</div>

</div>

</div>

 

Links & Resources

**Color Banding & Perception**\
\[a01\] [Banding in Games: A Noisy Rant](http://loopit.dk/banding_in_games.pdf)\
\[a02\] [Number of Colors Distinguishable by the Human Eye](http://hypertextbook.com/facts/2006/JenniferLeong.shtml)\
\[a03\] [Understanding the HP DreamColor 30-bit Panel](http://www.hp.com/united-states/campaigns/workstations/pdfs/lp2480zx-30-bit-panel.pdf)\
\[a04\] [30-Bit Color Technology for NVIDIA® Quadro®](http://www.nvidia.com/docs/IO/40049/TB-04701-001_v02_new.pdf)\
\[a05\] [High quality GIF with FFmpeg](http://blog.pkh.me/p/21-high-quality-gif-with-ffmpeg.html)\
\[d01\] [Discussion: Is 32-bit color depth enough?](http://graphicdesign.stackexchange.com/questions/47133/is-32-bit-color-depth-enough)

**Compression**\
\[a06\] [Making Quality Game Textures](http://www.gamasutra.com/view/feature/130877/making_quality_game_textures.php?print=1)\
\[a07\] [DDS Types](http://www.poopinmymouth.com/tutorials/dds-types.html)\
\[a08\] [Texture Compression](http://blogs.msdn.com/b/shawnhar/archive/2008/10/28/texture-compression.aspx)\
\[a09\] [Real-Time Normal Map DXT Compression](http://www.nvidia.de/object/real-time-normal-map-dxt-compression.html)\
\[a10\] [Texture Compression Techniques and Tips](http://www.gamasutra.com/view/feature/130906/texture_compression_techniques_and_.php)\
\[a11\] [Real-Time YCoCg-DXT Compression](http://www.nvidia.com/object/real-time-ycocg-dxt-compression.html)

**Dithering**\
\[a12\] [Wikipedia: Dither](https://en.wikipedia.org/wiki/Dither)\
\[a13\] [How to fix color banding with dithering](http://www.anisopteragames.com/how-to-fix-color-banding-with-dithering/)\
\[a14\] [HDR Dithering](http://sandervanrossen.blogspot.dk/2012/02/hdr-dithering.html)\
\[a15\] [Dithering in Unreal](https://www.doomworld.com/vb/everything-else/69759-unreals-texture-dithering/)\
\[a16\] [The Pixel Art Tutorial: Dithering](http://pixeljoint.com/forum/forum_posts.asp?TID=11299&PID=139320#139320)\
\[a17\] [Dithering and Frame Rate Control (FRC)](http://www.tftcentral.co.uk/featurescontent.htm#dithering)

**sRGB, Gamma Correction, HDMI**\
\[a18\] [GPU Gems 3: The Importance of Being Linear](http://http.developer.nvidia.com/GPUGems3/gpugems3_ch24.html)\
\[a19\] [A Standard Default Color Space for the Internet – sRGB](http://www.w3.org/Graphics/Color/sRGB)\
\[a20\] [HDMI Standard, Cables and Color Depth](http://www.kramerelectronics.com/downloads/white-papers/effects_of_color_depth_4.pdf)\
\[a21\] [10 Bit Color support on NVidia GPUs](http://nvidia.custhelp.com/app/answers/detail/a_id/3011/~/10-bit-per-color-support-on-nvidia-geforce-gpus)
