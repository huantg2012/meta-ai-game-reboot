vec3 crowd_cloth(float swatch) {
	if (swatch < 1.0) return vec3(0.84, 0.49, 0.35);
	if (swatch < 2.0) return vec3(0.42, 0.76, 0.68);
	if (swatch < 3.0) return vec3(0.85, 0.71, 0.44);
	return vec3(0.68, 0.59, 0.78);
}

vec3 crowd_light(vec3 normal) {
	float key = max(0.0, dot(normal, vec3(0.38, 0.83, 0.41)));
	return vec3(0.67, 0.73, 0.83) + key * vec3(0.39, 0.29, 0.16);
}

vec3 natural_hair(float seed) {
	if (seed < 0.38) return vec3(0.075, 0.055, 0.05);
	if (seed < 0.68) return vec3(0.18, 0.105, 0.07);
	if (seed < 0.83) return vec3(0.32, 0.20, 0.12);
	if (seed < 0.91) return vec3(0.70, 0.52, 0.28);
	if (seed < 0.96) return vec3(0.47, 0.21, 0.10);
	return vec3(0.62, 0.61, 0.56);
}
