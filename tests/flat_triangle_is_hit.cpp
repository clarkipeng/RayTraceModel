// Coplanar triangles lying flat along an axis (a flat quad) share a zero-thickness BVH box; rays must still reach them.
// Unpadded, such faces of the backpack were skipped, and the room showed through the holes.
#include <cstdio>
#include "general.h"
#include "hittable_list.h"
#include "triangle.h"
#include "material.h"
#include "bvh.h"

int main() {
    auto grey = make_shared<lambertian>(vec3(0.5));
    hittable_list world;
    world.add(make_shared<triangle>(vec3(0, 0, 0), vec3(10, 0, 0), vec3(0, 0, 10), grey)); // a flat quad in y = 0, as two
    world.add(make_shared<triangle>(vec3(10, 0, 0), vec3(10, 0, 10), vec3(0, 0, 10), grey)); // triangles: one BVH node
    world.add(make_shared<triangle>(vec3(20, 0, 0), vec3(30, 5, 0), vec3(20, 5, 10), grey)); // three objects: the first two share a node
    bvh_node bvh(world);
    ray down(vec3(2, 5, 2), vec3(0, -1, 0));
    hit_record rec;
    if (!bvh.hit(down, interval(0.001, inf), rec)) { std::printf("FAIL: a ray straight down missed the flat quad\n"); return 1; }
    std::printf("ok: the flat quad is hit at t = %g\n", rec.t);
}
