# Render Hell 2.0

<div>

<div>

<div>

</div>

<div>

🇨🇳 [Chinese Version](https://blog.csdn.net/hexiaolong2009/category_9705063.html) by [Leon He](blog.csdn.net/hexiaolong2009)

</div>

<div>

</div>

</div>

<div>

<div>

</div>

<div>

🇻🇳 [Vietnamese Version](https://www.patreon.com/posts/108792531) by [Vu Phuong Hoang](https://www.patreon.com/posts/108792531)

</div>

<div>

</div>

</div>

</div>

<div>

[![](https://data.simonschreibt.de/gat049/thumbnail_youtube_01_forward.png)](https://youtu.be/Nfkd8-kgjxE)

I didn’t embed the video directly to avoid any tracking from Google and complications with the DSGVO.

</div>

- Added [a whole new book](https://simonschreibt.de/gat/renderhell-book2) covering the pipeline in detail
- Added [2 new videos](#update2-newvideos) and [32 new links](#update2-newlinks) to great articles, whitepapers, …
- Extended the section [copying data from HDD to graphic card](https://simonschreibt.de/gat/renderhell-book1#update2-copydata).
- Updated some terms in the [pipeline animation](https://simonschreibt.de/gat/renderhell-book1#update2-logicalpipelinewarning) and made clear that this is only the **logical pipeline**.
- Updated [some smaller text passages](https://simonschreibt.de/gat/renderhell-book3#update2-manydrawcalls1) in the book about the **problems**.
- Added [some new problems](https://simonschreibt.de/gat/renderhell-book3#update2-newproblems).
- Added [a new solutions](https://simonschreibt.de/gat/renderhell-book4#update2-newsolutions) and some general words.

See Render Hell 1.1 Change Log

<div>

\
![](https://data.simonschreibt.de/gat049/banner_book_update11.jpg)

- Added new possible problem-source about batching [here](https://simonschreibt.de/gat/renderhell#update11-5).
- Added a note about the pipeline simplification [here](https://simonschreibt.de/gat/renderhell#update11-4). Madsy9 pointed it out [here](http://www.reddit.com/r/programming/comments/2dm0xe/render_hell_10/cjqxl59).
- This article was honored with two reddit threads. [Here](http://www.reddit.com/r/programming/comments/2dm0xe/render_hell_10/) and [here](http://www.reddit.com/r/gamedev/comments/2djgnx/what_are_draw_calls_why_do_you_care_what_makes/).
- Added better FIFO explanation [here](https://simonschreibt.de/gat/renderhell/#update11-2). Thx [sccrstud92](http://www.reddit.com/user/sccrstud92), [tmachineorg](http://www.reddit.com/user/tmachineorg) and [koyima](http://www.reddit.com/user/koyima)
- [Cort](https://twitter.com/postgoodism) mentioned this [these](http://s09.idav.ucdavis.edu/talks/02_kayvonf_gpuArchTalk09.pdf) slides about “How Shader Cores Work”.
- [NVidia specifications](https://simonschreibt.de/gat/renderhell#update11-1) with actual core counts. Thx [Jan](https://twitter.com/JKashaar), Volkan and Hakan Candemir
- Mr.Yeah also wrote actual core counts [in his comment](https://simonschreibt.de/gat/renderhell/#comment-502).
- Corrected some misspellings. Thx [OddEyesCG](https://twitter.com/OddEyesCG) for mentioning!
- Videos are now only auto-played when you scroll to them (to prevent another server overload). [Thx Flannon and RXMESH](http://bit.ly/1Kn3kM1) for the code.And [garblefart](https://twitter.com/garblefart) for all the feedback.

</div>

\
A lack of knowledge sometimes can be a strength, because you naively say to yourself “Pfff..how complicated can it be?” and just dive in. I started this article by thinking “Hm…what exactly is a draw call?”. During my 5-Minute-Research I didn’t find a satisfying explanation. I checked the clock and since i still had 30 minutes before bedtime i said …

<div>

<div>

![](https://data.simonschreibt.de/assets/face_simon.png)

</div>

<div>

“Pfff, how complicated can it be to write it by my own?”

</div>

</div>

… and just started. This was two months ago and since that i was continuously reading, writing and asking a lot questions.

It was the hardest and low levelest research i ever did and for me as a non-programmer it was a nightmare of “yes, but in this special case…” and “depends on the api…”. It was my personal render hell – but i went through it and brought something with me: five books, each representing an attempt to explain one part of rendering from an artist perspective. I hope you’ll like it.

[Open this Book\
![](https://data.simonschreibt.de/gat049/banner_book_01.jpg)](https://simonschreibt.de/gat/renderhell-book1)\
[Open this Book\
![](https://data.simonschreibt.de/gat049/banner_book_02.jpg)](https://simonschreibt.de/gat/renderhell-book2)\
[Open this Book\
![](https://data.simonschreibt.de/gat049/banner_book_03.jpg)](https://simonschreibt.de/gat/renderhell-book3)\
[Open this Book\
![](https://data.simonschreibt.de/gat049/banner_book_04.jpg)](https://simonschreibt.de/gat/renderhell-book4)\
[Open this Book\
![](https://data.simonschreibt.de/gat049/banner_book_05.jpg)](https://simonschreibt.de/gat/renderhell-book5)

Thank you!

Thanks goes out to all readers but especially to the people listed below. This article wouldn’t be there without you guys! Thank you for answering all my questions, reading over all my text iterations and supporting me.

<div>

<div>

[Christoph Kubisch](https://twitter.com/pixeljetstream)\
[Timon](http://about.me/timon37)\
[Matthias Wloka](https://www.linkedin.com/in/matthiaswloka)\
[Cort Stratton](https://twitter.com/postgoodism)\
[Markus Pohl](http://www.mobygames.com/developer/sheet/view/by_year/developerId,165720/)\
[Nigel Brooke](https://twitter.com/nigelbrooke)\
[Chance Millar](https://twitter.com/ValeourM)\
[Michael Silverman](https://twitter.com/m_silverman)\
[Merlijn Van Holder](https://twitter.com/MerlijnVH)\
[Mathias Wahlin](https://twitter.com/fohx)\
[Fabrice Piquet](https://twitter.com/Froyok)\
[Adam Martin\
](https://twitter.com/t_machine_org)[Warby](http://www.warby.de/)\
[Janina Gerards](http://xeocon.de/janina)

</div>

<div>

[Video](https://data.simonschreibt.de/gat049/thankyou.webm)

</div>

</div>

Links & Resources

Videos\
\[v01\] [CPU vs GPU Demonstration with Paint-Gun-Robots](https://www.youtube.com/watch?v=-P28LKWTzrI)\
\[v02\] [Multiple Materials in one Draw Call](http://cgcookie.com/unity/2013/03/21/quick-tips-combining-multiple-materials-into-a-single-draw-call/)

<div>

<div>

2.0

</div>

<div>

\[v03\] [Kayvon Fatahalian about Parallel Computer Architecture and Programming](http://scs.hosted.panopto.com/Panopto/Pages/Viewer.aspx?id=11e89f91-6ae0-44bc-bfc7-cea41b1af542) and the [Slides to this presentation](http://15418.courses.cs.cmu.edu/spring2015/lecture/basicarch)\
\[v04\] [Performance Optimization: Programming Guidelines and GPU Architecture Details Behind Them](http://on-demand-gtc.gputechconf.com/gtcnew/on-demand-gtc.php?searchByKeyword=paulius&searchItems=&sessionTopic=&sessionEvent=2&sessionYear=2013&sessionFormat=&submit=&select=+)

</div>

</div>

Podcast\
\[p01\] [Overview about Rendering, APIs and all that stuff](http://www.upup.fm/show/complete-tub-of-crap/)

Book\
\[b01\] [Real-Time Rendering](http://www.realtimerendering.com/book.html): Page 711

Articles\
\[a01\] [MSDN: Accurately Profiling Direct3D API Calls (Direct3D 9)](http://msdn.microsoft.com/en-us/library/windows/desktop/bb172234(v=vs.85).aspx)\
\[a02\] [GPU Programming Guide GeForce 8 and 9 Series](http://developer.download.nvidia.com/GPU_Programming_Guide/GPU_Programming_Guide_G80.pdf)\
\[a03\] [MSDN: States (Direct3D 9)](http://msdn.microsoft.com/en-us/library/windows/desktop/bb206120(v=vs.85).aspx)\
\[a04\] [MSDN: Efficiently Drawing Multiple Instances of Geometry (Direct3D 9)](http://msdn.microsoft.com/en-us/library/windows/desktop/bb173349(v=vs.85).aspx)\
\[a05\] [Understanding Modern GPUs](http://traxnet.wordpress.com/2011/07/22/understanding-modern-gpus-3/)\
\[a06\] [A trip through the Graphics Pipeline](http://fgiesen.wordpress.com/2011/07/09/a-trip-through-the-graphics-pipeline-2011-index/)\
\[a07\] [Understanding GPUs from the ground up](http://www.botchco.com/agd5f/?p=50)\
\[a08\] [Flushing the pipeline](http://infocenter.arm.com/help/topic/com.arm.doc.dui0380d/CACEBFGC.html)\
\[a09\] [Sides: Avoiding Catastrophic Performance Loss](http://www.slideshare.net/basisspace/avoiding-catastrophic-performance-loss#btnNext)\
\[a10\] [Radeon R5xx Acceleration](http://www.x.org/docs/AMD/old/R5xx_Acceleration_v1.5.pdf)\
\[a11\] [SIGGRAPH 2006: GPU Shading and Rendering](http://www.csee.umbc.edu/~olano/s2006c03/)\
\[a12\] [Tool: GPUView for performance measurement](http://graphics.stanford.edu/~mdfisher/GPUView.html)\
\[a13\] [Real-Time Graphics Architecture](http://www.graphics.stanford.edu/courses/cs448a-01-fall/lectures/lecture14/system.2up.pdf)\
\[a14\] [How GPUs Work](http://www.cs.virginia.edu/~gfx/papers/pdfs/59_HowThingsWork.pdf)\
\[a15\] [NVidia GPU Gems Book](http://http.developer.nvidia.com/GPUGems/gpugems_part01.html)\
\[a16\] [Wikipedia: Shader](https://en.wikipedia.org/wiki/Shader)\
\[a17\] [Wikipedia: Graphics Pipeline](https://en.wikipedia.org/wiki/Graphics_pipeline#3D_geometric_primitives)\
\[a18\] [ExtremeTech 3D Pipeline Tutorial](http://www.extremetech.com/computing/49076-extremetech-3d-pipeline-tutorial/5)\
\[a19\] [Linux Programmer’s Reference Manuals](https://01.org/linuxgraphics/documentation/driver-documentation-prms)\
\[a20\] [More AMD References (like \[a10\])](http://www.x.org/docs/AMD/old/)\
\[a21\] [OpenGL Lecture](http://www.elmindreda.org/lectures/opengl-lecture1.pdf)\
\[a22\] [Learning Modern 3D Graphics Programming](http://www.arcsynthesis.org/gltut/index.html)\
\[a23\] [OpenGL Programming Guide](http://www.ics.uci.edu/~gopi/CS211B/opengl_programming_guide_8th_edition.pdf)\
\[a24\] [Draw Call Batching](http://docs.unity3d.com/Manual/DrawCallBatching.html)\
\[a25\] [OpenGL Step by Step](http://ogldev.atspace.co.uk/index.html)\
\[a26\] [OpenGL 3 & DirectX 11: The War Is Over](http://www.tomshardware.com/reviews/opengl-directx,2019-8.html)\
\[a27\] [Rendering Pipeline Overview](http://www.opengl.org/wiki/Rendering_Pipeline_Overview)\
\[a28\] [GPU Parallelizable Methods](http://www.oxford-man.ox.ac.uk/gpuss/simd.html)\
\[a29\] [Parallelism in NVIDIA GPUs](http://yosefk.com/blog/simd-simt-smt-parallelism-in-nvidia-gpus.html)\
\[a30\] [Many SIMDs Make One Compute Unit](http://www.anandtech.com/show/4455/amds-graphics-core-next-preview-amd-architects-for-compute/4)\
\[a31\] [PowerPoint: Modern GPU Architecture](https://www.google.de/url?sa=t&rct=j&q=&esrc=s&source=web&cd=4&ved=0CD4QFjAD&url=http%3A%2F%2Fweb.cse.ohio-state.edu%2F~crawfis%2Fcse786%2FReferenceMaterial%2FCourseNotes%2FModern%2520GPU%2520Architecture.ppt&ei=VpfWU9fMA-nZ4QTg_YGIBQ&usg=AFQjCNGxCKDQOgJOgltlrXD6dr9Amn4NCw&cad=rja)\
\[a32\] [Unreal: Layered Material](https://docs.unrealengine.com/latest/INT/Engine/Rendering/Materials/LayeredMaterials/index.html)\
\[a33\] [Unity: One draw call for each shader](http://forum.unity3d.com/threads/one-draw-call-for-each-shader-with-dynamic-meshes-the-bob-script.88604/)\
\[a34\] [Reducing GPU Offload Latency via Fine-Grained CPU-GPU Synchronization](https://scholar.google.com/citations?view_op=view_citation&hl=en&user=JgyxYiUAAAAJ&citation_for_view=JgyxYiUAAAAJ:u-x6o8ySG0sC)\
\[a35\] [Accurately Profiling Direct3D API Calls](http://msdn.microsoft.com/en-us/library/windows/desktop/bb172234(v=vs.85).aspx)\
\[a36\] [Technical Breakdown – Assassins Creed II](http://www.mapcore.org/page/features/_/articles/technical-breakdown-assassins-creed-ii-r24)\
\[a37\] [NVidia GPU Gems 2](http://http.developer.nvidia.com/GPUGems2/gpugems2_chapter03.html)

<div>

<div>

1.1

</div>

<div>

\[a38\] [NVidia Titan Z](http://www.anandtech.com/show/8069/nvidia-releases-geforce-gtx-titan-z)\
\[a39\] [NVIdia Geforce GTX 780 TI Specifications](http://www.geforce.com/hardware/desktop-gpus/geforce-gtx-780-ti/specifications)\
\[a40\] [List of Nvidia graphics processing units](https://en.wikipedia.org/wiki/List_of_Nvidia_graphics_processing_units)\
\[a41\] [List of AMD graphics processing units](https://en.wikipedia.org/wiki/List_of_AMD_graphics_processing_units)\
\[a42\] [List of Intel graphics processing units](https://en.wikipedia.org/wiki/List_of_Intel_graphics_processing_units)

</div>

</div>

<div>

<div>

2.0

</div>

<div>

\[a43\] [From Shader Code to a Teraflop: How Shader Cores Work by Kayvon Fatahalian](http://s09.idav.ucdavis.edu/talks/02_kayvonf_gpuArchTalk09.pdf)\
\[a44\] [The minimum number of triangles per draw call](http://www.g-truc.net/post-0666.html)\
\[a45\] [How GPU Shader Cores Work](http://bps10.idav.ucdavis.edu/talks/03-fatahalian_gpuArchTeraflop_BPS_SIGGRAPH2010.pdf)\
\[a46\] [Interpolant Shader Processes](https://www.terathon.com/wiki/index.php/Interpolant_Shader_Processes)\
\[a47\] [Latency numbers every programmer should know](https://gist.github.com/hellerbarde/2843375)\
\[a48\] [Structure of the GTX680 GPU](http://images.bit-tech.net/content_images/2012/03/nvidia-geforce-gtx-680-2gb-review/gtx680-21b.jpg)\
\[a49\] [Structure of the Tegra K1](http://images.anandtech.com/doci/7622/Screen%20Shot%202014-01-06%20at%206.18.42%20AM.png)\
\[a50\] [Comparision: Structure of Kepler vs Maxwell GPUs](http://www.xander.com.tw/pic/2(2).jpg)\
\[a51\] [Structure of the GTX680 Kepler GPU](http://images.ht4u.net/reviews/2012/nvidia_geforce_gtx_680_kepler_sli_evga_zotac_test//geforce_gtx_680_block_diagram_final.png)\
\[a51\] [NVidia GF100 Whitepaper](http://www.hardwarebg.com/b4k/files/nvidia_gf100_whitepaper.pdf)\
\[a53\] [Wikipedia: Processor Registers](https://en.wikipedia.org/wiki/Processor_register)\
\[a54\] [Life of a triangle – NVIDIA’s logical pipeline](http://pixeljetstream.blogspot.de/2015/02/life-of-triangle-nvidias-logical.html)\
\[a55\] [Fast Tesselated Rendering on Fermi GF100](http://www.highperformancegraphics.org/previous/www_2010/media/Hot3D/HPG2010_Hot3D_NVIDIA.pdf)\
\[a56\] [TechRadar: Nvidia’s Fermi graphics architecture explained](http://www.techradar.com/news/computing-components/graphics-cards/nvidia-s-fermi-graphics-architecture-explained-657489)\
\[a57\] [GLSL Core Tutorials – Primitive Assembly](http://www.lighthouse3d.com/tutorials/glsl-core-tutorial/primitive-assembly/)\
\[a58\] [Image Processing and Computer Graphics – Rendering Pipeline](http://cg.informatik.uni-freiburg.de/course_notes/graphics_01_pipeline.pdf)\
\[a59\] [Geometry Shader Programming in OpenGL](https://open.gl/geometry)\
\[a60\] [Rasterization](https://www.cse.msu.edu/~cse872/rasterization.pdf)\
\[a61\] [OpenGL NVIDIA Command-List: Approaching Zero Driver Overhead](http://www.slideshare.net/tlorach/opengl-nvidia-commandlistapproaching-zerodriveroverhead)\
\[a62\] [A SIMD-efficient 14 Instruction Shader Program for High-Throughput Microtriangle Rasterization](http://attila.ac.upc.edu/wiki/images/9/95/CGI10_microtriangles_presentation.pdf)\
\[a63\] [Article based on the GF100 Whitepaper](http://www.legitreviews.com/nvidia-gf100-fermi-architecture-and-performance-preview_1193/2)\
\[a64\] [GLSL Core Tutorial – Rasterization and Interpolation](http://www.lighthouse3d.com/tutorials/glsl-tutorial/rasterization-and-interpolation/)\
\[a65\] [Wikipedia: Kepler Architecture](https://en.wikipedia.org/wiki/Kepler_(microarchitecture))\
\[a66\] [Guard Band Clipping by NVidia](http://developer.download.nvidia.com/assets/gamedev/docs/Guard_Band_Clipping.pdf)\
\[a67\] [CryEngine Documentation about Overdraw](http://docs.cryengine.com/display/SDKDOC2/Getting+Started+Modeling#GettingStartedModeling-TexturingandUVWs)\
\[a68\] [NVIDIA OpenGL extension showcasing perf benefits of new concepts in APIs](http://on-demand.gputechconf.com/gtc/2015/presentation/S5135-Christoph-Kubisch-Pierre-Boudier.pdf)\
\[a69\] [OpenGL From Zero To Hero](http://in2gpu.com/)\
\[a70\] [Nvidia Guard Band Clipping Power Point Presentation](http://www.byteboss.com/288180.ppt)\
\[a71\] [Cuda Core Programming Guide: Compute Capabilities](http://docs.nvidia.com/cuda/cuda-c-programming-guide/#compute-capabilities)\
\[a72\] [Interactive Indirect Illumination Using Voxel Cone Tracing](https://research.nvidia.com/publication/interactive-indirect-illumination-using-voxel-cone-tracing)\
\[a73\] [Triangle Tesselation](http://prideout.net/blog/?p=48)\
\[a74\] [Quad Tesselation](http://prideout.net/blog/?p=49)\
\[a78\] [Humus: Triangulation](http://www.humus.name/index.php?page=Comments&ID=228&start=0)\
\[a78\] [Humus: Particle Trimming Tool](http://www.humus.name/index.php?ID=266)\
\[a79\] [Fermi GF100 Graphics Processing Unit (GPU)](http://www.hotchips.org/wp-content/uploads/hc_archives/hc22/HC22.23.110-1-Wittenbrink-Fermi-GF100.pdf)

</div>

</div>

Forum Discussions\
\[f01\] [2 Materials on one mesh](http://answers.unity3d.com/questions/397466/2-materials-on-one-mesh-2-draw-calls.html)\
\[f02\] [Which is faster](http://superuser.com/questions/252959/which-is-faster-copying-everything-at-once-or-one-thing-at-a-time)\
\[f03\] [Multiple Materials with one glDrawElements()](https://www.opengl.org/discussion_boards/showthread.php/176149-Multiple-materials-with-one-glDrawElements())\
\[f04\] [What Is A Draw Call? How Does It Effect My Product?](http://nuveraonline.com/kb/article.php?id=21)\
\[f05\] [Why are draw calls expensive](http://stackoverflow.com/questions/4853856/why-are-draw-calls-expensive)\
\[f06\] [A great reddit discussion about the content of this article](http://www.reddit.com/r/programming/comments/2dm0xe/render_hell_10/)\
\[f07\] [Another great reddit discussion about the content of this article](http://www.reddit.com/r/gamedev/comments/2djgnx/what_are_draw_calls_why_do_you_care_what_makes/)

<div class="section">

<div>

![](https://data.simonschreibt.de/assets/icon_update_01.png)Update 1

</div>

<div>

I found some sketches I did during writing this article. :)

![](https://data.simonschreibt.de/gat049/sketches_01.gif)
