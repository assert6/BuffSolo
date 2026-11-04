# Assassins Creed 3 \&#8211; Windows

This trick was mentioned by [Falk](http://www.fa-so.de/). He said, I have to check out the windows in Assassins Creed 3. So i asked around in the company and luckily Matthias, a great programmer & colleague at Egosoft, had the game as a PC version and even better, he already finished the game, which lets you achieve some cheats like “Always Night” or “Always Snow”. So we could easily capture the game at night, which is better for looking at the windows.

Let’s have a look. As you can see, it looks like there is a slightly lit room behind the window. I think if you look at it from near distance, the effect isn’t that strong anymore, but of course sufficient. This leads me to assumption, that there’s no real room behind the window.

<div>

![](https://data.simonschreibt.de/gat012/windows_01.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

<div>

![](https://data.simonschreibt.de/gat012/windows_02.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

Another colleague ([Alex](http://www.abalakin.de/)) of me suggested, it could be a cubemap with some parallax stuff in it. So at first i tested a standard cubemap with the Xoliul shader. Ok, it’s pretty clear that this doesn’t look like the cool parallax movement in AC3. I think it’s too fast.\
![](https://data.simonschreibt.de/gat012/cubemap_test01.gif)Then i asked [Neox](http://www.polyphobia.de/). As expected he dropped a hint immediately. He mentioned it could be [Interior Mapping](http://www.proun-game.com/Oogst3D/index.php?file=CODING/InteriorMapping/InteriorMapping.txt) or some cubemap parallax stuff. In fact, it’s not the Interior Mapping but i recommend reading the paper. It’s written in a way artists can understand and it’s very interesting!\
Also I found this [article](http://seblagarde.wordpress.com/2012/09/29/image-based-lighting-approaches-and-parallax-corrected-cubemap/) about Image Based Lighting which seems to fit at least a bit.

<div>

[![](https://data.simonschreibt.de/gat012/thumbnail_youtube_01_forward.png)](https://youtu.be/Bvar6X0dUGs)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

More important could be this [thread](http://forums.epicgames.com/threads/663154-Faking-depth-inside-a-material-%28inside-a-window-effect%29). It’s exactly about our issue and during [SynaGl0w](http://forums.epicgames.com/members/1327491-SynaGl0w) referred to a BumpOffset (which can be seen in UDK Material LT_Floors.BSP.Materials.M_LT_Floors_BSP_Grate_Pipe) the user [Kedhrin](http://forums.epicgames.com/members/1297044-Kedhrin) wrote a small [tutorial](http://forums.epicgames.com/threads/663154-Faking-depth-inside-a-material-%28inside-a-window-effect%29?p=26115029&viewfull=1#post26115029) about it.

I definitely had to ask [Marcel](http://www.marcelschaika.com/) also about his opinion. And i think we all got to a conclusion:

It seems that they use a standard cubemap but changed the “speed” of the moving plane to a slower amount, so it looks like the reflexion plane is behind the window. In my example (see above) the reflexion plane was moving too fast which looks like the reflexion is actually in front of the window glass.

**The second day**

I got some great feedback and also a good question. [Matty6666](http://www.polycount.com/forum/member.php?u=60136) asked how the windows look at day time. Because at night you see warm lit room interiors. I had no idea. So i asked my colleague Matthias again and he was so kind to boot the game up again.

“These foxes!” (In Germany we say that to smart people. “Du bist ein Fuchs!” == “You are a fox!”) At first i thought they do standard cubemapping at day time and to the “funky” cubemapping only at night time.

<div>

![](https://data.simonschreibt.de/gat012/windows_day01.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

But then i saw, that they’re even foxier (superlative of being a fox). The use both: standard cubemapping *and* funky cubemapping at once. But of course, they change the texture. At day time you have colder colors inside. How awesome is that? When the outer light is warm, the inner light is cold. When the outer light is cold, the inner light is warm. This is art how i like it!

<div>

![](https://data.simonschreibt.de/gat012/windows_day02.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

<div>

![](https://data.simonschreibt.de/gat012/windows_day02_02.gif)

Source: [Assassins Creed 3](http://assassinscreed.ubi.com/ac3/en-us/index.aspx)

</div>

Hm darn! It’s not really well visible in the GIF files. So trust me: you can see a fast moving cubemap and a slow moving “interior” cubemap…

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

Smith mentioned a video were this kind of shader is shown in the Unreal Engine. Thank you! Here i the video:

<div>

[![](https://data.simonschreibt.de/gat012/thumbnail_youtube_02_forward.png)](https://youtu.be/GrQT_x3ZDs0)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Rizu from [\#unrealengine-IRC](http://webchat.freenode.net/?channels=%23unrealengine) mentioned that someone tried around with [interior mapping in the Unreal Engine](https://forums.unrealengine.com/showthread.php?7444-Watch-Dogs-style-Interior-Mapping-material)!

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 3

</div>

<div>

SCS, makers of American Truck Simulator, made [a long post about their interior mapping](https://blog.scssoft.com/2025/02/under-hood-parallax-interiors.html)! They made a ton of research and even a new tool so that the artists can easily define the UVs for all those windows.

<div>

[![](https://data.simonschreibt.de/gat012/update3/preview.gif)](https://youtu.be/GrQT_x3ZDs0)

Under the Hood: Parallax Interiors
