# Diablo 3 \&#8211; Trees

<div>

<div>

<div>

</div>

<div>

![](https://data.simonschreibt.de/assets/flag_ch.png)

</div>

<div>

[Chinese Version](http://qiankanglai.me/2016/04/10/diablo3-tree/) by [Kanglai Qian](http://qiankanglai.me)

</div>

<div>

</div>

</div>

<div>

<div>

</div>

<div>

![](https://data.simonschreibt.de/assets/flag_ru.png)

</div>

<div>

[Russian Version](http://habrahabr.ru/post/250261/) by [devcor](http://habrahabr.ru/users/devcor/)

</div>

<div>

</div>

</div>

</div>

Since i saw the Diablo 3 trees the first time on a screenshot, i noticed that there is something special. Their silhouettes were really detailed and i didn’t saw aliased edges during other objects HAD aliased ones.

<div>

![](https://data.simonschreibt.de/gat004/tree_zoom01.jpg)

Source: [Diablo 3](http://diablo3.com/)

</div>

I couldn’t believe it, when i saw how they did the trees. They painted them (alpha8) on slightly bent planes. That makes them only usable from one perspective, but therefore they look unbelievable detailed. And because of the fact, that camera rotation isn’t necessary in ARPGs, Blizzard shows that they’re masters in combining graphic and gameplay.

<div>

![](https://data.simonschreibt.de/gat004/diablo3.gif)

Source: [GDC The Art of Diablo 3](http://gdcvault.com/play/1015306/The-Art-of-Diablo)

</div>

Robert asked in the comments about more details and to be honest i never was satisfied with the resolution of the GIF you can see above. Thanks to [Roger](http://boerdijk.org/) and his great APP-\>OBJ converter (.APP is the filetype of Diablo3-models in the MPQ archives) i was able to create a version with better quality:

<div>

![](https://data.simonschreibt.de/gat004/tree_rotation.gif)

Source: [Diablo 3](http://diablo3.com/)

</div>

Robert mentioned, why it wouldn’t be possible to get the same result with “real” geometry and my answer would be: Of course it would be possible, but you would have to spend *a lot* more polygons to get the same great detailed silhouette. Here’s a single banch as example:

<div>

![](https://data.simonschreibt.de/gat004/branch_wireframe_01.gif)

Source: [Diablo 3](http://diablo3.com/)

</div>

They used two triangles for this beautiful branch instead of x-thousand for a “real” model. And by the way: never forget that even the biggest mega-super-highpoly-model is just rendered to a flat surface (the frame buffer or let’s say: your monitor). So if we don’t talk about [Occulus Rift](http://www.oculusvr.com/) (or other techniques which give a “real” 3D impression) and there’s no big change in the perspective (camera rotation, zooming, etc.) it might be enough to use 2D elements instead of going crazy with polygons. Just my personal opinion, correct me if I’m wrong. :)

By the way, if you’re interested here is the tree-texture (left: diffuse, right: alpha). It’s hard to look at them without getting jealous…they’re sooo beautiful! :,)

<div>

![](https://data.simonschreibt.de/gat004/tree_texture.jpg)

Source: [Diablo 3](http://diablo3.com/)

</div>

The question is, why not doing it more often like this? I think it’s because of the weight of this decision. Looking at computer graphics from an traditional art perspective isn’t easy all the time. Especially when you have people which only want awesome new tech features. “If we have a 3D engine, we have to be able to rotate the camera!”. If the person who screams like that is in a higher position than you are, your arguments that the camera rotation *isn’t* necessary (either for gameplay nor for art), can be overheard quickly.

Oh and i really recommend to watch the whole [presentation](http://gdcvault.com/play/1015306/The-Art-of-Diablo). To see how Blizzard approaches to the field of computer graphic is just awesome and very helpful when all people around you are just shouting for the next DX99 features to place them on the game package – ignoring what the game really needs.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Roger](http://boerdijk.org/) gifted us with a new [Diablo 3D Model converter](http://www.kalmiya.com/index.php/coding/diablo3)! Since Blizzard released [Reaper of Souls](http://eu.battle.net/d3/en/reaper-of-souls/) and changed the format of the .APP files (Diablo 3 models), the old converter tools weren’t working. Eventually you’ll need the vcredist_x86.exe (containing a msvcrt\*.dll) – you can download it [via Microsoft here](http://www.microsoft.com/en-us/download/details.aspx?id=40784) (i had to download the German version, be sure to set the correct language). Thx Roger!
