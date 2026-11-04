# Blubb! – Fish Tanks in Games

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

[![](https://data.simonschreibt.de/gat059/thumbnail_youtube_01_forward.png)](https://youtu.be/YLvLc1iff1Q)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

Do you need a fish tank for your game? No problem! This brochure contains three different fish tank solutions and at the end you’ll find two extra fish tricks!

<div>

<div>

<div>

<div>

FlatFish 3000

</div>

<div>

Perfect for those who like it classic and simple.

</div>

</div>

</div>

<div>

<div>

[Video](https://data.simonschreibt.de/gat059/xrebirth_aquarium_textureAnimation_01.webm)

\
Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

Fish tanks are nice to look at because you can add a lot animated detail and if something doesn’t look perfect you can hide it by adding some water-distortion. For example these fishes are flat (seen from the side) because they’re just moving textures on a cylinder:

<div>

[Video](https://data.simonschreibt.de/gat059/xrebirth_aquarium_textureAnimation_02.webm)

\
Source: [X:Rebirth](http://www.egosoft.com/games/x_rebirth/info_en.php)

</div>

But as you see in the first video this disadvantage is covered by placing some algae. Really interesting: The abrupt bending of the fish when it hits a “corner” of the cylinder-polygons fits well to the “spontaneous” movement of real fish.

</div>

</div>

<div>

<div>

<div>

<div>

ThickFish 3500

</div>

<div>

For those who like it Thicker. Stronger. Better.

</div>

</div>

</div>

<div>

There’s another great way of bringing life into your fish tank! Here you can see particles which gives the fishes two directions instead of letting them just swim in circles:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_geometry_01.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

Looking closer you’ll notive that they **aren’t** flat! The manufacturer [Rocksteady](http://rocksteadyltd.com) made them out of tasty polygons:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_geometry_03.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

You might ask yourself how these particles disappear at the end of their lifetime. We guess it’s to avoid sorting-problems that developers **don’t** like to to use materials which can **fade out smoothly**:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_geometry_02.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

They just shrink – but don’t worry! The aquarium setting works to our favor again. Do you know when big round aquariums distort the view a bit?\
If you look at the first video again it almost looks like the bent surface acts like a magnifying glass and shows the growing & shrinking fishes in the middle bigger as the ones on the border. That’s why we think that the behavior of these fishes will not confuse observers too much.

</div>

</div>

<div>

<div>

<div>

<div>

ParticleFish 4000

</div>

<div>

More freedom for happy swimming fishes.

</div>

</div>

</div>

<div>

That’s not the only way [Rocksteady](http://rocksteadyltd.com) uses to bring fishes a nice home. The example below might look very similar but there’s a lot more free, random and happy fish-movement:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_01.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

Even if the fishes try to hide a secret by **not** showing their flank to the observer when turning around (as you can see above) we must confess that in reality these fishes **are flat** like their brothers in the very first example:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_03.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

(We blame the distortion for that some fishes have a small offset to their particle and overhang a bit.)

But the frosted glass hides that perfectly and the only question left is: How do these guys look at the end of their lifetime? Well, see for yourself:

<div>

[Video](https://data.simonschreibt.de/gat059/batman_aquarium_particles_02.webm)

\
Source: [Batman: Arkham City](http://rocksteadyltd.com/#arkham-city)

</div>

The particles get scaled in **one** axis which almost looks like that at a last action in his life the fish shows his flat secret to the observer. An very interesting alternative to “just” fade the particles out smoothly.

</div>

</div>

<div>

<div>

<div>

<div>

XTRA \#1

</div>

<div>

For those who like it big.

</div>

</div>

</div>

<div>

If you want to impress your customers with a real big fish crawling through your (non translucent water) like this one:

<div>

[Video](https://data.simonschreibt.de/gat059/wc3_fish.webm)

\
Source: [Warcraft 3](http://us.blizzard.com/en-us/games/war3/)

</div>

You **don’t** need to get a fish with a complex rig doing crazy animations do show its back above the water:

<div>

[Video](https://data.simonschreibt.de/gat059/fishRig_01.webm)

</div>

It’s enough to get a simpler roll-fish with animated tail as long as nobody can look below the sea level and see what’s going on:

<div>

[Video](https://data.simonschreibt.de/gat059/wc3_fish_wireframe.webm)

\
Source: [Warcraft 3](http://us.blizzard.com/en-us/games/war3/)

</div>

</div>

</div>

<div>

<div>

<div>

<div>

XTRA \#2

</div>

<div>

For those with open eyes.

</div>

</div>

</div>

<div>

Fishes with big eyes can be very interesting if they can **dynamically** look around:

<div>

[Video](https://data.simonschreibt.de/gat059/ff_fishEys_01.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

At first this doesn’t sound like a complicated issue. Just put the fish and its pupils on different layers:

<div>

[Video](https://data.simonschreibt.de/gat059/ff_pupils_01.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

But when the fish can **close his eyes** you would expect that the eye lid would hide the pupil … which doesn’t work because they’re on the topmost layer!

<div>

[Video](https://data.simonschreibt.de/gat059/ff_pupils_02.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

It’s solved by removing the pupil layer for **some animation states** and render the pupils **into** the fish texture:

<div>

[Video](https://data.simonschreibt.de/gat059/ff_pupils_03.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

Here you see all possible animation states of the face texture and you’ll notice that some of them have pupils rendered into the texture and some don’t – the latter are the states where a extra pupil-layer is added to make the fish able to look around dynamically.

<div>

[Video](https://data.simonschreibt.de/gat059/ff_fishEys_03.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

The code makes the fish look around but from where does the code know where the eyes “end” and avoids that the pupils move **out** of the eyeball? A very simple and clever trick: The pupils **don’t move** but only get rotated – with a slightly offset pivot point:

<div>

[Video](https://data.simonschreibt.de/gat059/ff_fishEys_04.webm)

\
Source: [Fin Friends](http://clayboxgames.com/)

</div>

Thanks to our good friends at [Claybox Games](clayboxgames.com) for supporting us with in-depth material!

</div>

</div>

I hope you found that stuff as interesting as I do and if you have questions or other feedback feel free to get in contact with me! :)

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

[The-Adjudicator](https://www.reddit.com/user/The-Adjudicator) mentioned in [my reddit thread](https://www.reddit.com/r/gamedev/comments/43wddy/i_made_an_article_video_about_3_ways_of_doing/) a really creative way of making an aquarium in [Ultima Online](https://en.wikipedia.org/wiki/Ultima_Online):

“Basically it was made out of dyed “cloth”, stacked up into piles, then random dead fish are simply dropped where it overlays the cloth stacks. \[…\] Ultima allowed you to stack items, so by stacking these square shaped pieces of cloth and coloring them in various colors people could create all kinds of items. [Like this piano from cloths and a chess board.](http://uo.stratics.com/homes/betterhomes/images/piano_IIII.jpg)”

<div>

![](https://data.simonschreibt.de/gat059/update1/uo_aquarium_01.png)

Source: [Ultima Online](https://en.wikipedia.org/wiki/Ultima_Online)

</div>

</div>

</div>

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 2

</div>

<div>

I’ve played [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/) and fell in love with these little fishes. Look how cute they wiggle their tails:

<div>

[Video](https://data.simonschreibt.de/gat059/update2/jediFallenOrder_fish_01.mp4)

\
Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)

</div>

And I found the flipbook for these fishes as well. Yes, they don’t look extremely realistic, but to be honest, they are usually seen under blurry circumstances and in the background anyway, so that’s totally good enough:

<div>

![](https://data.simonschreibt.de/gat059/update2/jedi_fallen_order_fish_d.png)

Source: [Jedi: Fallen Order](https://store.steampowered.com/app/1172380/STAR_WARS_Jedi_Fallen_Order/)
