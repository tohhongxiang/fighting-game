extends RefCounted

enum { HIPS, TURN, CHEST, GRIP, BLADE, LEFT, LOOK }

const IDLE := [Vector3(0, 1.1, -0.02), Vector3(3, -28, 0), Vector3(4, -6, 0), Vector3(-0.4, -0.78, 0.12), Vector3(-58, -23, 270), Vector3(0.31, -0.84, 0.08), Vector3(0, 2, 0)]
const RUN := [Vector3(0, 1.06, 0.1), Vector3(17, 0, 0), Vector3(12, 0, 0), Vector3(-0.46, -0.6, -0.14), Vector3(-158, -9, 262), Vector3(0.34, -0.5, 0.12), Vector3(0, -8, 0)]
const AIM := [Vector3(0, 1.08, -0.03), Vector3(2, 32, 0), Vector3(-2, 26, 0), Vector3(-0.3, 0.02, 0.76), Vector3(0, 0, 270), Vector3(0.36, -0.62, -0.12), Vector3(0, 0, 0)]
const GUARD := {left = Vector3(0.13, 6, 0.17), right = Vector3(-0.17, -48, -0.17)}

const CLIPS := {
	swing0 = {
		cut = [3, 9], pace = 0.6, lean = 0.5,
		keys = [
			[0, Vector3(0, 0.98, -0.05), Vector3(10, -40, 4), Vector3(8, -30, 0), Vector3(-0.46, -0.56, -0.12), Vector3(-158, -14, 400), Vector3(0.3, -0.35, 0.36), Vector3(0, 4, 0)],
			[2.5, Vector3(-0.08, 0.88, -0.02), Vector3(18, -58, 8), Vector3(12, -40, 0), Vector3(-0.46, -0.55, -0.2), Vector3(-176, -17, 398), Vector3(0.22, -0.2, 0.52), Vector3(0, 0, 0)],
			[4, Vector3(-0.05, 0.86, 0.1), Vector3(18, -18, 4), Vector3(10, -26, 0), Vector3(-0.42, -0.5, 0.34), Vector3(-118, -15, 398), Vector3(0.36, -0.3, 0.3), Vector3(0, 0, 0)],
			[5, Vector3(0, 0.88, 0.18), Vector3(14, 12, -2), Vector3(6, -6, 0), Vector3(-0.22, -0.34, 0.66), Vector3(-58, -6, 402), Vector3(0.45, -0.4, 0.05), Vector3(0, 2, 0)],
			[6, Vector3(0.05, 0.94, 0.24), Vector3(6, 32, -6), Vector3(-2, 14, 0), Vector3(0.0, -0.08, 0.76), Vector3(6, 14, 408), Vector3(0.45, -0.5, -0.15), Vector3(0, 6, 0)],
			[7, Vector3(0.09, 1.02, 0.25), Vector3(-1, 44, -8), Vector3(-6, 26, 0), Vector3(0.2, 0.14, 0.62), Vector3(74, 34, 414), Vector3(0.42, -0.55, -0.28), Vector3(0, 8, 0)],
			[9, Vector3(0.12, 1.06, 0.23), Vector3(-4, 52, -9), Vector3(-8, 34, 0), Vector3(0.32, 0.24, 0.42), Vector3(124, 46, 420), Vector3(0.4, -0.58, -0.32), Vector3(0, 8, 0)],
			[13, Vector3(0.13, 1.05, 0.22), Vector3(-3, 54, -8), Vector3(-7, 36, 0), Vector3(0.34, 0.24, 0.36), Vector3(138, 46, 424), Vector3(0.4, -0.58, -0.3), Vector3(0, 6, 0)],
			[24, Vector3(0.1, 1.02, 0.16), Vector3(3, 44, -5), Vector3(0, 28, 0), Vector3(0.28, 0.1, 0.42), Vector3(120, 38, 424), Vector3(0.38, -0.56, -0.16), Vector3(0, 4, 0)],
		],
		steps = [["left", 1, 6, Vector3(0.16, 12, 0.72), 0.16], ["right", 2, 9, Vector3(-0.2, -40, -0.42), 0.1]],
	},
	swing1 = {
		cut = [3, 9], pace = 0.6, lean = 0.4,
		keys = [
			[0, Vector3(0.13, 1.02, 0.2), Vector3(0, 56, -8), Vector3(-2, 38, 0), Vector3(0.34, 0.2, 0.34), Vector3(140, 38, 440), Vector3(0.4, -0.55, -0.28), Vector3(0, 4, 0)],
			[2.5, Vector3(0.14, 0.92, 0.1), Vector3(8, 62, -4), Vector3(8, 42, 0), Vector3(0.38, 0.0, 0.3), Vector3(156, 14, 510), Vector3(0.36, -0.5, -0.2), Vector3(0, 0, 0)],
			[4, Vector3(0.06, 0.86, 0.14), Vector3(13, 26, 2), Vector3(8, 22, 0), Vector3(0.24, -0.16, 0.56), Vector3(104, 4, 534), Vector3(0.36, -0.42, 0.16), Vector3(0, 0, 0)],
			[5, Vector3(-0.01, 0.85, 0.2), Vector3(13, -4, 6), Vector3(6, -4, 0), Vector3(0.08, -0.18, 0.74), Vector3(48, 1, 540), Vector3(0.42, -0.4, 0.2), Vector3(0, 0, 0)],
			[6, Vector3(-0.07, 0.86, 0.23), Vector3(10, -34, 8), Vector3(4, -22, 0), Vector3(-0.14, -0.16, 0.78), Vector3(-16, 2, 542), Vector3(0.48, -0.35, 0.14), Vector3(0, 0, 0)],
			[7, Vector3(-0.11, 0.89, 0.23), Vector3(6, -62, 8), Vector3(2, -34, 0), Vector3(-0.36, -0.14, 0.62), Vector3(-84, 5, 544), Vector3(0.5, -0.3, 0.05), Vector3(0, 0, 0)],
			[9, Vector3(-0.14, 0.93, 0.2), Vector3(4, -92, 6), Vector3(2, -42, 0), Vector3(-0.52, -0.16, 0.38), Vector3(-150, 8, 546), Vector3(0.5, -0.3, -0.02), Vector3(0, 0, 0)],
			[13, Vector3(-0.15, 0.95, 0.17), Vector3(4, -106, 4), Vector3(3, -44, 0), Vector3(-0.54, -0.2, 0.26), Vector3(-176, 7, 546), Vector3(0.46, -0.36, 0), Vector3(0, 0, 0)],
			[24, Vector3(-0.1, 0.99, 0.1), Vector3(5, -90, 3), Vector3(4, -34, 0), Vector3(-0.52, -0.34, 0.2), Vector3(-166, -4, 542), Vector3(0.42, -0.5, 0.04), Vector3(0, 0, 0)],
		],
		steps = [["right", 1, 6, Vector3(-0.22, -30, 0.62), 0.16], ["left", 4, 10, Vector3(0.12, -60, -0.34), 0.14]],
	},
	swing2 = {
		cut = [4.5, 11], pace = 0.6, lean = 0.3, air = [2.5, 8.5], left = Vector3(0.13, -0.62, 0.34), right = Vector3(-0.13, -0.56, -0.3),
		keys = [
			[0, Vector3(-0.14, 0.92, 0.16), Vector3(8, -112, 4), Vector3(6, -44, 0), Vector3(-0.54, -0.24, 0.24), Vector3(-184, 4, 546), Vector3(0.3, -0.36, 0.3), Vector3(0, 0, 0)],
			[2, Vector3(-0.12, 0.84, 0.1), Vector3(12, -150, 6), Vector3(8, -40, 0), Vector3(-0.5, -0.24, 0.32), Vector3(-226, 6, 552), Vector3(0.2, -0.3, 0.4), Vector3(0, 0, 0.3)],
			[4, Vector3(-0.06, 1.24, 0.06), Vector3(2, -236, 4), Vector3(-2, -30, 0), Vector3(-0.38, 0.1, 0.4), Vector3(-304, 34, 575), Vector3(0.1, 0.05, 0.4), Vector3(0, -4, 0.8)],
			[6, Vector3(0, 1.62, 0.08), Vector3(-12, -322, 0), Vector3(-16, -16, 0), Vector3(-0.12, 0.42, 0.12), Vector3(-352, 98, 612), Vector3(0.05, 0.35, 0.1), Vector3(0, -8, 1)],
			[7.4, Vector3(0, 1.56, 0.14), Vector3(-2, -356, 0), Vector3(-10, -8, 0), Vector3(-0.06, 0.46, 0.2), Vector3(-360, 112, 630), Vector3(0.05, 0.35, 0.1), Vector3(0, -14, 1)],
			[8.4, Vector3(0, 1.3, 0.22), Vector3(18, -366, 0), Vector3(12, 0, 0), Vector3(-0.02, 0.2, 0.68), Vector3(-360, 58, 630), Vector3(0.05, 0.1, 0.5), Vector3(0, -14, 1)],
			[9, Vector3(0, 1.06, 0.27), Vector3(24, -372, 0), Vector3(16, 4, 0), Vector3(0.0, -0.16, 0.74), Vector3(-360, 16, 630), Vector3(0.05, -0.2, 0.5), Vector3(0, -10, 1)],
			[10, Vector3(0, 0.8, 0.3), Vector3(26, -376, 0), Vector3(18, 6, 0), Vector3(0.0, -0.56, 0.5), Vector3(-359, -16, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, -2, 1)],
			[12, Vector3(0, 0.7, 0.28), Vector3(25, -378, 0), Vector3(16, 6, 0), Vector3(0.02, -0.64, 0.44), Vector3(-357, -13, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, 6, 1)],
			[18, Vector3(0, 0.74, 0.24), Vector3(22, -380, 0), Vector3(12, 4, 0), Vector3(-0.02, -0.62, 0.44), Vector3(-359, -14, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, 8, 1)],
			[34, Vector3(0, 0.95, 0.1), Vector3(14, -384, 0), Vector3(10, 0, 0), Vector3(-0.2, -0.62, 0.36), Vector3(-376, -22, 630), Vector3(0.2, -0.5, 0.36), Vector3(0, 4, 0.2)],
		],
		steps = [["left", 6.5, 9, Vector3(0.16, 8, 0.66), 0], ["right", 7, 10, Vector3(-0.18, -30, -0.5), 0]],
	},
	charge = {
		pace = 0.28, lean = 0.3, shiver = true,
		keys = [
			[0, Vector3(-0.05, 0.96, -0.06), Vector3(10, -50, 4), Vector3(6, -32, 0), Vector3(-0.4, -0.42, -0.02), Vector3(-172, 6, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 0.4)],
			[12, Vector3(-0.1, 0.84, -0.14), Vector3(16, -64, 6), Vector3(12, -36, 0), Vector3(-0.32, -0.3, 0.02), Vector3(-176, 14, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 1)],
			[46, Vector3(-0.12, 0.72, -0.2), Vector3(22, -72, 7), Vector3(16, -40, 0), Vector3(-0.32, -0.26, 0.0), Vector3(-184, 20, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 2, 1)],
			[80, Vector3(-0.12, 0.7, -0.22), Vector3(23, -74, 7), Vector3(17, -40, 0), Vector3(-0.32, -0.26, 0.0), Vector3(-186, 22, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 2, 1)],
		],
		steps = [["left", 1, 8, Vector3(0.2, 10, 0.46), 0.1], ["right", 5, 12, Vector3(-0.2, -60, -0.46), 0.1]],
	},
	swing3 = {
		cut = [2, 8], pace = 0.7, lean = 0.4, air = [1, 6.6], high = 1.5, left = Vector3(0.14, -0.6, 0.42), right = Vector3(-0.14, -0.5, -0.42),
		keys = [
			[0, Vector3(-0.1, 0.78, -0.1), Vector3(20, -66, 6), Vector3(14, -38, 0), Vector3(-0.34, -0.28, 0.0), Vector3(-184, 20, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 1)],
			[1.6, Vector3(0, 1.3, -0.04), Vector3(-6, -40, 4), Vector3(-10, -26, 0), Vector3(-0.3, 0.12, -0.02), Vector3(-184, 46, 450), Vector3(0.1, 0.1, 0.1), Vector3(0, -4, 1)],
			[3.6, Vector3(0, 1.72, 0.06), Vector3(-22, -8, 0), Vector3(-22, -8, 0), Vector3(-0.08, 0.5, -0.02), Vector3(-180, 78, 450), Vector3(0.1, 0.4, 0.1), Vector3(0, -12, 1)],
			[5.2, Vector3(0, 1.62, 0.16), Vector3(2, 2, 0), Vector3(-6, 0, 0), Vector3(-0.04, 0.5, 0.32), Vector3(-180, 112, 450), Vector3(0.1, 0.4, 0.3), Vector3(0, -16, 1)],
			[6.2, Vector3(0, 1.24, 0.24), Vector3(26, 6, 0), Vector3(18, 4, 0), Vector3(0, 0.06, 0.76), Vector3(-180, 162, 450), Vector3(0.1, 0.0, 0.5), Vector3(0, -12, 1)],
			[7, Vector3(0, 0.84, 0.28), Vector3(30, 8, 0), Vector3(20, 6, 0), Vector3(0, -0.5, 0.56), Vector3(-180, 192, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, -2, 1)],
			[9, Vector3(0, 0.62, 0.26), Vector3(30, 10, 0), Vector3(18, 6, 0), Vector3(0.02, -0.66, 0.42), Vector3(-180, 190, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, 8, 1)],
			[20, Vector3(0, 0.66, 0.24), Vector3(27, 10, 0), Vector3(14, 6, 0), Vector3(0.02, -0.64, 0.42), Vector3(-180, 191, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, 10, 1)],
			[44, Vector3(0, 0.98, 0.08), Vector3(12, -10, 0), Vector3(8, -4, 0), Vector3(-0.26, -0.6, 0.34), Vector3(-196, 202, 450), Vector3(0.2, -0.5, 0.36), Vector3(0, 4, 0.2)],
		],
		steps = [["left", 5, 7, Vector3(0.17, 10, 0.7), 0], ["right", 5.4, 7.4, Vector3(-0.18, -34, -0.56), 0]],
	},
	roll = {
		pace = 0.42, lean = 0.0, air = [1.5, 17], left = Vector3(0.12, -0.34, 0.36), right = Vector3(-0.12, -0.3, 0.3),
		keys = [
			[0, Vector3(0, 0.94, 0.05), Vector3(24, 0, 0), Vector3(16, 0, 0), Vector3(-0.42, -0.5, 0.16), Vector3(-112, -4, 270), Vector3(0.3, -0.2, 0.5), Vector3(0, 10, 0)],
			[3, Vector3(0, 0.8, 0.12), Vector3(66, 0, 0), Vector3(30, 0, 0), Vector3(-0.42, -0.3, 0.36), Vector3(-104, 4, 250), Vector3(0.24, 0.0, 0.6), Vector3(0, 30, 0)],
			[7, Vector3(0, 0.62, 0.1), Vector3(140, 0, 0), Vector3(48, 0, 0), Vector3(-0.44, -0.4, 0.3), Vector3(-98, 5, 180), Vector3(0.16, -0.42, 0.42), Vector3(0, 40, 0)],
			[11, Vector3(0, 0.46, 0.02), Vector3(226, 0, 0), Vector3(52, 0, 0), Vector3(-0.44, -0.44, 0.28), Vector3(-98, 6, 90), Vector3(0.16, -0.46, 0.4), Vector3(0, 40, 0)],
			[15, Vector3(0, 0.5, -0.04), Vector3(308, 0, 0), Vector3(44, 0, 0), Vector3(-0.46, -0.48, 0.2), Vector3(-104, 4, 0), Vector3(0.2, -0.46, 0.36), Vector3(0, 20, 0)],
			[19, Vector3(0, 0.72, 0.02), Vector3(362, 0, 0), Vector3(28, 0, 0), Vector3(-0.48, -0.56, 0.05), Vector3(-130, -2, -60), Vector3(0.3, -0.5, 0.26), Vector3(0, 0, 0)],
			[24, Vector3(0, 0.98, 0.08), Vector3(380, 0, 0), Vector3(14, 0, 0), Vector3(-0.47, -0.6, -0.08), Vector3(-150, -7, -95), Vector3(0.34, -0.5, 0.2), Vector3(0, -6, 0)],
		],
		steps = [["left", 14.5, 18, Vector3(0.1, 0, 0.42), 0], ["right", 17.5, 23, Vector3(-0.1, 0, 0.5), 0.06]],
	},
	hurt = {
		pace = 0.8, lean = 0.6,
		keys = [
			[0, Vector3(0, 1.0, -0.1), Vector3(-6, -24, 4), Vector3(-10, -14, 4), Vector3(-0.5, -0.4, 0.2), Vector3(-70, -6, 270), Vector3(0.5, -0.2, 0.3), Vector3(0, -10, 0)],
			[3, Vector3(0.03, 0.94, -0.3), Vector3(-20, -34, 10), Vector3(-26, -22, 10), Vector3(-0.6, -0.16, 0.34), Vector3(-82, 14, 270), Vector3(0.6, 0.06, 0.28), Vector3(0, -24, 0)],
			[7, Vector3(0.02, 0.88, -0.26), Vector3(6, -36, 4), Vector3(16, -16, 2), Vector3(-0.5, -0.46, 0.26), Vector3(-76, -12, 270), Vector3(0.36, -0.34, 0.36), Vector3(0, 16, 0)],
			[18, Vector3(0, 1.02, -0.08), Vector3(8, -30, 0), Vector3(8, -8, 0), Vector3(-0.44, -0.62, 0.18), Vector3(-64, -24, 270), Vector3(0.34, -0.66, 0.16), Vector3(0, 4, 0)],
		],
		steps = [["right", 1, 6, Vector3(-0.2, -50, -0.52), 0.1], ["left", 5, 11, Vector3(0.16, 4, 0.06), 0.06]],
	},
	death = {
		pace = 0.6, lean = 0.0, limp = true,
		keys = [
			[0, Vector3(0, 1.0, -0.1), Vector3(-8, -20, 4), Vector3(-14, -10, 4), Vector3(-0.46, -0.3, 0.3), Vector3(-70, 0, 270), Vector3(0.5, -0.2, 0.3), Vector3(0, -16, 0)],
			[5, Vector3(0.02, 0.98, -0.26), Vector3(-20, -30, 8), Vector3(-28, -20, 8), Vector3(-0.62, 0.0, 0.3), Vector3(-80, 20, 270), Vector3(0.62, 0.1, 0.24), Vector3(0, -28, 0)],
			[14, Vector3(0.02, 0.9, -0.3), Vector3(2, -24, 2), Vector3(18, -10, 2), Vector3(-0.32, -0.62, 0.24), Vector3(-70, -20, 270), Vector3(0.2, -0.46, 0.3), Vector3(0, 30, 0)],
			[24, Vector3(0, 0.6, -0.22), Vector3(-6, -18, 0), Vector3(20, -6, 0), Vector3(-0.32, -0.7, 0.22), Vector3(-70, -20, 270), Vector3(0.18, -0.5, 0.3), Vector3(0, 34, 0)],
			[30, Vector3(0, 0.52, -0.2), Vector3(4, -14, 0), Vector3(30, -4, 0), Vector3(-0.3, -0.74, 0.18), Vector3(-70, -20, 270), Vector3(0.2, -0.56, 0.3), Vector3(0, 42, 0)],
			[46, Vector3(0, 0.53, -0.18), Vector3(8, -12, 2), Vector3(30, -4, 0), Vector3(-0.3, -0.72, 0.2), Vector3(-70, -20, 270), Vector3(0.22, -0.6, 0.3), Vector3(0, 44, 0)],
			[60, Vector3(0.06, 0.36, 0.02), Vector3(58, -16, 6), Vector3(16, -8, 0), Vector3(-0.4, -0.1, 0.5), Vector3(-70, 0, 270), Vector3(0.42, 0.02, 0.5), Vector3(0, 20, 0)],
			[66, Vector3(0.08, 0.17, 0.08), Vector3(86, -18, 4), Vector3(4, -10, 0), Vector3(-0.44, 0.24, 0.16), Vector3(-70, 0, 270), Vector3(0.5, 0.3, 0.14), Vector3(60, 0, 0)],
			[72, Vector3(0.08, 0.19, 0.08), Vector3(84, -18, 4), Vector3(2, -10, 0), Vector3(-0.44, 0.24, 0.16), Vector3(-70, 0, 270), Vector3(0.5, 0.3, 0.14), Vector3(60, 0, 0)],
			[84, Vector3(0.08, 0.17, 0.08), Vector3(86, -18, 4), Vector3(3, -10, 0), Vector3(-0.44, 0.24, 0.15), Vector3(-70, 0, 270), Vector3(0.5, 0.3, 0.13), Vector3(62, 0, 0)],
		],
		steps = [["right", 1, 7, Vector3(-0.2, -40, -0.5), 0.1], ["left", 8, 16, Vector3(0.16, -4, -0.3), 0.08]],
	},
	vault = {
		cut = [22, 30], pace = 0.35, lean = 0.0, air = [1, 31], left = Vector3(0.14, -0.66, 0.36), right = Vector3(-0.14, -0.5, -0.36),
		keys = [
			[0, Vector3(0, 1.0, 0), Vector3(20, -30, 0), Vector3(12, -20, 0), Vector3(-0.4, -0.4, 0.0), Vector3(-180, 20, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, -10, 0.6)],
			[10, Vector3(0, 1.1, 0), Vector3(-6, -14, 0), Vector3(-14, -10, 0), Vector3(-0.1, 0.44, 0.0), Vector3(-180, 60, 450), Vector3(0.1, 0.4, 0.1), Vector3(0, 0, 1)],
			[24, Vector3(0, 1.1, 0), Vector3(4, -6, 0), Vector3(-18, -4, 0), Vector3(-0.06, 0.5, 0.06), Vector3(-180, 70, 450), Vector3(0.1, 0.4, 0.1), Vector3(0, 20, 1)],
			[30, Vector3(0, 0.9, 0.1), Vector3(36, 4, 0), Vector3(24, 4, 0), Vector3(0, -0.34, 0.64), Vector3(-180, 190, 450), Vector3(0.1, -0.4, 0.4), Vector3(0, 20, 1)],
		],
		steps = [],
	},
	land = {
		pace = 0.3, lean = 0.0, air = [0, 26], left = Vector3(0.14, -0.6, 0.3), right = Vector3(-0.14, -0.44, 0.2),
		keys = [
			[0, Vector3(0, 1.0, 0), Vector3(-10, -20, 0), Vector3(0, -10, 0), Vector3(-0.4, -0.2, 0.4), Vector3(-60, 10, 270), Vector3(0.5, 0, 0.2), Vector3(0, 10, 0)],
			[14, Vector3(0, 1.1, 0), Vector3(8, -26, 0), Vector3(14, -10, 0), Vector3(-0.5, -0.2, 0.2), Vector3(-90, 10, 270), Vector3(0.5, 0.1, 0.2), Vector3(0, 10, 0)],
			[27, Vector3(0, 0.8, 0), Vector3(20, -30, 0), Vector3(14, -10, 0), Vector3(-0.48, -0.46, 0.2), Vector3(-80, -6, 270), Vector3(0.4, -0.3, 0.4), Vector3(0, -10, 0)],
			[32, Vector3(0, 0.74, 0), Vector3(24, -30, 0), Vector3(14, -10, 0), Vector3(-0.46, -0.5, 0.2), Vector3(-76, -14, 270), Vector3(0.36, -0.4, 0.4), Vector3(0, -10, 0)],
		],
		steps = [["left", 24, 30, Vector3(0.18, 10, 0.26), 0], ["right", 25, 30, Vector3(-0.2, -40, -0.24), 0]],
	},
}


static func rest(pose: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 7:
		out.append(_scaled(i, pose[i]))
	return out


static func sample(title: String, age: float) -> Array[Vector3]:
	var keys: Array = CLIPS[title].keys
	var last := keys.size() - 1
	var t := clampf(age, keys[0][0], keys[last][0])
	var i := 0
	while i < last - 1 and t > keys[i + 1][0]:
		i += 1
	var from: float = keys[i][0]
	var span: float = keys[i + 1][0] - from
	var before: Array = keys[maxi(i - 1, 0)]
	var after: Array = keys[mini(i + 2, last)]
	var early: float = before[0] - from if i > 0 else -span
	var late: float = after[0] - from if i + 2 <= last else span * 2.0
	var out: Array[Vector3] = []
	for k in 7:
		out.append(_scaled(k, keys[i][k + 1].cubic_interpolate_in_time(keys[i + 1][k + 1], before[k + 1], after[k + 1], (t - from) / span, span, early, late)))
	return out


static func _scaled(channel: int, v: Vector3) -> Vector3:
	if channel in [TURN, CHEST, BLADE]:
		return v * (PI / 180.0)
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), v.z) if channel == LOOK else v
