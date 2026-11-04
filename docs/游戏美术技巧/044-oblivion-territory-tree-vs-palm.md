# Oblivion Territory: Tree vs. Palm

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2).

Today, a tree from [The Elder Scrolls: Oblivion](http://www.elderscrolls.com/oblivion/) and a palm tree from [Enemy Territory: Quake Wars](http://www.splashdamage.com/etqw) will compete for us! This article is about how vegetation can be optimized to be able to show many (palm)trees in a level.

<div>

![](https://data.simonschreibt.de/gat044/blog_boxring01.jpg)

</div>

# Round \#1 – Optimization

In the **distance**, both games use **one simple billboard** (and a texture) to display the (palm)tree. This saves many polygons.

<div>

![](https://data.simonschreibt.de/gat044/blog_sprite_vs_detail_02.gif)

*Source: [Enemy Territory: Quake Wars](http://www.splashdamage.com/etqw) (left) [TES: Oblivion](http://www.elderscrolls.com/oblivion/) (right)*

</div>

Enemy Territory has the great “set r_skipdiffuse 1” command, which let you deactivate the diffuse texture to see only the geometry (in black color). In Oblivion, on the other hand, you can turn the “Tree Fade” slider to “0” which makes you see only billboard trees. Both options are great to visualize the difference between the fully detailed version and the simple billboard for the distance.

1 Point for both of them, as they are both very optimized\!1:1

# Round \#2 – LOD Blending

For the next round, the opponents have to answer the question:

<div>

![](https://data.simonschreibt.de/gat044/blog_willitblend)

*Provided with the kind permission by [Blendtec ®](http://www.blendtec.com/)*

</div>

The answer is: **YES**! Both blend between their detailed version and the simple billboard. Instead if “just” doing a hard switching, they use a “grainy blend” to hide the transition (it’s called “Dithering”, we already saw it in my article about [Assassin’s Creed LOD blending](https://simonschreibt.de/gat/assassins-creed-3-lod-blending/)).

If you look carefully, you’ll see that they first blend in the detail geometry and **then** fade out the sprite while you approach them. If you depart, the sprite fades in first and **then** the geometry fades out. With that, they avoid showing a 50% transparent tree/palm when geometry and sprite are both fade in/out and “meet” at 50% fading progress.

<div>

<div>

<div>

![](https://data.simonschreibt.de/gat044/blog_palm_sprite_vs_detail_01.gif)

*Source: [Enemy Territory: Quake Wars](http://www.splashdamage.com/etqw)*

</div>

</div>

<div>

<div>

![](https://data.simonschreibt.de/gat044/blog_tree_sprite_vs_detail_01.gif)

*Source: [TES: Oblivion](http://www.elderscrolls.com/oblivion/)*

</div>

</div>

</div>

There’s a light \*plop\* on the palm tree, but this nice, careful timing of the fading gets a shiny point for both of them!\
2:2

# Round \#3 – Variation

When it comes to variation, the games use a different approach.

Enemy Territory offers variation in the sense that they store **several sprites** of their palm tree captured from **different directions**. Depending on your relative viewing direction to the palm tree, they pick a different sprite. So, if you circle around it, you’ll see the palm tree changing shape even thought it’s just a billboard (this is called an “imposter”)!

<div>

![](https://data.simonschreibt.de/gat044/blog_palm_spire_change_01.gif)

*Source: [Enemy Territory: Quake Wars](http://www.splashdamage.com/etqw)*

</div>

This is what the palm tree texture looks like: The same palm tree but captured from 12 different directions:

<div>

![](https://data.simonschreibt.de/gat044/blog_palm_texture_01.jpg)

*Source: [Enemy Territory: Quake Wars](http://www.splashdamage.com/etqw)*

</div>

It’s interesting that they packed the Diffuse & Normal Map together in one texture.

While Oblivion does **not** swap the sprite depending on the viewing angle, the game does offer **different** tree types (where there is only one type of palm tree shown in Enemy Territory).

<div>

![](https://data.simonschreibt.de/gat044/blog_tree_spire_change_01.gif)

*Source: [TES: Oblivion](http://www.elderscrolls.com/oblivion/)*

</div>

I combined all the different tree sprites from Oblivion into this wonderful collage below.

<div>

![](https://data.simonschreibt.de/gat044/blog_tree_variantion_01)

*Source of the tree texture: [TES: Oblivion](http://www.elderscrolls.com/oblivion/)*

</div>

So, where Oblivion offers more variation, Enemy Territory offers more flexibility! I would say, it’s fair to give both a point.3:3\
♥\

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Thanks [Mueckenmann](https://twitter.com/Mueckenmann) for sharing [this wonderful article](http://blog.wolfire.com/2010/10/Imposters) about the creation of imposters for trees. Oh and it also contains the correct name for the “famous” fading: stippling!

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Just found this nice little insight into Uncharted 4 Imposter creation since it looks similar to what Enemy Territory did. Click here to [see the complete talk](https://www.youtube.com/watch?v=aZJQuHZQakQ&feature=youtu.be&t=12m40s).

<div>

[Video](https://data.simonschreibt.de/gat044/uncharted4_imposter.webm)

\
Source: [Uncharted 4’s Technical Art Culture](https://www.youtube.com/watch?v=aZJQuHZQakQ&feature=youtu.be&t=12m40s)
