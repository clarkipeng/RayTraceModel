# TODO

One line per thing to do: the date asked, then what must be true when it is done. The agent removes a line in the PR that does it.

- 2026-12-01: (PI) "do bottom right, and once we reach the max samples per pixel we sohuld hold it there for a few seconds, and also do like a full 360 pan" / "why is the backpack material not reflecting?" / "fix that then come back" / "the backpack should look like a mirror right now its just grey": The counter clip (RayTraceModel #17) has the counter in the bottom-right corner, holds the converged frame a few seconds after max spp, does a full 360-degree orbit, and the backpack reads as a mirror (smooth shading and 40 bounces fixed facets and black holes, 2 of 4 angles still read grey), with the render-time estimate on the shared PC sent before the long render (256 spp, about 8 h) and the PI's pick among the ray-mirror-variants.jpg looks (chrome with both wall mirrors, brushed, chrome with the wall mirrors removed (recommended)) (waiting on: the PI's pick, [a3c39]).
- 2026-12-04: (PI) "why is the video so low quality now? it should exponentially increase the samples in the video over time and spend less time on the low quality": The video's sample count increases exponentially over time, spending less time at low quality.
- 2026-12-04: (PI) "I want the mirrors on the side of the walls too": Mirrors are on the sides of the walls too.
