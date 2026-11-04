# Dungeon Keeper 2 \&#8211; Walls

Deep in the dungeons of my brain was something waiting to come out. The last impulse to bring it into the daylight was given to me through Dr. [Fj](http://florianjonas.blogspot.de/). He mentioned the walls of [Dungeon Keeper 2](https://en.wikipedia.org/wiki/Dungeon_Keeper_2) and made me think and write about it.

**S t r u c t u r e**

<div>

![](https://data.simonschreibt.de/gat037/blog_structure01.gif)

</div>

<div>

![](https://data.simonschreibt.de/gat037/blog_structure02.gif)

</div>

Let’s start easy: The game makes you build and underground empire and for that you have to “cut” the ground earth on a cube basis (like [Minecraft](https://minecraft.net/)).\
I wondered if these cube geometries are already existing (standing side by side) or if the whole ground geometry is one big block and modified in real time. The answer can be seen if you activate a wireframe\
mode:\
There are no cubes standing side by side! It’s “solid mass” where the needed intersections are cut into. You can also notice how the whole polygon topology changes at the cut area

**S i l h o u e t t e**

<div>

![](https://data.simonschreibt.de/gat037/blog_silhouette01.gif)

</div>

One point which fascinated me since i saw the game the first time is shown here. The image consists of 3 frames: **1.** Screenshot **2.** Overpaint (silhouette following original form) and **3.** Overpaint (straighten to show how boring it *could* look).\
The overpainted wall structure shows some nice geometry variation. If you think about a wall, you may think that it should be straight. But wouldn’t this look a bit boring (at least for a comicish style)? I wondered how this is done, because the\
geometry/topology of the wall/ground changes – depending on the type of the wall and size of the room (more about this later).

It seems that there’s some kind of realtime transformation going on. Sure, the wall parts *could* be stored in several versions and stick together by code. But 2 clues lead me to a different suggestion.

1.  Most times i can’t see repeating patterns.
2.  A possibility to see the original geometry was given to me. This is the result:

<div>

![](https://data.simonschreibt.de/gat037/blog_silhouette04.jpg)

</div>

<div>

![](https://data.simonschreibt.de/gat037/blog_silhouette03.gif)

</div>

These are the original geometries of the “training room” walls. As you see, the meshes *aren’t* deformed. Just straight lines – except a small alcove (lower right) and a shield (low centered). This is you it looks in the game:\
I hope you can recognize the meshes and see, that *they’re* deformed (at least a bit). This leads me to the consideration that the artists had a “relaxed” job by *not* creating x variations of the same asset in different deformation states. Instead, the coders invested some brain power to add a consistent “noise modifier” (to speak in 3Ds max talk).

<div>

![](https://data.simonschreibt.de/gat037/blog_silhouette05.gif)

</div>

And this deformation not only moves the vertices *a bit*, instead the impact can be  pretty drastically like you can see if you let your workers dig a column of earth:\
\
**V a r i a n c e**

<div>

![](https://data.simonschreibt.de/gat037/blog_variance01.gif)

</div>

Besides the nice deformation, i really like how dynamic the different wall parts are placed. The different tiles are sorted depending on the size of the room. Here i built a training room for the goblins and you can see how the wall “react” to the placement of more and more training tiles:\
\
**D a m a g e**

<div>

![](https://data.simonschreibt.de/gat037/blog_damage01.gif)

</div>

Another nice detail: before walls are destroyed, they get different textures for the damage state:\
\
**E d g e**

<div>

![](https://data.simonschreibt.de/gat037/blog_bend01.gif)

</div>

Last but not least: I really like that they not only textured the wall but also the top of the wall! It’s nothing fancy but i like the sense of detail.\
\
**E n d**

You reached the end of the article. I thank you for reading and visiting my blog. I would be happy to hear your opinion about it!

If you wanna know, how to extract the meshes of DK2 or read some words of thank, just continue reading.

**T u t o r i a l (3Ds Max)**

It took me long time to find the tools and a workflow to extract the DK2 meshes and show them in 3Ds Max. Here’s the workflow:

1.  Install Dungeon Keeper 2 (e.g. [GoG Version](http://www.gog.com/gamecard/dungeon_keeper_2))
2.  Download DK2WADTOOL [here](https://simont.de/projects/simonschreibt_content/gat037/backup/) (original link is dead)
3.  Run the DK2WADTOOL and select a WAD file from your game directory e.g. …\DungeonKeeper2\data\Meshes.WAD
4.  Download the 010 Editor Trial [here](http://www.sweetscape.com/download/download_010editor.html)
5.  Download the necessary scripts [here](http://www.simont.de/downloads/dk2_010.rar) (Thx to [Hoenir](http://durchschuss.funpic.de/index.php?cat=games&site=dk2models)!!) and extract them RAR archive
6.  Start the 010 Editor
7.  Open one of the KMF mesh files from the …\DungeonKeeper2\data\Meshes directory (created by the DK2WADTOOL) via “File \> Open File”
8.  Open the template (Dungeon Keeper 2 KMF.bt) which you extracted from Hoenirs RAR archive via “Template \> Open Template”
9.  Run the Template via “Template \> Run Template” and select the opened template there
10. Open the template (Keeper 2 Vert Extrahierungsskript.1sc) which you extracted from Hoenirs RAR archive via “Script \> Open Scripts”
11. Run the Script via “Script \> Run Script” and select the script there
12. A new tab with a new file should be created which should look like the following. Copy the whole file content into the clipboard.fn create = (\
    temp = mesh numverts:9 numfaces:8\
    setVert temp 1 \[0.000000,0.500000,-1.000000\]\
    …
13. Open 3Ds Max
14. “Max Script \> New Script”
15. Paste the script code here
16. In the script window press “Tools \> Evaluate All”
17. Done! A new objects is generated which should show you the mesh. It’s pretty small – zoom in!

**T h ♥ n k s**

This took me longer than every other article and i needed more help than ever.  Without these great people it wouldn’t have been possible to collect all the   information. But the greatest thing of this project is to get in contact with other people and so i want to say thanks to:

**[FJ](http://florianjonas.blogspot.de/)** because he mentioned the issue and gave me the last impulse to start writing.

**Elshad** for finding out, that the that the DXRipper wireframe mode works even if it doesn’t show the usual interface.

**Tomasz Lis** for providing DK2 tools on a [website](http://keeper.lubie.org/index.php) and answering all my questions.

[**Trass3r**](https://keeperklan.com/members/182-Trass3r) for giving me hope. I found his code snippets which let me hope that there’s a solution.

**[Hoenir](http://durchschuss.funpic.de/index.php?cat=games&site=dk2models)** for being part of the decryption of the DK2 file format, answering all my  questions and most important: handing me out the template and script for the 010 editor. Without these it isn’t possible to have a look on the original meshes of the game.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[Trass3r](https://twitter.com/trass3r) has released updated [scripts to convert KMF to OBJ](https://gist.github.com/Trass3r/914222adb44941e8013d1aa77bc7deba)! Thank you so much! \<3

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

Another update brought to you by [trass3r](https://twitter.com/trass3r)! This time we get a full video showing every single draw call of a frame in Dungeon Keeper 2:

[Video](https://simonschreibt.de/wp-content/uploads/2013/06/Life-of-a-frame-in-Dungeon-Keeper-2.mp4)

*Source: [Life of a frame in Dungeon Keeper 2](https://youtu.be/ruhILDdHR_U)*
