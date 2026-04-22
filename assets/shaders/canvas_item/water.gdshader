shader_type canvas_item;

// HDRI Uniforms
uniform sampler2D hdri_texture : source_color;
uniform float hdri_intensity : hint_range(0.0, 5.0) = 1.0;
uniform float projection_scale : hint_range(0.1, 15.0) = 1.0;
uniform vec3 camera_rotation;
uniform vec2 projection_center = vec2(0.5, 0.5);

// Water Displacement Uniforms
uniform sampler2D normal_map : hint_normal, repeat_enable; // Use hint_normal for normal maps
uniform float displacement_strength : hint_range(0.0, 1.0) = 0.015; // How much the normals affect UVs
uniform float normal_map_scale : hint_range(0.1, 5.0) = 1.0; // Controls the tiling of the normal map

// Function to generate a rotation matrix from Euler angles (YXZ order)
mat3 rotation_matrix(vec3 euler) {
	vec3 s = sin(euler);
	vec3 c = cos(euler);

	mat3 rot_x = mat3(
		vec3(1.0,  0.0,  0.0),
		vec3(0.0,  c.x, -s.x),
		vec3(0.0,  s.x,  c.x)
	);
	mat3 rot_y = mat3(
		vec3(c.y,  0.0,  s.y),
		vec3(0.0,  1.0,  0.0),
		vec3(-s.y, 0.0,  c.y)
	);
	mat3 rot_z = mat3(
		vec3(c.z, -s.z,  0.0),
		vec3(s.z,  c.z,  0.0),
		vec3(0.0,  0.0,  1.0)
	);
	return rot_y * rot_x * rot_z; // Y (yaw), then X (pitch), then Z (roll)
}

void fragment() {
	// Calculate the base UV coordinate
	vec2 base_uv = UV;

	// Center and scale UV for HDRI projection
	vec2 uv_offset = (base_uv - projection_center) * projection_scale;

	// Create ray from view space into texture sphere
	mat3 rot = rotation_matrix(camera_rotation);
	vec3 ray = normalize(rot * vec3(uv_offset, -1.0));

	// Convert to spherical coordinates for HDRI sampling
	float phi = atan(ray.z, ray.x);           // Yaw angle
	float theta = asin(ray.y);                // Pitch angle

	// Map to UV space [0..1] for HDRI
	vec2 hdri_st = vec2(
		phi / (2.0 * PI) + 0.5,
		theta / PI + 0.5
	);

	// --- Water Displacement Logic ---

	// Sample the normal map. We'll use a separate UV coordinate for the normal map
	// and apply a tiling scale. The normal map is expected to be in tangent space.
	// For water, often a simple repeating pattern works well.
	vec2 normal_uv = base_uv * normal_map_scale; // Apply tiling to the base UV

	// Sample the normal vector from the normal map.
	// Godot's hint_normal expects a normal map where RGB corresponds to X, Y, Z components
	// and is encoded in tangent space. The default is usually DirectX format (Y-up).
	vec3 normal_sample = texture(normal_map, normal_uv+TIME*0.01).rgb;

	// Reconstruct the normal vector from the sampled RGB values.
	// This converts from the [0, 1] range to [-1, 1] and accounts for tangent space.
	vec3 tangent_normal = normal_sample * 2.0 - 1.0;

	// Apply displacement to the UVs based on the normal map's green channel (Y component)
	// The green channel often represents the up/down direction of the surface displacement.
	// We'll offset the original ray direction slightly based on this.
	// The 'displacement_strength' controls how much this offset affects the sampling.
	vec2 uv_displacement = tangent_normal.yz * displacement_strength; // Using Y and Z for displacement

	// Apply the displacement to the UV coordinates used for HDRI sampling.
	// This will make the sampling appear distorted as if the surface is bumpy.
	hdri_st += uv_displacement;

	// Ensure the displaced UVs stay within the [0, 1] range to avoid texture wrapping artifacts.
	hdri_st = clamp(hdri_st, 0.0, 1.0);

	// Sample HDRI with displaced UVs and apply intensity
	COLOR = texture(hdri_texture, hdri_st) * hdri_intensity;
}