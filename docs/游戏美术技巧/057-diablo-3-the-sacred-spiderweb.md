# Diablo 3 \&#8211; The sacred spiderweb

<div>

<div>

You can choose!

</div>

<div>

</div>

<div>

Read the article **or** watch the movie.\
Both contain (almost) the same content.

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat058/thumbnail_youtube_01_forward.png)](https://youtu.be/NuSrgiQdkjg)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

![](https://data.simonschreibt.de/gat057/headline_introduction.png)

For me one of the hardest things while doing art is learning **What makes things look good?** For example: It is easy to notice, that the **left** sphere is missing a shadow to be “grounded” in the scene:

![](https://data.simonschreibt.de/gat057/sphereExample_01.png)

Now we’ve light and shadow in the scene and this means there’s nothing to improve, isn’t it? Not quite. The problem is that further improvements are more subtle but still add a lot to the quality.

Only if you learn about indirect lighting and soft shadows you are able to update the sphere like below (shadow fades and is soft, the lower part of the sphere receives a bit reflected light from the ground):

![](https://data.simonschreibt.de/gat057/sphereExample_02.png)

What I want to state is, that it’s often hard to say **WHY** something looks good or does not. Often you achieve big difference even if the tweaks itself are less remarkable than going from no-shadow to sphere-with-shadow.\
Additionally many of these elements are hard to spot but easy to miss – if you don’t know about them already.

One way of getting the details right is using references ([I described one method here](https://simonschreibt.de/wft/delayed-reference-method)). But today I wanna talk about a situation where I **did not** get it right **even WITH references**.

![](https://data.simonschreibt.de/gat057/headline_whatstheproblem.png)

While working on [Sacred 2](http://www.sacred2.com) I saw some spiderwebs in the game which looked like this:

<div>

![](https://data.simonschreibt.de/gat057/spiderwebSacred2_01.png)

Source: [Sacred 2](http://www.sacred2.com)

</div>

Just by counting the fact, this is a perfect spiderweb, right? It has the structure of a spiderweb, the strings “hang” really nice, the color isn’t out of place … so why did I think that it could be improved (but of course had no idea how)?\
Even a **quick** Google-Search for “spiderweb” **didn’t** help me. The first results show spiderwebs how (I guess) everyone would imagine them and they look very similar to the ones in the Sacred game:

![](https://data.simonschreibt.de/gat057/spiderwebGoogle_01.png)

That’s why I didn’t have any improvement-idea and forgot about the issue until I played Diablo 3. I saw **their** spiderwebs and it opened my eyes:

<div>

![](https://data.simonschreibt.de/gat057/spiderwebDiablo3_01.png)

Source: [Diablo 3](http://us.battle.net/d3)

</div>

Later I saw spiderwebs in a Batman which even **move**:

<div>

[Video](https://data.simonschreibt.de/gat057/spiderwebBatman_01.webm)

\
Source: [Batman: Arkham Asylum](https://en.wikipedia.org/wiki/Batman:_Arkham_Asylum)

</div>

Sometimes you have to step back to see the whole picture and it couldn’t be more true here. If you don’t watch a spiderweb in closeup (like I did) …

<div>

![](https://data.simonschreibt.de/gat057/spiderwebRealworld_02.png)

Source: [Deviant Art: manWe-cz](http://manwe-cz.deviantart.com/art/Frozen-Spiderweb-146133170)

</div>

… but step back it might look more like this (OK this example is a bit extreme but I hope you understand my point):

<div>

![](https://data.simonschreibt.de/gat057/spiderwebRealworld_01.png)

Source: [gizmodo.com](https://io9.gizmodo.com/thousands-of-spiders-have-teamed-up-to-create-this-horr-1723633154)

</div>

With all these examples we can state that the Sacred 2 web has problems in the following areas:

- **Scale:** It looks like a tiny web which was scaled up a lot. Even by supposing it was built by a HUGE spider it could be expected to have a different and more detailed structure.
- **Softness**: Diablo and Batman use soft-alpha (see below) to make their webs vail-like while the Sacred web is pretty harsh.
- **Movement**: The slow and wavy movement in the web of the Batman game adds the final touch.

<div>

![](https://data.simonschreibt.de/gat057/spiderwebSacred2_01.png)

Source: [Sacred 2](http://www.sacred2.com)

</div>

Now we know what we want to achieve which is a very important goal. But especially for us game developers it’s difficult because even if we know what we need, the technology must be capable of simulating or at least faking it (e.g. global illumination, reflections, translucency …) – and we’ve to be aware of which technique is best suited for what we want to achieve.

![](https://data.simonschreibt.de/gat057/headline_technology.png)

I can’t remember why but for some reason we used a “hard” alpha-channel (alpha1, alphaTest) for the spiderwebs in Sacred 2 which didn’t allow smooth transparencies.

Here’s again the great Batman-Example how it **could** have looked:

<div>

[Video](https://data.simonschreibt.de/gat057/spiderwebBatman_01.webm)

\
Source: [Batman: Arkham Asylum](https://en.wikipedia.org/wiki/Batman:_Arkham_Asylum)

</div>

But to be honest, back in the days I didn’t even think about suggesting a soft-alpha/alpha8. I just didn’t have the eye for seeing what’s missing, for knowing what technology would be necessary and I didn’t make a step back (and searched longer for references showing spiderwebs from a certain distance) to see that there’s something wrong with the scale.

The Diablo spiderwebs where eye-opening to me and the Batman games spiced it up even more. Here are more examples for moving webs:

<div>

[Video](https://data.simonschreibt.de/gat057/spiderwebBatman_02.webm)

\
Source: [Batman: Arkham Asylum](https://en.wikipedia.org/wiki/Batman:_Arkham_Asylum)

</div>

Isn’t that beautiful?

<div>

[Video](https://data.simonschreibt.de/gat057/spiderwebBatman_03.webm)

\
Source: [Batman: Arkham Asylum](https://en.wikipedia.org/wiki/Batman:_Arkham_Asylum)

</div>

It wasn’t really a “trick” but I hope you liked it anyway. :) Maybe you’ll find it useful if you have to do spiderwebs in the future or you can understand/appreciate the problems we artists sometimes have.

Have a nice day!

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[loginatu](https://www.youtube.com/user/loginatu2) mentioned that spiderwebs may catch a lot of dust and send this example:

“The Sacred version is not necessarily bad, spider web and specially aged ones gather dust over time and they get that old, heavy look, especially in caves or old enclosed spaces”

<div>

![](http://images.nationalgeographic.com/wpf/media-live/photos/000/266/cache/dusty-spiderwebs_26691_600x450.jpg?01AD=3n61AWGWxW0Cjgdom5M9XHb1cvJ6jm2p2ct1M5OqwVRSR9fahd6H9Jw&01RI=3BC2EE7CF245177&01NA=na)

Source: [National Geographics](http://images.nationalgeographic.com/wpf/media-live/photos/000/266/cache/dusty-spiderwebs_26691_600x450.jpg?01AD=3n61AWGWxW0Cjgdom5M9XHb1cvJ6jm2p2ct1M5OqwVRSR9fahd6H9Jw&01RI=3BC2EE7CF245177&01NA=na)

</div>

Also I like the [comment of reddit user mylon](https://www.reddit.com/r/gamedev/comments/40z3dd/i_wrote_about_spiderwebs_in_games_and_the/cyyvtqb) because it gives a very interesting view on the topic:

“\[…\] You see this a lot in other media where the portrayal seems poor but it’s done to convey meaning rather than be accurate. Is this for the best? I don’t really think so but sometimes it works. Good example is hacking in movies. It’s always mashing keys to make lines appear on a console or windows pop up. \[…\]”

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Did I say [Diablo III](http://us.battle.net/d3) has no motion in their spiderwebs? Here are some examples I discovered after some more “research”:

<div>

[Video](https://data.simonschreibt.de/gat057/update1/spiderweb_02.webm)

\
Source: [Diablo III](http://us.battle.net/d3)

</div>

<div>

[Video](https://data.simonschreibt.de/gat057/update1/spiderweb_03.webm)

\
Source: [Diablo III](http://us.battle.net/d3)
