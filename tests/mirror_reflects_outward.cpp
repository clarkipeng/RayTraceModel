// A mirror triangle with smooth-shading normals must never reflect a ray into its own surface: such a ray hits the
// mesh's inside and comes back dark, which showed as black shards on the mirror backpack at some orbit angles.
#include <cstdio>
#include "general.h"
#include "hittable_list.h"
#include "triangle.h"
#include "material.h"

int main() {
    auto chrome = make_shared<metal>(vec3(0.95), 0.0);
    // A flat triangle in z = 0 facing +z, whose vertex normals all lean 45 degrees toward +x (as on a mesh crease).
    triangle tri(vec3(0, 0, 0), vec3(10, 0, 0), vec3(0, 10, 0), chrome);
    vec3 lean = unit_vector(vec3(1, 0, 1));
    tri.setnormals(lean, lean, lean);
    // A grazing ray travelling along +x, dropping onto the face: reflected about the leaning normal it points into z < 0.
    ray in(vec3(-10, 2, 1), unit_vector(vec3(10, 0, -1)));
    hit_record rec;
    if (!tri.hit(in, interval(0.001, inf), rec)) { std::printf("FAIL: the ray missed the triangle\n"); return 1; }
    scatter_record srec;
    chrome->scatter(in, rec, srec);
    double z = srec.specular_ray.direction().z();
    if (z <= 0) { std::printf("FAIL: the mirror reflected into its own surface (direction z = %g)\n", z); return 1; }
    std::printf("ok: the reflection leaves the surface (direction z = %g)\n", z);
}
