# Handmade Normal Maps

If a 3D artist would play a [memory game](https://www.google.de/search?q=memory+game&tbm=isch&tbo=u&source=univ&sa=X&ei=9KuLUuKlDMnJsgbtoYGQCw&ved=0CF0QsAQ&biw=661&bih=777) and he would uncover a card representing a **normal map** and another one showing a **high poly** model he would state that this is the perfect pair. It’s just totally common that normal maps get created out of a 3D mesh (or sometimes the [NVidia Photoshop Plugin](https://developer.nvidia.com/nvidia-texture-tools-adobe-photoshop)). Except from some exceptions it’s not the best idea to manually paint in a normal map since every pixel is a tiny light vector and it’s hard to imagine how the resulting shading will look like.

But sometimes people don’t think too much about issues or problems and just do it. And sometimes the result is just stunning. In my eyes, [this tool-project](http://spritelamp.com/) is a great example:

<div>

![](https://data.simonschreibt.de/gat045/blog_spritelamp_example.gif)

Source: [Sprite Lamp](http://spritelamp.com/)

</div>

As you might know, a normal map stores one light vector per pixel and uses the R, B and G channel to store the X, Y and Z values of the vector. [Sprite Lamp](http://spritelamp.com/) enables you, to paint the channels of the normal map separately and (more important) see the results quickly.

<div>

![](https://data.simonschreibt.de/gat045/blog_spritelamp_example02.jpg)

Source: [Sprite Lamp](http://spritelamp.com/)

</div>

Imagine you would have to model a highpoly-retro-character like that to generate the normal map out of 3D data… If you’re interested in this tool, feel free to checkout its [Kickstarter page](http://www.kickstarter.com/projects/finnmorgan/sprite-lamp-dynamic-lighting-for-2d-art).

Thanks to [Anna](https://twitter.com/iirelu) for bringing us another example for normal mapped pixel art on environments:

<div>

[![](https://data.simonschreibt.de/gat045/blog_chroma_example.png)](https://data.simonschreibt.de/gat045/blog_chroma_example.png)

Source: [Chroma](http://iamclaw.com/?page_id=15)

</div>

By the way, this whole thing reminds me of a very interesting tutorial of [how to create a normal map from the real world with a camera](http://www.zarria.net/nrmphoto/nrmphoto.html). This is pretty much the same idea of creating the different channels by hand (but using a camera instead of painting them):

<div>

![](https://data.simonschreibt.de/gat045/blog_tutorial_example.jpg)

Source: [Tutorial by Ryan Clark](http://zarria.net/nrmphoto/nrmphoto.html)

</div>

These examples showed me once more: Sometimes you need to think out of the box, stop worrying and just try it out.
