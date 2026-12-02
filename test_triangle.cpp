// test_triangle.cpp: a triangle with vertex normals shades with their blend, so a curved mesh reads smooth in a mirror.
// Build and run: g++ -std=c++17 -I external test_triangle.cpp -o /tmp/test_triangle && /tmp/test_triangle
#include <cstdio>
#include "triangle.h"

static int fails = 0;
static void expect(bool ok, const char *what) { if (!ok) { std::printf("FAIL: %s\n", what); fails++; } }

int main() {
    // A flat triangle in z = 0 whose vertex normals lean outward, as on a curved surface.
    triangle t(vec3(-1, -1, 0), vec3(1, -1, 0), vec3(0, 1, 0), nullptr);
    hit_record rec;

    // Hit at a vertex: the shading normal is that vertex's normal, not the face's.
    t.setnormals(unit_vector(vec3(-1, -1, 2)), unit_vector(vec3(1, -1, 2)), unit_vector(vec3(0, 1, 2)));
    expect(t.hit(ray(vec3(-0.999, -0.999, 5), vec3(0, 0, -1)), interval(0.001, inf), rec), "the ray hits");
    expect(rec.normal.x() < -0.4 && rec.normal.z() > 0.8, "near vertex a the normal leans toward a's");
    expect(rec.front_face, "a ray from +z hits the front");

    // From behind, the shading normal flips to face the ray, as the face normal does.
    expect(t.hit(ray(vec3(-0.999, -0.999, -5), vec3(0, 0, 1)), interval(0.001, inf), rec), "the ray hits from behind");
    expect(rec.normal.z() < -0.8 && !rec.front_face, "from behind the normal faces the ray");

    // Vertex normals wound against a, b, c still face the ray.
    t.setnormals(-unit_vector(vec3(-1, -1, 2)), -unit_vector(vec3(1, -1, 2)), -unit_vector(vec3(0, 1, 2)));
    t.hit(ray(vec3(0, -0.3, 5), vec3(0, 0, -1)), interval(0.001, inf), rec);
    expect(rec.normal.z() > 0.8, "reversed vertex normals still face the ray");

    // With no vertex normals the triangle stays flat.
    triangle f(vec3(-1, -1, 0), vec3(1, -1, 0), vec3(0, 1, 0), nullptr);
    f.hit(ray(vec3(-0.999, -0.999, 5), vec3(0, 0, -1)), interval(0.001, inf), rec);
    expect(fabs(rec.normal.z() - 1) < 1e-9, "a plain triangle shades with its face normal");

    if (!fails) std::printf("ok: triangles shade with their vertex normals\n");
    return fails != 0;
}
