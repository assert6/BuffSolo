# Jedi: Fallen Order \&#8211; Splishy Splashy

This article was updated. Jump to [Update 1](#update1).

What can I say, I like **water textures**. You too? If so, let’s take a look at some water effects in [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)! If you want, you can jump to specific sections with this index:

<div>

[Splash](#splash) • [Impact](#impact) • [Drops](#drops) • [Bubbles](#bubbles) • [Waterfalls](#waterfalls)

</div>

One day, I was happily jumping into a puddle and thought to myself: *“I wonder what the textures look like for this effect!”*

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/splash_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Interesting: The first jump doesn’t trigger a splash when I land. Only the second (higher) jump does! It looks like there’s a timer and splashes are only allowed to re-trigger after a certain cooldown.

# Splash

Turns out, there are (almost) no textures used! Instead, they use **mesh particles**. Of course, it’s not uncommon to use splashy meshes in modern games, but to be honest, I didn’t expect, that 95% of the splash is mesh based:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/splash_wireframe_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Indeed, there are some “classic” particles, but those are only used for the small drops. Below, you can see their texture (I assume that each particle gets random UVs assigned to use one of the bubble bobbles):

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/splash_textures_01-1024x507.png)](https://simonschreibt.de/wp-content/uploads/2023/05/splash_textures_01.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

The majority of the effect is based on **mesh particles** with a nice (refraction) shader. Yes, these meshes contain way more geometry than a standard particle (with only 4 vertices) but there’s no wasted overdraw which is a huge plus.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/splash_wireframe_02.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

By the way, there is a nice [tutorial out there for creating such splashy meshes](https://vimeo.com/213730714) by [Andreas Glad](https://twitter.com/partikelvfx).

# Impact

Now, I was hooked and wanted to know if other water effects make use of geometries as well. For example, when this friendly AT-AT has a little accident and falls, we can see some nice water splashes.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/impact_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

But in this case: **no meshes**!

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/impact_01_wireframe.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

It’s standard particles using a flip book texture (and again nice refraction in the shader):

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/impact_textures_01-1024x511.png)](https://simonschreibt.de/wp-content/uploads/2023/05/impact_textures_01.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

Since I mentioned **refraction** twice, here is a little example of how this flip book looks with and without refraction:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/refraction_01.mp4)

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/refraction_01_material-1024x446.png)](https://simonschreibt.de/wp-content/uploads/2023/05/refraction_01_material.png)

*Refraction Material based on Scene Color*

</div>

It’s very interesting, that small effects like the jump gets these complex meshes, while a huge splash like the AT-AT impact “just” gets standard particles. My guess: It’s about scale. Maybe they decided, that meshes for small-scale splashes are OK but creating geometries for huge splashes (with a lot of detail and drops) would require too much geometry?

# Drops

At this point, I couldn’t tell anymore what’s a particle and what’s a mesh. Are the falling drops or the impact splashes meshes or textures?

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/drop_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Both are standard particles, where the splash is using the same flip book texture as the AT-AT [impact](#impact), and the drops are using this one:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/drop_textures_01-1024x509.png)](https://simonschreibt.de/wp-content/uploads/2023/05/drop_textures_01.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

# Bubbles

For the bubbles when diving, I was sure it would be geometric spheres distorted via vertex shader!

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/bubbles_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

But I was wrong:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/bubbles_wireframe_01.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Here are the two normal maps which are used for the bubbles: One for the bubble itself and another one to distort the bubble for the classic wobbly look:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/bubbles_textures_01.png)](https://simonschreibt.de/wp-content/uploads/2023/05/bubbles_textures_01.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

The bubble texture has enough space left, right, up and down to be distorted without visible seams!

# Waterfalls

There are some nice waterfalls in the game as well, and I **love** to look at geometries and textures from such cascades.

## Waterfall \#1 – Classic-Shmassic

Let’s start with this simple, splashy stream of water.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_04.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

To make it short: It’s all particles using the textures we’ve seen before (the flip book from the [impact](#impact) and the sprite sheet used by the [drops](#drops)).

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_04_wireframe.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

## Waterfall \#2 – Crossed-Shmossed

At first, I thought we see some classic particles falling down like in the example above.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_02-2.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

But, I was wrong (again). It’s a same mesh and a nice distortion shader runs these textures along it:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_02_wireframe-1.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Note, that it’s a **crossed** plane. This extra geometry makes sure that the cascade also looks nice, even when seen from the **side**.

## Waterfall \#3 – Double-Shmouble

The next waterfall looks similar to the one above **but**…

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_03-2.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

… it’s not just one mesh but **two** on top of each other:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_03_wireframe_02.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

Note, how distorted the meshes look in the video above where the wireframes are revealed, while the mesh looks **not** deformed in the video below. This is because a vertex shader is deforming the vertices to add some nice wavy motion.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_03_wireframe_01-1.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

The shader running on the left mesh uses the textures on the left and the shader running on the right mesh uses the textures on the right.

## Waterfall \#4 – Opaque-Shmopaque

These big scale waterfalls are special: A shader mixes several textures and moves them along a static **opaque** geometry:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01-3.mp4)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

I’m not sure if **all** of these textures are actually used, but that’s what my analyzer showed me:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe-1024x853.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

Now, there’s **another layer** of waterfalls on top! But this time they use a **translucent** material. We know the mesh already from the [Double-Shmouble](#double):

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe_02-1024x396.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe_02.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

And if you asked yourself, how the nice water vapor is added to the level: It’s “just” big planes (which add a very nice depth to the image):

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe_03-1024x396.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_wireframe_03.png)

*Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)*

</div>

That’s it! I hope you’re as fascinated about water effects and their meshes and textures as I am! If you want to know more about the creation of textures for VFX (e.g. water splashes), continue reading here:

<div>

[](https://simonschreibt.de/gat/how-not-to-create-textures-for-vfx/)

<div>

072

</div>

<div>

GDC/ADDON 2022

</div>

<div>

How (not) to create Textures for VFX

</div>

</div>

Have a very nice day! ♥\
Simon

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Death Stranding](https://de.wikipedia.org/wiki/Death_Stranding) was free in the Epic Store and I wanted to look at their waterfalls for some time anyway, what a nice opportunity! Here are they in their full beauty:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01-4.mp4)

*Source: [Death Stranding](https://de.wikipedia.org/wiki/Death_Stranding)*

The first surprise: Only **one texture** is used! At first, I thought: *“Wait…only a normal map and nothing else?!”* but then I realized, that they put a nice water structure into the Alpha Channel of this texture!

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_texture.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_texture.png)

*Source: [Death Stranding](https://de.wikipedia.org/wiki/Death_Stranding)*

</div>

If you need photos with a similar look, check [these amazing photos on textures.com](https://www.textures.com/download/WaterPlain0036/103463)!

The main mask is coming from the mesh itself in form of **vertex colors**. They use the 3 channels for different masks, but I’m not sure what G and B is used for:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_mesh-1024x512.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_mesh.png)

*Source: [Death Stranding](https://de.wikipedia.org/wiki/Death_Stranding)*

</div>

I tried to re-create the waterfall material in Unreal. I’m not sure if I got it right, but I think the main thing is to use the vertex color and add the water mask (from the alpha channel) on top. Here is my material, but like I said: It’s just my guess!

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_material-1-1024x802.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_material-1.png)

*Click to resize*

</div>

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_unreal.mp4)

Here you can see me trying to get the alpha and albedo right by comparing the unlit versions:

[![](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_unlit-1024x530.png)](https://simonschreibt.de/wp-content/uploads/2023/05/waterfall_01_unlit.png)

If you have any idea how to improve the result, or maybe you’ve even some inside-knowledge: Let me know! :)
