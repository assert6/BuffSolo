# Pokémon \&#8211; Rapidash

This article was updated. Jump to [Update 1](#update1). [Update 2](#update2).

I’m not so much a Pokefan, but I saw this little burning pony and the VFX for the mane caught my attention in just a split second:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_final_01-2.mp4)

*Source: [Pokémon X/Y](https://www.models-resource.com/3ds/pokemonxy/)*

Just to underline why I think this is a fascinating effect: Often, especially when using classic approaches (and no modern things like e.g. volume ray marching), one has to decide between volume **OR** silhouette.

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/meme_volume_silhouette_01.jpg)](https://simonschreibt.de/wp-content/uploads/2023/05/meme_volume_silhouette_01.jpg)

</div>

Example: The sphere on the left offers a nice volume but boring silhouette. On the other hand, the crossed planes on the right have a complex silhouette, but even with an unlit material (so that light and shadow don’t reveal the secret) the texture itself gives immediately away, that it’s just mapped to planes.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_demo_volume_silhoutte_01.mp4)

So, how in the holy Poké Ball is it possible, that the mane of our flamy horsy has such a nice silhouette **AND** the fire texture scrolling on top appears volumetric and doesn’t reveal any crossed planes?

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_final_01-3.mp4)

*Source: [Pokémon X/Y](https://www.models-resource.com/3ds/pokemonxy/)*

The secret is, that they use **both** approaches in combination with each other! Here you can see how the mesh is structured. There is a big “volumetric” geometry (right) and **“inside”** there are crossed planes (left).

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_volume_silhoutte_01_blender.mp4)

*Source: [Pokémon X/Y](https://www.models-resource.com/3ds/pokemonxy/)*

Let’s start with the crossed planes. In fact, it’s not just crossed planes. We can see little “tear”-shaped volumes which are surrounded by poly stripes. The UVs of these stripes are carefully crafted so that a very simple texture can run along it.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/blender_silhoutte_01.mp4)

*Source: [Pokémon X/Y](https://www.models-resource.com/3ds/pokemonxy/)*

Here you can see an example how all the UVs look like. Also in this picture, the very small 64x32px texture running along the poly stripes:

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/blender_silhouette_01_uvs-1024x249.png)](https://simonschreibt.de/wp-content/uploads/2023/05/blender_silhouette_01_uvs.png)

*Source: [Pokémon X/Y](https://www.models-resource.com/3ds/pokemonxy/)*

</div>

And now the magic starts: This whole thing isn’t even visible! It’s just rendered into a so-called stencil buffer (which can be used like a Layer Mask in Photoshop to show only a certain region of a layer). Here you see the resulting stencil buffer in Unreal – like I said, it’s just a black/white mask:

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_demo_silhouette_stencil_01-1.mp4)

The next magical step: Take the volumetric geometry, apply the fire material (just a simple unlit material with a small scrolling noise texture) and – **important** – let this material only be visible where the stencil buffer is white. We just cut away all pixels outside the wonderful white area. Voilà!

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/seq_final_vs_stencil_01-1.mp4)

By the way, this is how the stencil buffer can be accessed in Unreal. If you want to know more about the setup of a stencil buffers, [check out this video](https://www.youtube.com/watch?v=pp5Z8_Tz0xU).

<div>

[![](https://simonschreibt.de/wp-content/uploads/2023/05/material_stencil_buffer.png)](https://simonschreibt.de/wp-content/uploads/2023/05/material_stencil_buffer.png)

</div>

And here you can see the original lava mare. The extra wiggle motion is done via bones and not by vertex shader.

[Video](https://simonschreibt.de/wp-content/uploads/2023/05/youtube_rapidash_01.mp4)

*Source: [CullinationMedia](https://youtu.be/qaiw7I-4Qsk)*

Thanks for reading up to here, I hope you liked the article. Let me know in the comments!

Have a super-duper day,\
Simon ♥

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Several people have asked me about the setup, so I decided to add some more details:

This is the material setup for the part, which writes the silhouette into the stencil buffer. It’s a **masked** material which **does not render into the main pass**, but it writes a **custom stencil value of 1**.

[![](https://simonschreibt.de/wp-content/uploads/2024/01/setup_material_silhouette_stencil-1024x566.png)](https://simonschreibt.de/wp-content/uploads/2024/01/setup_material_silhouette_stencil.png)

Next is the material which is applied to the volumetric geometry. This **reads from the stencil buffer** (the ceil pushed the stencil value of 1 to 255 to have a good black/white mask) and is **translucent**.

[![](https://simonschreibt.de/wp-content/uploads/2024/01/setup_material_volume-1024x692.png)](https://simonschreibt.de/wp-content/uploads/2024/01/setup_material_volume.png)

**An additional note**: The volume geometry is bigger than some parts of the horse (e.g. it overlaps the ears). To avoid having fire in front of those parts, I needed to render the body also into the stencil buffer with a value of 0 (black) to cut away the overlapping parts:

![](https://simont.de//projects/simonschreibt_content/gat079/update1/setup_body_to_stencil.gif)

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

[Amy Retzerau](https://bsky.app/profile/amyt3a.bsky.social) was inspired by this article and implemented the trick in WebGL. 💘 [Click here](https://bsky.app/profile/amyt3a.bsky.social/post/3lbufxkvnbc2k) for her Bluesky post and [here for the WebGL version](https://madeio.net/flame/)!

[Video](https://simonschreibt.de/wp-content/uploads/2024/11/bluesky_amyt3a.bsky_.social_3lbufxkvnbc2k.mp4)

*Source: [Amy Retzerau on Bluesky](https://bsky.app/profile/amyt3a.bsky.social/post/3lbufxkvnbc2k)*
