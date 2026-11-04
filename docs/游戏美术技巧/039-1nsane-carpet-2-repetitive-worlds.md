# 1nsane Carpet 2 \&#8211; Repetitive Worlds

Introduction

Forget history! The earth isn’t flat and neither it’s round! It is a **repeating** iteration of itself! … at least for todays topic: the repetitive worlds of [Magic Carpet 2](https://en.wikipedia.org/wiki/Magic_Carpet_2) and [1nsane](http://invictus.com/games/1nsane#).

> (If you think this is blasphemy and wanna punish someone, please contact [amassingham](http://www.reddit.com/user/amassingham) on [reddit](http://www.reddit.com/r/gamedev/comments/1gi6np/magic_carpet_style_infinite_wrapping_terrain/) – he “discovered” the issue. I’m just the writer.)

In MC2 you fly on a magic carpet and shoot monsters. In 1nsane you do off-road races. The special detail: you’ll *never* reach a level border! You’re *not* slowed down. Not turned 180°. Not killed. The map just repeats and repeats and repeats…

The mini map of MC2. You can clearly see the repeating map:

<div>

![](https://data.simonschreibt.de/gat039/blog_map_example.gif)

Source: Magic Carpet 2 [Youtube (Anthony Massingham)](https://www.youtube.com/watch?v=AYUxDOTWgho&feature=youtu.be)

</div>

The same issue can be seen in [1nsane](http://invictus.com/games/1nsane#) (thx to [bananaft](https://www.youtube.com/user/BananaftRu) for mentioning!) where you also have an endless repeating terrain (watch at the mini map!):

<div>

![](https://data.simonschreibt.de/gat039/blog_insane_01.gif)

Source: [1nsane](http://invictus.com/games/1nsane#)

</div>

Logically the terrain geometry has to be seamless at the border but besides of that it was (at least for me) really interesting to think about the programmers side of this whole thing a bit more. I’ll trust the comments of the [reddit thread](http://www.reddit.com/r/gamedev/comments/1gi6np/magic_carpet_style_infinite_wrapping_terrain/) to “explain” it.

![](https://data.simonschreibt.de/gat039/blog_9tiles_repositioning.gif)

What do you see when you look *across* the border and what happens when you walk *over* it?[temujin1234](http://www.reddit.com/r/gamedev/comments/1gi6np/magic_carpet_style_infinite_wrapping_terrain/cakptgn)\
re-coded something like this and “just” copied the terrain 8x around the map and re-positioned the player as soon as he “tried” to leave *his* map tile (see left image).This behavior can also be seen perfectly in 1nsane (white arrow in the image below).

\

<div>

![](https://data.simonschreibt.de/gat039/blog_insane_02.gif)

Source: [1nsane](http://invictus.com/games/1nsane#)

</div>

<table>
<colgroup>
<col style="width: 50%" />
<col style="width: 50%" />
</colgroup>
<tbody>
<tr>
<td><img src="https://data.simonschreibt.de/gat039/blog_9tiles_rendering.gif" /></td>
<td>With NPCs it gets complicated. For the game logic, every object exists only <strong>1x</strong> and only in the central map! If you look at an enemy within <em>your</em> map, all is fine. The enemy position for game logic and rendering is the same.But what’s when you look <em>across</em> the border? Then the position for the game logic and the actually rendered position is different.</td>
</tr>
<tr>
<td><img src="https://data.simonschreibt.de/gat039/blog_1tiles_pathfinding.gif" /></td>
<td>Next point: If you only take the central map into account, an enemy<br />
movement should look like this. Even if you <em>don’t</em> stare at the enemy.</td>
</tr>
<tr>
<td><img src="https://data.simonschreibt.de/gat039/blog_9tiles_pathfinding_01.gif" /></td>
<td>But if you see this with a “multiple terrain” perspective look<br />
across the border, it will look like the enemy runs away from you (to<br />
attack you from behind).</td>
</tr>
<tr>
<td><img src="https://data.simonschreibt.de/gat039/blog_9tiles_pathfinding_02.gif" /></td>
<td>When measuring the distance between enemy and player you have to take the<br />
map borders into account! Then you’ll see, that’s shorter to just rotate<br />
the enemy and walk across the border towards the player.</td>
</tr>
</tbody>
</table>

You want more? [bananaft](https://www.youtube.com/user/BananaftRu) (he worked on games with this feature) mentioned much more technical difficulties:

- “Physics and collision detection have to deal with fact, that object,\
  that crossing the border can be in two (or even four) places\
  simultaneously, and have to collide with other objects from other side.”
- “Ai and pathfinding (Bots should see through the border).”
- “Sounds should be properly positioned.”
- “Effects and trails. Just imagine particle emitter crossing the\
  border, and what you should do to make it properly visible from both\
  sides?”
- When there’s a background like in Insane 2, you shouldn’t use detail objects like trees because this would help the player to notice, that the background never gets nearer ([watchable in this Youtube video](https://www.youtube.com/watch?feature=player_detailpage&v=EL-A9Sv8Cxk#t=0m39s))

Thx [elecdog](http://www.reddit.com/user/elecdog) (he creates the game [Arcane Worlds](http://ranmantaru.com/games/arcane-worlds) with endless terrain feature) for answering the following question:

- The game logic only knows *one* instance of every object, but if you would increase the field of view or the view distance – could you actually\
  see them several times?\
  **The answer**: Yes. But since it makes no sense, it’s better to optimize it that way, that the FoV & view distance is limited.

Last thoughts

I’m sorry that it got a bit text- & tech-heavy. But i found the whole issue very interesting. *Especially because my brain accepts the trick. It doesn’t say “That’s weird!” it just relaxes and is happy about this huge free world….even when i stumble about the same stuff again and again.*\
After some thinking it’s clear why the brain accepts this world-behavior: since our own world is round, the real world behaves exactly the same. The game world ist just a very small sphere. :)

I really like that you don’t have map boundaries. Imagine a Battlefield air to air dogfight without turning around all the time. In the case of Battlefield: if you leave the map…you die.

<div>

![](https://data.simonschreibt.de/gat039/blog_bf2_die.gif)

Source: [Battlefield 2](http://www.battlefield.com/battlefield-2)

</div>

<div>

</div>

Last words

I hope you enjoyed this article and if you did, feel free to contact me via [Mail](/cdn-cgi/l/email-protection#1b68727674755b6872767475687873697e72796f357f7e), [Twitter](https://twitter.com/simonschreibt) or [Facebook](https://www.facebook.com/simonschreibtblog). I would love to hear your opinions, topic-suggestions or just a “Hello!”.

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

In the comments **BmB** mentioned that such repetitive worlds where planned for Battlefield 1942 “but they scrapped it because you were able to shoot yourself in the head with a sniper rifle.” – How cool and crazy at the same time is that? :D Thanks BmB!

<div>

[![](https://data.simonschreibt.de/gat039/thumbnail_youtube_01_forward.png)](https://youtu.be/4tS74Adi_zs)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

</div>

</div>

<div>

</div>

Introduction

Forget history! The earth isn’t flat and neither it’s round! It is a **repeating** iteration of itself! … at least for todays topic…
