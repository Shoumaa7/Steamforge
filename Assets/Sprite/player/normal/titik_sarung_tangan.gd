extends RefCounted

# Offset pusat segitiga biru dari tengah frame 320 x 320, dalam urutan SpriteFrames.
# Saat tertutup senjata, gunakan koordinat sarung tangan dari rig tombak dan capit.
const POSISI := {
	&"idle": [
		Vector2(-20, 62), Vector2(-20, 62), Vector2(-20, 62), Vector2(-21, 62),
		Vector2(-21, 62), Vector2(-21, 62), Vector2(-22, 62), Vector2(-22, 63),
		Vector2(-22, 62), Vector2(-22, 62), Vector2(-23, 62), Vector2(-23, 63),
		Vector2(-23, 62), Vector2(-23, 62), Vector2(-24, 62), Vector2(-24, 62),
		Vector2(-24, 62), Vector2(-24, 62), Vector2(-24, 62), Vector2(-24, 62),
		Vector2(-24, 62), Vector2(-24, 61), Vector2(-24, 61), Vector2(-24, 61),
		Vector2(-24, 61), Vector2(-23, 61), Vector2(-23, 61), Vector2(-23, 61),
		Vector2(-23, 60), Vector2(-22, 60), Vector2(-22, 60), Vector2(-22, 60),
		Vector2(-21, 60), Vector2(-21, 60), Vector2(-21, 60), Vector2(-21, 60),
		Vector2(-20, 60), Vector2(-20, 60), Vector2(-20, 60), Vector2(-20, 60),
		Vector2(-20, 60), Vector2(-20, 60), Vector2(-19, 60), Vector2(-20, 61),
		Vector2(-20, 61), Vector2(-20, 61), Vector2(-20, 61), Vector2(-20, 61),
	],
	&"jalan": [
		Vector2(-39, 47), Vector2(-39, 48), Vector2(-38, 49), Vector2(-37, 50),
		Vector2(-36, 52), Vector2(-33, 53), Vector2(-31, 54), Vector2(-28, 55),
		Vector2(-25, 56), Vector2(-22, 56), Vector2(-18, 56), Vector2(-14, 56),
		Vector2(-10, 54), Vector2(-6, 53), Vector2(-2, 51), Vector2(2, 49),
		Vector2(5, 46), Vector2(8, 44), Vector2(12, 42), Vector2(14, 40),
		Vector2(17, 38), Vector2(19, 38), Vector2(20, 37), Vector2(22, 37),
		Vector2(23, 37), Vector2(24, 38), Vector2(25, 39), Vector2(26, 40),
		Vector2(26, 41), Vector2(25, 43), Vector2(24, 45), Vector2(22, 46),
		Vector2(20, 47), Vector2(17, 48), Vector2(14, 49), Vector2(10, 50),
		Vector2(5, 50), Vector2(0, 50), Vector2(-6, 50), Vector2(-11, 49),
		Vector2(-16, 48), Vector2(-21, 48), Vector2(-26, 47), Vector2(-30, 46),
		Vector2(-33, 46), Vector2(-36, 46), Vector2(-38, 46), Vector2(-39, 46),
	],
	&"lompat": [
		Vector2(15, 43), Vector2(22, 26), Vector2(23, 15), Vector2(22, 7),
		Vector2(22, -2), Vector2(22, -11), Vector2(22, -19), Vector2(21, -25),
		Vector2(20, -29), Vector2(20, -30), Vector2(20, -30), Vector2(20, -27),
		Vector2(20, -24), Vector2(20, -20), Vector2(20, -16), Vector2(20, -12),
		Vector2(20, -7), Vector2(20, -1), Vector2(18, 9), Vector2(13, 20),
		Vector2(7, 31), Vector2(0, 41), Vector2(-5, 49), Vector2(-8, 56),
		Vector2(-10, 64), Vector2(-13, 70), Vector2(-18, 74), Vector2(-20, 76),
		Vector2(-21, 75), Vector2(-21, 74), Vector2(-21, 71), Vector2(-21, 69),
		Vector2(-20, 66), Vector2(-20, 64), Vector2(-20, 62), Vector2(-20, 61),
	],
	&"tombak": [
		Vector2(-19, 62), Vector2(-19, 61), Vector2(-19, 60), Vector2(-20, 59),
		Vector2(-20, 57), Vector2(-20, 55), Vector2(-20, 52), Vector2(-20, 50),
		Vector2(-20, 48), Vector2(-20, 47), Vector2(-20, 45), Vector2(-19, 43),
		Vector2(-19, 42), Vector2(-19, 41), Vector2(-18, 40), Vector2(-18, 40),
		Vector2(-18, 40), Vector2(-18, 40), Vector2(-18, 40), Vector2(-18, 40),
		Vector2(-18, 40), Vector2(-12, 41), Vector2(-1, 42), Vector2(14, 40),
		Vector2(28, 34), Vector2(38, 27), Vector2(43, 24), Vector2(43, 23),
		Vector2(43, 23), Vector2(42, 24), Vector2(41, 24), Vector2(39, 25),
		Vector2(36, 27), Vector2(32, 30), Vector2(26, 33), Vector2(21, 37),
		Vector2(15, 41), Vector2(8, 45), Vector2(1, 50), Vector2(-5, 53),
		Vector2(-9, 56), Vector2(-13, 59), Vector2(-17, 61), Vector2(-18, 62),
		Vector2(-18, 62), Vector2(-19, 62), Vector2(-19, 62), Vector2(-19, 62),
	],
	&"tembak": [
		Vector2(-19, 62), Vector2(-19, 62), Vector2(-19, 62), Vector2(-18, 61),
		Vector2(-15, 60), Vector2(-11, 57), Vector2(-8, 55), Vector2(-4, 53),
		Vector2(0, 51), Vector2(5, 49), Vector2(9, 46), Vector2(13, 44),
		Vector2(17, 41), Vector2(22, 38), Vector2(25, 35), Vector2(28, 32),
		Vector2(31, 30), Vector2(32, 28), Vector2(33, 26), Vector2(34, 25),
		Vector2(34, 24), Vector2(35, 24), Vector2(35, 24), Vector2(23, 26),
		Vector2(7, 30), Vector2(6, 33), Vector2(8, 36), Vector2(11, 37),
		Vector2(13, 38), Vector2(14, 39), Vector2(14, 40), Vector2(14, 42),
		Vector2(13, 44), Vector2(11, 46), Vector2(8, 49), Vector2(5, 51),
		Vector2(1, 54), Vector2(-3, 56), Vector2(-7, 58), Vector2(-11, 60),
		Vector2(-14, 61), Vector2(-16, 61), Vector2(-18, 62), Vector2(-19, 62),
		Vector2(-19, 62), Vector2(-19, 62), Vector2(-19, 62), Vector2(-19, 62),
	],
}


static func untuk_frame(animasi: StringName, frame: int) -> Vector2:
	var titik: Array = POSISI.get(animasi, POSISI[&"idle"])
	return titik[clampi(frame, 0, titik.size() - 1)]
