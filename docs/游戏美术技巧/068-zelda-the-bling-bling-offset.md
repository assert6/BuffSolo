# Zelda \&#8211; The Bling-Bling Offset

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

[![](https://data.simonschreibt.de/gat068/thumbnail_youtube_01_forward.png)](https://youtu.be/FEMqR7ggSwE)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

![](https://data.simonschreibt.de/gat068/headline_introduction_01.gif)

Welcome! Today we’re going to talk about: **An apple**.

Actually, it’s not directly the apple, but the **bling-effect on the apple** (from [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)) we’re interested in. Notice, that we still **do see** the effect even when the apple is **hidden** in high grass (**right** side of the video)!

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_01_introduction.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Before I present you why all of this is **not** as easy-peasy as it may seem, let’s watch an example why such an effect can be **very** helpful to find an item in grass:

<div>

[Video](https://data.simonschreibt.de/gat068/rust_01.mp4)

\
Source: [Rust – Let’s Play by Max Mears](https://www.youtube.com/watch?v=tVarcvlfr8Y)

</div>

As you just saw, it can be hard to find items without a little help. In Sacred 2 we solved the problem by adding column-like effects which where **higher** than the surroundings:

<div>

[Video](https://data.simonschreibt.de/gat068/sacred2_01.mp4)

\
Source: [Sacred 2 – Let’s Play by ThordTV](https://www.youtube.com/watch?v=qkaiVYQIiq8)

</div>

Now that we know **why** such an effect is useful, let’s look at the effect in Zelda and the two major problems they had to deal with.

\

![](https://data.simonschreibt.de/gat068/dollar_01.png)

The first problem: Our object could be **occluded** when put into high grass (and therefore the effect as well). But for some reason we do see the effect even **through** grass in the Zelda game:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_04_apple_onHighGrass.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

That’s very cool. But, how did they do it?

I would have expected a behavior like below, where object and effect get occluded by the grass blades:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_09_apple_grassOverlap.mp4)

</div>

Let me quickly present three initial ideas for solutions which came into my mind:

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

Spoiler from Future-Simon: The following three theories are wrong.

</div>

</div>

![](https://data.simonschreibt.de/gat068/apple_idea_01.png)

My initial idea: Could that be a lens-flare? Lens-flares get drawn **on top** of everything (because they are a phenomenon occurring **within the camera** and therefore drawn **in front** of the whole scene). As long as no grass blade hides the effect, this would work…

![](https://data.simonschreibt.de/gat068/zelda_bling_10_grass_lensflare_02.png)

…but the lens-flare would disappear as soon as the effect gets occluded:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_10_grass_lensflare.mp4)

</div>

![](https://data.simonschreibt.de/gat068/apple_idea_02.png)

Another idea: Maybe they draw the effect **always on top** of the whole scene.

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_10_grass_lensflare_03.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Hm…OK, bad idea. As you saw, if a totally different object (e.g. tree) is **in between** the camera and the object **with** effect, the latter would be drawn on top. That’s not so good.

![](https://data.simonschreibt.de/gat068/apple_idea_03.png)

Could it be a very **special** grass-material? Where **only the effect** is allowed to be drawn on top but everything else is **not**?

Nothing of that is correct. It’s just a prove that I tend to think too complicated. The Zelda-developers did a very simple (but in my eyes genius) trick to overcome the problem. Are you ready? Here it is:

The **object** does **not** get modified but the **effect-position** gets moved **upwards** depending on the surrounding:

![](https://data.simonschreibt.de/gat068/zelda_bling_04_apple_onHighGrass_02.png)

Below you can see this in more detail: On the **left** the effect is **directly at** the apple (because the game detects somehow, that it lays on solid ground without grass), while on the **right** it’s slightly moved upward because the apple lays in **low grass**.

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_02_apple_onLowGrass.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

It gets more obvious when we look at really **high** grass. There, the effect is offset about a huge amount (look at the UI, it shows where the apple actually is, while the effect is way up in the air)!

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_05_apple_linkOverlap_02.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Isn’t that amazingly simple? And it works so well! I never noticed that trick while just enjoying the game. Usually, while **running towards** an item, the UI-Hint for the “Pick up” appears **early enough** and then I press the button and just collect it. Do you notice the difference between the object-position and effect-position in this video?

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_04_apple_onHighGrass_runTowards.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Here I marked it to see it more easily:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_04_apple_onHighGrass_runTowards_02.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Very. Well. Done! I really love this simple approach and I hope you liked it as well! Now, let’s look at the second problem.

![](https://data.simonschreibt.de/gat068/dollar_02.png)

Let’s look at the apple again. Do you notice something?

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_01_apple_onStone_02.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

The question should be: What do you **not** notice? Usually when placing particles near to other surfaces you can see **clipping** happening.

Here I spawn a particle **on a sphere-surface** (the blue sphere-wireframe) which covers the volume of the apple. We see, that the particles **intersect** with the surface or are spawned **behind** the apple.

<div>

[Video](https://data.simonschreibt.de/gat068/unity_06_apple_0.4.mp4)

</div>

One idea to fix this could be to increase the spawn-area:

<div>

[Video](https://data.simonschreibt.de/gat068/unity_08_apple_0.6.mp4)

</div>

But now it floats in the air **beside** the apple and still appears sometimes **behind** the object.

So, how is it done in Zelda?

I got only one idea to fix this: **“Pivot Offset” (Unity**) or **“Camera Offset” (Unreal**). Here again our problem scenario: The Particles are spawned near the object and therefore do **clip/intersect** with the apple or appear **behind** it:

<div>

[Video](https://data.simonschreibt.de/gat068/misc_offsetVisualisation_01_01.mp4)

</div>

The same situation seen from the camera:

<div>

[Video](https://data.simonschreibt.de/gat068/misc_offsetVisualisation_01_02.mp4)

</div>

And here is the solution:

To prevent the particles from clipping, you can **offset** the particle towards the camera. Imagine a path from the particle-origin to the center of the camera and move the particle on this line:

<div>

[Video](https://data.simonschreibt.de/gat068/misc_offsetVisualisation_02_01.mp4)

</div>

The same situation seen from the camera:

<div>

[Video](https://data.simonschreibt.de/gat068/misc_offsetVisualisation_02_02.mp4)

</div>

This little trick avoids the clipping-problem and still keeps the particles **within the silhouette** of the object! It’s an amazing simple but effective solution.

One thing which can happen though: When the camera gets **inbetween** the offset particle and the object, the particles “disappear” since they are now behind the camera:

<div>

[Video](https://data.simonschreibt.de/gat068/misc_offsetVisualisation_03_01.mp4)

</div>

The offset is a powerful trick. Not only to prevent particles from clipping like below …

<div>

[Video](https://data.simonschreibt.de/gat068/unity_10_offset_facing.mp4)

</div>

… but also to spawn particles **behind** an object (instead in front by) which gives the impression of an aura:

<div>

[Video](https://data.simonschreibt.de/gat068/unity_11_offset_aura.mp4)

</div>

Just for comparison, here is the same thing **without** the offset:

<div>

[Video](https://data.simonschreibt.de/gat068/unity_11_offset_aura_02.mp4)

</div>

And here is how you setup the camera/pivot-offset in…

**Unreal**\
![](https://data.simonschreibt.de/gat068/misc_unity_ui_01.png)

**Unity**\
![](https://data.simonschreibt.de/gat068/misc_unreal_ui_01.png)

I hope you liked this little trick as well. There are no more ticks to show but some additional observations i made during investigating the topic.

![](https://data.simonschreibt.de/gat068/headline_observations_01.gif)

Here are the two little observations which might be interesting.

![](https://data.simonschreibt.de/gat068/apple_idea_01.png)

**Long Items**: Not every item in the game is round like an apple but every item has the bling-effect. Long weapons for example are an extreme case. Looking at them from the side works perfectly fine – note that the bling is only created **in the center area** of the weapon:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_06_apple_longWeapon.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Looking at the weapon from **narrow angles** reveals that the offset **isn’t** big enough to push the bling-effect **in front** of the blade and therefore we can see intersections:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_07_apple_longWeapon.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

![](https://data.simonschreibt.de/gat068/apple_idea_02.png)

**Lens-flares**: In a cave I found these sparkling stones and you may think it’s made with **the same** tricks like before:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_lensflare_01.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

At first, I thought the same, especially after climbing on the rocks and seeing the blink-effect appear **in front** of Link. This is the offset, which pushes the effects nearer to the camera:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_lensflare_03_linkOverlap_02.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

But then I saw that the effect is actually rendered **even on top** of the little flower which is very **near to the camera** and therefore far away from the rock (and its effects). **Remember**: The offset-trick should only be used for **small** distance to avoid, that the camera suddenly is **behind** the effect!

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_lensflare_04_flowerOverlap.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Here is a zoomed image where you see how the effect is rendered on top of the flower:

<div>

![](https://data.simonschreibt.de/gat068/zelda_lensflare_04_flowerOverlap_02.png)

[Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

Remember, the other effect was rendered on top of its assigned object (e.g. the apple) but if there’s an independent object in front, the effect would be occluded. Here for instance we have Link is standing on front of the apple and the effect is never in front of Links leg:

<div>

[Video](https://data.simonschreibt.de/gat068/zelda_bling_05_apple_linkOverlap.mp4)

\
Source: [Zelda: Breath of the Wild](http://www.zelda.com/breath-of-the-wild/)

</div>

That’s why I have the suspicion, that these effects are **real lens-flares**!

Thanks for reading, I hope you liked it and wish you a nice day!\
Simon

![](https://data.simonschreibt.de/gat068/link_01_animated.gif)
