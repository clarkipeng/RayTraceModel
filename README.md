# RayTraceModel
CPU Raytracer based on the [Ray Tracing in One Weekend Series](https://raytracing.github.io/) with basic Assimp model loading

You will need to install [Assimp](https://github.com/assimp/assimp) in order to load models using this code. Materials need to be manually defined for custom models. Below is a backpack model with a metallic material:

![backback_image](https://github.com/user-attachments/assets/05980ba5-a633-4a4b-b734-3c737aec8fe8)

This code uses multithreading and bounding volume hierarchies(bvhs) in order to speed up the rendering process. However rendering is still painfully slow. Run `main.cpp` to generate images.

Some rendered images I made can be found in the "good images" folder.

After using probability distribution functions(pdfs) to optimize light calculations, some materials in the material.h file may no longer be functional.

## Building and the converging video
`./setup-deps.sh` downloads Assimp, CMake and a static ffmpeg into `.deps/` (nothing is installed system-wide); `./build.sh` builds `./raytrace`.

`mkdir -p frames; ./raytrace 10 150 512 1024` renders the backpack room (facing mirrors on the blue and grey walls) one sample per pixel at a time and saves the running average at log-spaced sample counts; `./make-mp4.sh frames out.mp4 20 frame` plays them, so you watch the rays accumulate and the image clear up.

## The site clip
`desk/clip.sh` renders the hover clip on [clarkipeng.github.io](https://clarkipeng.github.io) from nothing: `desk/clip.sh preview` then `desk/clip.sh sweep` for the one on the site (the preview is the same clip at 400 px and up to 32 samples per pixel, and the sweep will not start on a look without one; the camera circles the chrome backpack once while each frame gets more samples than the last, then holds the clean last frame), `desk/clip.sh accum` (the image converges, then the camera swings) and `desk/clip.sh bounces` (2, 3, 5, then 9 light bounces) for the alternates, or `desk/clip.sh all`.
Output lands in `desk-out/` (or a workdir given as the second argument).
A counter in its bottom-right corner shows the samples per pixel and rays the renderer actually shot for each frame, which it records beside the frame in `frames/anim_NNNN.spp`. The sweep render took about 6 h on 12 threads on a shared 28-core PC (180 frames, 9,500 samples per pixel in total).
Every stage keeps the frames it finished, so a cut-off run picks up where it stopped when you rerun the same command.
