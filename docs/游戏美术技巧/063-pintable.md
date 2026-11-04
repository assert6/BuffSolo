# The Joy of VFX \&#8211; Pintable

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

[![](https://data.simonschreibt.de/gat063/thumbnail_youtube_01_forward.png)](https://youtu.be/Ld_peIKWE3A)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

“The Joy of VFX” is thought as a happy place where several VFX artists come together and try to mimic awesome effects seen for example in movies. The goal is look at the different approaches and learn of their pros and cons.

The idea comes from [Zoltan](http://www.zoltane.com) and [Attila](https://twitter.com/ATTILAM) and these nice guys proposed to put it on my blog since it’s similar to what I do. We hope you like it. Further “Joys” might be published on a separate blog.

The Pin table

The first effect we try to interpret is the pin table from an X-Men Movie:

<div>

[Video](https://data.simonschreibt.de/gat063/pintable_example_01.webm)

\
Source: [X-Men(2000) Pin table](https://www.youtube.com/watch?v=AP4TofuJQ1o)

</div>

[Lee Griggs](http://www.leegriggs.com/335056/3779154/home/xgen-rendered-with-arnold-for-maya) renders were as well a great inspiration:

<div>

![](https://data.simonschreibt.de/gat063/pintable_example_02.png)

Source: [Lee Griggs](http://www.leegriggs.com/335056/3779154/home/xgen-rendered-with-arnold-for-maya)

</div>

Since we all used the same basic principle, here’s a short description about the **basic concept** and later every single approach is explained in detail.

![](https://data.simonschreibt.de/gat063/headline_basicConcept.png)

I didn’t have a good idea where to start so Zoltan stated that the basic idea is to take a cube and make it move via vertex shader. In this example a simple up-down-movement (sine curve) is applied to the vertices (via vertex shader, **not** via object animation):

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01.webm)

</div>

<div class="section">

That’s a good start but we don’t want the **whole** cube to move – only the **top** should be animated. This can be achieved by setting the **vertex color** of the bottom-vertices to black and the top-vertices to white. The shader multiplies the vertex color with the values for the up-down-movement and since a black color value is zero this nullifies the vertex-movement:

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01_vertexColor.webm)

</div>

</div>

For the example above you can see the vertex color visualized directly on the cube for better understanding.

<div class="section">

To have more control about the movement we can use a height-map instead of a sine wave.

![](https://data.simonschreibt.de/gat063/baseCube_02_texture.png)

The brighter the pixels, the more it moves the vertices of the cube upwards. The cube has its UVs mapped from top so that the height-map is basically projected onto the cube from above. When we move the texture **along** the cube (UV animation) the vertices start moving:

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01_heightmap.webm)

</div>

</div>

Vertex color and height-map are visualized as diffuse color so that you can see the relationship between brightness and upward-movement.

But we want to make sure that all vertices of the cube move about the same amount to have a straight “roof”. To achieve this we have to map all the vertices to the **same UV coordinate**. This will make sure that all vertices receive the same height-information:

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01_heightmap_uvsAt0.webm)

</div>

This looks well, right? Now we can create more of these cubes (I did this in 3Ds Max) and combine them into a single mesh. But without changing the UVs (which are still all on the exact same spot) all of our happy cubes will move in the same manner:

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01_multiple_01.webm)

</div>

By distributing the UVs like in the example below you achieve that every cube samples a different position of the height-map:

![](https://data.simonschreibt.de/gat063/baseCube_06_UVs.png)

<div class="section">

This results in a very nice equalizer-like 3D model which serves as a great base for the pin table effect:

<div>

[Video](https://data.simonschreibt.de/gat063/baseCube_01_multiple_02.webm)

</div>

</div>

![](https://data.simonschreibt.de/gat063/headline_simon.png)

My approach is pretty much the same like what was explained above but I used a different geometry.

![](https://data.simonschreibt.de/gat063/headline_small_geometry.png)

Instead of a cube I used a pyramid where only the central vertex is moved up and down.

<div>

[Video](https://data.simonschreibt.de/gat063/s_geometry_01_anim.webm)

</div>

This is how my happy spikes look like. I tried to mimic the Liberty Island (like seen in the X-Men Movie).

<div>

[Video](https://data.simonschreibt.de/gat063/s_result_01.webm)

</div>

I stumbled over an interesting problem. Using a 3D software I’m used to that the face-normals get updated when I change the **orientation** of a surface. This is **not** the case when a vertex shader changes something on your mesh! The normals don’t care and you have to manually re-calculate the normals. Here’s an example:

<div>

[Video](https://data.simonschreibt.de/gat063/s_normals_01_regenerate.webm)

</div>

If you don’t update the normals you get incorrect shading like in the example below:

![](https://data.simonschreibt.de/gat063/s_normals_02_regenerate.png)

Here’s how it works in Unreal. Pretty simple. :)

![](https://data.simonschreibt.de/gat063/s_normals_01_graph.png)

But how does it work?! What kind of magic creates a fresh pixel-normal out of nothing?

The secret is: comparison. You take the position of the pixel you want the normal for and look at its **neighbor-pixel** how different their position is in the 3D space. Luckily the graphic card always handles 4 pixels (2×2) at the same time so comparing neighbors is very effective.\
Below is a visualization how this works when you create a normal-map out of a height-map (instead of the world-position like in my Unreal-Shader). You use the difference between the neighbor-pixels to create two vectors. Now you can can calculate a new vector which stands 90° on the two others: voilà! We’ve just calculated the pixel-normal!

<div>

[Video](https://data.simonschreibt.de/gat063/s_normals_01_derivative.webm)

</div>

My solution creates many thin triangles which is kind of a worst-case. You get many ugly edges (if there’s no anti-aliasing) and GPUs don’t like thing triangles which I described here in my [Render Hell Article](https://simonschreibt.de/gat/renderhell-book3/#update2-newproblems).

Now it’s Zoltan’s turn!

![](https://data.simonschreibt.de/gat063/headline_zoltan.png)

Zoltan’s [current Unreal Engine 4 project](http://www.zoltane.com/pages/unreal/drone-alone/) is a game set in a retro futuristic 80’s house where he puts the pin table in the garden. It is meant to display different things from a fake pond through a chess board to a hedge maze mini-game.

Before we dive into details, this is the final result:

<div>

[Video](https://data.simonschreibt.de/gat063/z_result_01.webm)

</div>

Now let’s talk about how it was made.

![](https://data.simonschreibt.de/gat063/headline_small_geometry.png)

In comparison to the basic approach (explained above) Zoltan wanted to use **6-sided columns** as pins instead of cubes.

He started by creating a plane made up of hexagons in [the Foundry’s Modo](https://www.thefoundry.co.uk/products/modo/). He ended up with ~89K polygons for ~15K hexagons, arranged as a disc. Each hexagon consists of 6 equilateral triangles to keep the structure nice and symmetric after tessellation (more about this will be explained later):

![](https://data.simonschreibt.de/gat063/z_hexagonPlane_01.png)

The mesh has **two** UV sets. The first one is planar projected covering the entire mesh but has each hexagon shrunk down into a single point:

![](https://data.simonschreibt.de/gat063/z_uv1_01.png)

This makes sure that each hexagon gets a single, uniform texture coordinate, producing a nice mosaic effect:

![](https://data.simonschreibt.de/gat063/z_hexagonPlane_uv1_01.png)

The 2nd UV set has the hexagons undistorted and on top of each other in the middle of the UV space:

![](https://data.simonschreibt.de/gat063/z_uv2_01.png)

**Problem**: All hexagons are one mesh and connected to each other so they **can’t** move up and down individually yet. While [Simon’s cubes](#simonResult) where separated from the beginning Zoltan uses a slightly different way to solve this: With **tessellation**.

![](https://data.simonschreibt.de/gat063/headline_small_tesselation.png)

He tessellates the hexagons to create a gap between the cells. The big advantage is that all the new polygons are created on the fly on the graphic card which reduces storage on the disk and transport-cost from disk to graphic card when my model is loaded.

![](https://data.simonschreibt.de/gat063/z_tesselation_01.png)

**Important**: Note that the tessellation-algorithm is kind of special. It’s more comparable with beveling/chamfering the edges (**left**) instead of just dividing the polygons in its half (**right**).

<div>

[Video](https://data.simonschreibt.de/gat063/z_tesselation_01_anim.webm)

</div>

The original outlines of each cell should not be displaced at all, only the newly created inset supposed to rise. We’ll do this with a mask which is explained below.

Raising the inset means that the columns do not have perfectly vertical sides:

<div>

[Video](https://data.simonschreibt.de/gat063/z_tesselation_02_anim.webm)

</div>

But since they’re pushed a lot the walls are **close enough** to vertical so this trick is not apparent.

![](https://data.simonschreibt.de/gat063/headline_small_masking.png)

Now we’ve to tell the engine that **only** the **inset areas** are allowed to be moved. Instead of applying vertex color like in the [basic approach](#basicVertexColor) he creates and uses a gray scale mask for that. This mask will be created by the shader – **not** by hand!

Below is the goal. The mask tells some edges to stay and allows others to move:

<div>

[Video](https://data.simonschreibt.de/gat063/z_gradient_03_wireframe.webm)

</div>

First we need a hexagonal gradient as a base:

![](https://data.simonschreibt.de/gat063/z_gradient_01.png)

Looks complicated at first to create something like this in real-time but it’s easier if you make in 3 steps:

(For Unreal users: He used three instances of a material function which produces the following figure from an input UV and a rotation angle):

<div>

[Video](https://data.simonschreibt.de/gat063/z_gradient_01_anim.webm)

</div>

If you want to know how exactly this works, here’s the Unreal shader network (click to see in full size):

[![](https://data.simonschreibt.de/gat063/z_gradient_01_graph.png)](https://data.simonschreibt.de/gat063/z_gradient_01_graph.png)

Unfortunately the gradient is full of gray values where we want to have more or less a black/white mask. To fix this we can adjust the levels like shown here:

<div>

[Video](https://data.simonschreibt.de/gat063/z_gradient_03_anim.webm)

</div>

Perfect! This is how our result looks like:

![](https://data.simonschreibt.de/gat063/z_gradient_03.png)

And here again the zoomed version where you can see which edges are masked out:

<div>

[Video](https://data.simonschreibt.de/gat063/z_gradient_03_wireframe.webm)

</div>

Finally we can push the columns upward properly! But for doing that something or someone has to tell them how much to raise. The basic approach used [hand-made textures](#basicHeightMap) but here it gets a bit more advanced.

![](https://data.simonschreibt.de/gat063/headline_small_input.png)

We must input some information into the pin table. Therefore this small scene is **hidden** in the level:

![](https://data.simonschreibt.de/gat063/z_sceneCapture_01.png)

Zoltan captures this scene from above (like a camera but in Unreal this is called “scene capture 2D”) and store the results into two textures (scene capture target), one for color and one for height. The pin table will use this data later.

These are the captured textures for the maze. To show for example the pond, the “camera” can be moved 1m to the right:

![](https://data.simonschreibt.de/gat063/z_sceneCapture_02.png)

<div class="section">

**Small hack**: Unreal lacks **orthogonal** render-to-texture cameras so he had to put the scene capture actors roughly 100m from the target surfaces and set the field of view to 1 degree to decrease the perspective distortion.\

</div>

Instead of accessing the depth buffer of the captured scene and use this as displacement data for the pin table, he uses the world position of the pixels as height information. In addition the geometries can have gray scale textures applied which are also interpreted which is a huge plus in comparison with a standard depth buffer which doesn’t care about textures at all.

Here you can see the resulting height-information (in this example **not** seen from the top for better visualization):

![](https://data.simonschreibt.de/gat063/z_sceneCapture_03.png)

<div class="section">

![](https://data.simonschreibt.de/gat063/headline_small_normals.png)

Like in my spiky-example, Zoltan had to re-generate the normals for the newly deformed geometry but used a different approach. Here you can see how it would look if you **don’t** do anything:

![](https://data.simonschreibt.de/gat063/z_columns_01_normals.png)

He applied new normal vectors pointing into the direction of the faces. For better visualization here you can see the vectors represented with colors:

![](https://data.simonschreibt.de/gat063/z_normals_01.png)

This was done in similar fashion like we created the hexagonal gray scale mask. Triangle after triangle was taken and hardwired world normals assigned to each of them. [Here](https://data.simonschreibt.de/gat063/z_normals_01_graph.png) you can see how he assigns the values.

For those who wonder about the colors: vector coordinates like for example **\[1,0,0\]** (XYZ, vector points to the right) can be interpreted as RGB values. If you translate the max. vector value (1) to a max. color value (255) you’ll end up with colors like shown in the picture. For example \[255,0,0\] (vector pointing right) or \[0,255,0\] (vector pointing down).

<div>

[Video](https://data.simonschreibt.de/gat063/z_normal_01_anim.webm)

</div>

**Note**: If you want a vector pointing to the left or up you have to use negative values like **\[-1,0,0\]** and since we can’t represent negative colors you’ll end up with black.

The problem is that the new generated normals cover the whole area making it look like a six-sided pyramid:

![](https://data.simonschreibt.de/gat063/z_normals_02.png)

We need to apply upward facing normals to the “roof” of the column. We can do this by using our hexagonal gradient from before …

![](https://data.simonschreibt.de/gat063/z_gradient_03.png)

… but with slightly modified values to make the black areas wider. This masks out the sides of our inset area and makes it possible to assign an upward pointing vector to the top of the column:

<div>

[Video](https://data.simonschreibt.de/gat063/z_bevel_01_anim.webm)

</div>

The top is colored in blue because a vector of \[0,0,1\] correlates with \[0,0,255\].

Like already mentioned you can adjust the values of the mask to make it narrower or wider. If you let it overlap into the top of the column (see the wireframe) …

<div>

[Video](https://data.simonschreibt.de/gat063/z_bevel_02_wireframe.webm)

</div>

… then you even get a nicely beveled edge like if you would have baked a normal map for this low-poly column. Here an example with different mask widths:

![](https://data.simonschreibt.de/gat063/z_bevel_02.png)

![](https://data.simonschreibt.de/gat063/z_bevel_01.png)

That’s it! We hope you liked this approach as well.

![](https://data.simonschreibt.de/gat063/z_columns_01.png)\

</div>

But last but not least: Let’s talk about what didn’t go perfectly well.

![](https://data.simonschreibt.de/gat063/headline_small_problems.png)

This solution has the downside that pre-calculated normals won’t adapt to actor rotation so if the mesh doesn’t have default orientation then the lighting is broken.

Proper lighting introduces the problem of aliasing: the mesh now has many tall, thin polygons with great differences in illumination which look really bad when the object is some distance away:

<div>

[Video](https://data.simonschreibt.de/gat063/z_artefacts_01.webm)

</div>

Temporal anti-aliasing helps but the mesh still looks very noisy. To work around that Zoltan set the diffuse color of the material to 0.02 and added the color as **emissive**. This decreased the effect of the lighting and limited the possible differences in brightness between the sides of each column. So while the moire effect is still there the temporal anti-aliasing has a much better chance of eliminating the artifacts because the pixels don’t vary that wildly anymore.

He chose this workaround because it also worked both artistically and from a narrative perspective. He made it look like there are colored LEDs in each tube and the light scatters in the translucent plastic. That added detail and some idea how the thing was constructed in the game’s world.

![](https://data.simonschreibt.de/gat063/z_columns_01.png)

And now let’s look at Attila’s way of the pin table!

![](https://data.simonschreibt.de/gat063/headline_attila.png)

Attila used Unity and a mix of C# and some shaders. But before diving into the details, here is what he got out of his machine (a longer video waits at the end of the article):

<div>

[Video](https://data.simonschreibt.de/gat063/a_result_01.webm)

</div>

Be…auti….ful! Isn’t it? Here’s Another experiment where he played around with creating something with more atmosphere:

<div>

[Video](https://data.simonschreibt.de/gat063/a_pinOcean.webm)

</div>

But how is all this possible? Let’s have a look:

![](https://data.simonschreibt.de/gat063/headline_small_input.png)

Like Zoltan, Attila uses a camera to capture a **hidden** 3D Scene and uses the captured data as input for his pin table. And since Unity has a camera system which offers **orthogonal** cameras (unlike Unreal) he didn’t have to use a “hacky” solution like Zoltan described [above](#z_orthogonalHack).

This is the first GIF he created. Notice that the cube-displacement is controlled by the **specularity** of the spheres (and not \[yet\] the captured height-information):

![](https://data.simonschreibt.de/gat063/a_pins.gif)

The pin board rig can be thought of as a volume in space that the user can setup and move around. A pair of ortho cameras render the height and color maps of what’s happening inside, according to objects within the volume. This information is used by the pin table shader to displace/colorize a custom mesh. The resolution of that mesh can be specified as well as height-dependent gradients to further color the pins.

<div>

[Video](https://data.simonschreibt.de/gat063/a_behindTheScenes_small.webm)

\
Source: [Big Version](https://data.simonschreibt.de/gat063/a_behindTheScenes.mp4)

</div>

The “vfx” letters show off the separation between the height/color info. The gray letters can **only** be seen by the height camera so they contribute to displacement only (brightness = height), the yellow ones are for the color camera. He dragged the 2 objects apart for clarity, but usually they would overlap.

<div>

[Video](https://data.simonschreibt.de/gat063/a_behindTheScenes_vfx.webm)

\
Source: [Big Version](https://data.simonschreibt.de/gat063/a_behindTheScenes.mp4)

</div>

It’s the same for the red bunny, where the red color version and the one with a depth shader on it overlap and look weird in the editor.

The green cube is on a **separate** object layer, not seen by either of the height or color cameras.

Then it even got **interactive**! Here you can see an early version where the mouse cursor defines where cubes are pushed upwards:

<div>

[Video](https://data.simonschreibt.de/gat063/a_interactive_01.webm)

</div>

A music video as provider for height data? Because he can! (video without music to avoid copyright problems. also it’s shown in 2x speed):

<div>

[Video](https://data.simonschreibt.de/gat063/a_musicData.webm)

\
Source: [Open full-size video](https://dl.dropboxusercontent.com/u/8889/MeshMashVid2.mp4)

</div>

Height & Color Map Generation

To generate the necessary data he used one camera per map. Each camera is set to be in ortho mode and the view is set to cover the whole pin board volume. Attila fell in love with the flexibility of Unity’s camera system. Each camera can be limited to only render objects in specific layers, so objects that meant to only show up in the board can happily coexist with the rest of the scene. It’s also possible to use any post process effects or other tricks on the cameras (see [section “Peakblur Shader”](#z_peakblur)).

![](https://data.simonschreibt.de/gat063/headline_small_geometry.png)

Really interesting: I used a hand-made mesh, Zoltan modified his hand-made mesh via shader (tessellation) and Attila goes the way of creating the whole mesh **by code**!

At its core each pin is basically a unit size cube, optionally without the bottom face. He stores position data in vertex colors (used as a multiplier for the displacement like explained in the [basic approach](#basicVertexColor)), and UVs (so each vertex in the board knows where to sample the height/color maps).

**Hacky-Hack**: Because Unity uses 16 bit vertex indexing he can only generates a **chunk** of the whole board as one mesh. Every frame he renders that same chunk many times, with the UVs offset to cover the whole X\*Y sized board (resolution is rounded up to the nearest chunk size.)

![](https://data.simonschreibt.de/gat063/headline_small_code.png)

Besides of the procedural mesh generation the C# code takes care of frame by frame updates and has some editor-specific features, like drawing a 3D gizmo representing the volume of the board for easier editing. A scene can contain multiple pin boards, and each can have its own camera setups.

[![](https://data.simonschreibt.de/gat063/a_PinInspector_preview.png)](https://data.simonschreibt.de/gat063/a_PinInspector.jpg)

![](https://data.simonschreibt.de/gat063/headline_small_shader.png)

PinBoard Shader

He started out creating the shader by hand, but (after Zoltan’s nagging) Attila ended up using ShaderForge for it in Unity, and it worked out fine. Beside the height/color maps the shader also has inputs for gradient textures, blending between them is managed in the C# code.

[![](https://data.simonschreibt.de/gat063/a_shaderforge.png)](https://data.simonschreibt.de/gat063/a_shaderforge.png)

“PeakBlur” Shader

He wanted to have a custom motion blur-like post process for the height camera that works similarly to VU meters: it peaks fast, but attenuates slowly. So he ended up creating a simple shader for it that uses an accumulation buffer for the blurring. (See at 0:15 in The Showcase video)

<div>

[Video](https://data.simonschreibt.de/gat063/a_peakblur.webm)

\
Source: [Big Version]()

</div>

Other Shaders

There are a few other shaders that help out: a depth shader for 3d models that are seen by the height camera, and various shaders mostly used for masking and transition effects. (See at the end of The Showcase video for example)

![](https://data.simonschreibt.de/gat063/headline_small_showcase.png)

Attila’s showcase video consists of 3 parts. For each part he created a separate color gradient to set the mood. He flicked between parts using keyboard shortcuts.

1.  A particle system follows the mouse around and displaces the pins in its wake
2.  A red Standford bunny appears ominously, and leaves a **gray** trail behind. The trail is result of the custom peak blur shader he created for the height camera specifically
3.  Some layered noise textures travel along the board creating some interesting patterns for the height camera

<div>

[Video](https://data.simonschreibt.de/gat063/a_showcase_small.webm)

Source: [Big Version](https://data.simonschreibt.de/gat063/a_showcase.mp4)

</div>

![](https://data.simonschreibt.de/gat063/headline_small_demo.png)

He also made some [Unity WebGL exports](https://dl.dropboxusercontent.com/u/8889/MeshMashColor/index.html). It shows really nicely what the camera “sees” and writes into textures targets (top left) which then gets translated into height-information (the green/red rings are create by the interactive mouse cursor):

<div>

[Video](https://data.simonschreibt.de/gat063/a_interactive_02.webm)

\
Source: [Attila’s Unity WebGL Export](https://dl.dropboxusercontent.com/u/8889/MeshMashColor/index.html)

</div>

![](https://data.simonschreibt.de/gat063/headline_end.png)

That’s all! We really hope you liked the different approaches with all there differences. In any case, please tell us what you think about this small project and if you would like to see more of it.

Have a nice day!
