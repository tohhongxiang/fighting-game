float bristle(float across, float count) {
	float spot = across * count;
	float wide = fract(sin(floor(spot) * 91.7) * 4375.85) * (1.0 - pow(abs(fract(spot) * 2.0 - 1.0), 3.0));
	float fine = fract(sin(floor(spot * 3.0) * 37.3) * 2917.1) * (1.0 - pow(abs(fract(spot * 3.0) * 2.0 - 1.0), 3.0));
	return mix(wide, fine, 0.4);
}
