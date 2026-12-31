extends RefCounted

const TALL := 1.1

enum { HIPS, TURN, CHEST, GRIP, BLADE, LEFT, LOOK }

const IDLE := [Vector3(-0.05, 1.06, -0.04), Vector3(4, -30, 3), Vector3(2, -10, -3), Vector3(-0.06, -0.46, 0.4), Vector3(-34, 54, 270), Vector3(0.36, -0.78, 0.1), Vector3(0, 6, 1)]
const RUN := [Vector3(0, 1.16, 0.04), Vector3(18, -8, 0), Vector3(4, -8, 0), Vector3(-0.06, -0.37, 0.47), Vector3(-36, 60, 270), Vector3(0.27, -0.46, 0.12), Vector3(0, 3, 1)]
const BRAKE := [Vector3(0.02, -0.17, 0), Vector3(0, -8, 0), Vector3(8, -6, 0), Vector3(0.02, -0.03, 0.04), Vector3(0, -10, 0), Vector3(0.2, 0.3, 0.1), Vector3(0, 6, 0)]
const AIM := [Vector3(-0.02, 1.03, -0.03), Vector3(7, -28, 0), Vector3(5, -14, 0), Vector3(-0.19, 0.0, 0.13), Vector3(0, 0, 270), Vector3(0.36, -0.62, -0.12), Vector3(0, 3, 1)]
const GUARD := {left = Vector3(0.22, 8, 0.36), right = Vector3(-0.28, -58, -0.32)}
const LEAD := [1.6, 1.6, 1.0, 0.4, 0.0, 0.4, 2.0]

const CLIPS := {
	swing0 = {
		cut = [4, 12], swish = 0.5, pace = 0.55,
		keys = [
			[0, Vector3(-0.03, 1.0, -0.04), Vector3(4, -34, 3), Vector3(0, -16, 0), Vector3(-0.18, -0.34, 0.36), Vector3(-36, 70, 270), Vector3(0.2, -0.4, 0.36), Vector3(0, 4, 1)],
			[3.5, Vector3(-0.12, 0.86, -0.22), Vector3(4, -62, 8), Vector3(-6, -36, 4), Vector3(-0.3, 0.06, 0.26), Vector3(-40, 146, 272), Vector3(0.1, -0.22, 0.5), Vector3(0, 0, 1)],
			[5.5, Vector3(-0.07, 0.82, -0.02), Vector3(12, -36, 6), Vector3(2, -34, 0), Vector3(-0.4, 0.19, 0.44), Vector3(-55, 124, 280), Vector3(0.2, -0.26, 0.42), Vector3(0, -2, 1)],
			[7, Vector3(0, 0.82, 0.22), Vector3(22, 6, 0), Vector3(12, -10, 0), Vector3(-0.18, 0.02, 0.7), Vector3(-18, 72, 298), Vector3(0.3, -0.36, 0.3), Vector3(0, -2, 1)],
			[8, Vector3(0.04, 0.82, 0.36), Vector3(26, 30, -4), Vector3(16, 10, 0), Vector3(0.04, -0.24, 0.74), Vector3(12, 8, 312), Vector3(0.4, -0.4, 0.2), Vector3(0, -4, 1)],
			[9.2, Vector3(0.08, 0.8, 0.4), Vector3(26, 46, -6), Vector3(16, 24, -2), Vector3(0.24, -0.42, 0.58), Vector3(58, -14, 322), Vector3(0.62, -0.4, -0.02), Vector3(0, -4, 1)],
			[12, Vector3(0.14, 0.76, 0.46), Vector3(26, 61, -10), Vector3(15, 38, -4), Vector3(0.32, -0.46, 0.46), Vector3(110, -17, 319), Vector3(0.74, -0.3, -0.14), Vector3(0, -2, 0.9)],
			[17, Vector3(0.11, 0.85, 0.28), Vector3(15, 50, -6), Vector3(7, 29, -2), Vector3(0.32, -0.46, 0.46), Vector3(103, -13, 312), Vector3(0.66, -0.46, -0.1), Vector3(0, 0, 0.9)],
			[30, Vector3(0.05, 1.0, 0.16), Vector3(8, 16, -2), Vector3(2, 8, 0), Vector3(0.06, -0.48, 0.42), Vector3(24, -16, 280), Vector3(0.46, -0.67, 0.06), Vector3(0, 4, 1)],
		],
		steps = [["left", 2.5, 8, Vector3(0.24, 12, 0.92), 0.16], ["right", 7.5, 12, Vector3(-0.24, -42, -0.4), 0.06]],
	},
	swing1 = {
		cut = [4, 12], swish = 0.55, pace = 0.55,
		keys = [
			[0, Vector3(0.13, 0.82, 0.34), Vector3(18, 58, -8), Vector3(9, 36, -3), Vector3(0.33, -0.42, 0.44), Vector3(116, -12, 660), Vector3(0.6, -0.5, -0.07), Vector3(0, 2, 0.6)],
			[3.5, Vector3(0.18, 0.76, 0.02), Vector3(12, 66, -6), Vector3(12, 40, -4), Vector3(0.26, -0.2, 0.4), Vector3(168, 58, 560), Vector3(0.5, -0.4, 0.2), Vector3(0, 0, 0.3)],
			[5.5, Vector3(0.12, 0.7, 0.12), Vector3(20, 36, 0), Vector3(14, 38, 0), Vector3(0.28, -0.16, 0.48), Vector3(132, 30, 544), Vector3(0.4, -0.4, 0.3), Vector3(0, 0, 0.8)],
			[7, Vector3(0.02, 0.7, 0.28), Vector3(22, 0, 6), Vector3(10, 8, 0), Vector3(0.08, -0.2, 0.72), Vector3(62, 4, 540), Vector3(0.4, -0.36, 0.3), Vector3(0, 0, 1)],
			[8, Vector3(-0.06, 0.74, 0.38), Vector3(18, -36, 10), Vector3(6, -16, 0), Vector3(-0.14, -0.18, 0.78), Vector3(-16, 0, 542), Vector3(0.5, -0.36, 0.3), Vector3(0, 0, 0.8)],
			[9.2, Vector3(-0.12, 0.8, 0.4), Vector3(12, -62, 10), Vector3(4, -30, 0), Vector3(-0.4, -0.14, 0.62), Vector3(-112, 4, 544), Vector3(0.62, -0.42, 0.12), Vector3(0, 0, 0.2)],
			[12, Vector3(-0.2, 0.8, 0.45), Vector3(11, -92, 11), Vector3(6, -40, 0), Vector3(-0.48, -0.18, 0.46), Vector3(-152, 14, 546), Vector3(0.62, -0.46, 0.02), Vector3(0, 0, 0)],
			[17, Vector3(-0.15, 0.87, 0.25), Vector3(7, -86, 5), Vector3(4, -33, 0), Vector3(-0.46, -0.22, 0.44), Vector3(-166, 10, 546), Vector3(0.72, -0.36, 0), Vector3(0, 0, 0)],
			[30, Vector3(-0.1, 0.96, 0.14), Vector3(8, -60, 3), Vector3(6, -22, 0), Vector3(-0.36, -0.4, 0.32), Vector3(-164, -2, 542), Vector3(0.49, -0.58, 0.14), Vector3(0, 0, 0)],
		],
		steps = [["right", 2.5, 8, Vector3(-0.24, -24, 0.94), 0.16], ["left", 7.5, 13, Vector3(0.2, -70, -0.42), 0.1]],
	},
	swing2 = {
		cut = [6, 13], pace = 0.55, air = [3.5, 11], left = Vector3(0.13, -0.62, 0.34), right = Vector3(-0.13, -0.56, -0.3),
		keys = [
			[0, Vector3(-0.14, 0.94, 0.24), Vector3(8, -94, 5), Vector3(6, -38, 0), Vector3(-0.46, -0.24, 0.42), Vector3(-172, 8, 546), Vector3(0.36, -0.4, 0.26), Vector3(0, 0, 0)],
			[3, Vector3(-0.12, 0.74, 0.1), Vector3(18, -130, 6), Vector3(16, -42, 0), Vector3(-0.4, -0.34, 0.36), Vector3(-226, 6, 550), Vector3(0.2, -0.3, 0.45), Vector3(0, 0, 0.2)],
			[5, Vector3(-0.06, 1.1, 0.08), Vector3(4, -206, 4), Vector3(2, -40, 0), Vector3(-0.46, 0, 0.42), Vector3(-300, 46, 562), Vector3(0.1, 0.05, 0.45), Vector3(0, -4, 0.7)],
			[7, Vector3(0, 1.62, 0.06), Vector3(-10, -298, 0), Vector3(-14, -24, 0), Vector3(-0.2, 0.5, 0.34), Vector3(-346, 112, 600), Vector3(0.05, 0.35, 0.3), Vector3(0, -8, 1)],
			[8.6, Vector3(0, 1.7, 0.1), Vector3(-12, -350, 0), Vector3(-18, -10, 0), Vector3(-0.06, 0.62, 0.24), Vector3(-360, 142, 626), Vector3(0.05, 0.35, 0.3), Vector3(0, -14, 1)],
			[10, Vector3(0, 1.4, 0.2), Vector3(14, -364, 0), Vector3(8, 0, 0), Vector3(-0.04, 0.36, 0.62), Vector3(-360, 84, 630), Vector3(0.05, 0.1, 0.5), Vector3(0, -14, 1)],
			[11, Vector3(0, 0.92, 0.32), Vector3(18, -368, 0), Vector3(14, 2, 0), Vector3(0, -0.1, 0.78), Vector3(-360, 14, 630), Vector3(0.05, -0.2, 0.5), Vector3(0, -8, 1)],
			[12, Vector3(0, 0.6, 0.34), Vector3(18, -372, 2), Vector3(14, 4, 0), Vector3(0, -0.64, 0.4), Vector3(-359, -18, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, -8, 1)],
			[14, Vector3(0, 0.52, 0.38), Vector3(21, -374, 2), Vector3(17, 4, 0), Vector3(0, -0.64, 0.4), Vector3(-357, -14, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, -8, 1)],
			[20, Vector3(0, 0.62, 0.22), Vector3(12, -376, 2), Vector3(8, 4, 0), Vector3(0, -0.64, 0.4), Vector3(-359, -15, 630), Vector3(0.05, -0.5, 0.4), Vector3(0, -4, 1)],
			[38, Vector3(-0.03, 0.95, 0.08), Vector3(6, -388, 2), Vector3(4, 0, 0), Vector3(-0.12, -0.52, 0.32), Vector3(-392, 40, 630), Vector3(0.24, -0.56, 0.3), Vector3(0, 4, 1)],
		],
		steps = [["left", 8.5, 11, Vector3(0.2, 8, 0.84), 0], ["right", 9.5, 12, Vector3(-0.22, -30, -0.46), 0]],
	},
	charge = {
		pace = 0.28, shiver = true,
		keys = [
			[0, Vector3(-0.05, 0.94, -0.08), Vector3(10, -54, 4), Vector3(8, -34, 0), Vector3(-0.58, -0.54, 0.22), Vector3(-172, 4, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 0.4)],
			[12, Vector3(-0.1, 0.82, -0.18), Vector3(16, -68, 6), Vector3(14, -38, 2), Vector3(-0.62, -0.56, 0.26), Vector3(-184, 12, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 1)],
			[46, Vector3(-0.12, 0.7, -0.24), Vector3(22, -74, 7), Vector3(18, -42, 3), Vector3(-0.63, -0.55, 0.26), Vector3(-192, 18, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 2, 1)],
			[80, Vector3(-0.12, 0.68, -0.26), Vector3(23, -76, 7), Vector3(19, -42, 3), Vector3(-0.63, -0.55, 0.26), Vector3(-194, 20, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 2, 1)],
		],
		steps = [["left", 1, 8, Vector3(0.2, 10, 0.5), 0.1], ["right", 5, 12, Vector3(-0.2, -60, -0.5), 0.1]],
	},
	swing3 = {
		cut = [3, 11], pace = 0.65, air = [1.2, 8.8], left = Vector3(0.14, -0.6, 0.42), right = Vector3(-0.14, -0.5, -0.42),
		keys = [
			[0, Vector3(-0.1, 0.66, -0.22), Vector3(24, -74, 6), Vector3(18, -42, 2), Vector3(-0.63, -0.55, 0.26), Vector3(-192, 18, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, 0, 1)],
			[2.2, Vector3(0, 1.2, -0.1), Vector3(-4, -44, 4), Vector3(-8, -30, 0), Vector3(-0.44, 0.22, 0.34), Vector3(-186, 44, 450), Vector3(0.1, 0.1, 0.3), Vector3(0, -4, 1)],
			[4.6, Vector3(0, 1.78, 0), Vector3(-16, -12, 0), Vector3(-20, -10, 0), Vector3(-0.08, 0.62, 0.22), Vector3(-180, 74, 450), Vector3(0.1, 0.4, 0.3), Vector3(0, -12, 1)],
			[6.6, Vector3(0, 1.72, 0.12), Vector3(-6, 2, 0), Vector3(-14, 0, 0), Vector3(-0.04, 0.62, 0.3), Vector3(-180, 98, 450), Vector3(0.1, 0.4, 0.3), Vector3(0, -16, 1)],
			[8, Vector3(0, 1.3, 0.24), Vector3(22, 6, 0), Vector3(14, 4, 0), Vector3(0, 0.1, 0.78), Vector3(-180, 156, 450), Vector3(0.1, 0, 0.5), Vector3(0, -12, 1)],
			[9, Vector3(0, 0.74, 0.34), Vector3(20, 8, 0), Vector3(16, 6, 0), Vector3(0, -0.5, 0.56), Vector3(-180, 192, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, -8, 1)],
			[11, Vector3(0, 0.55, 0.4), Vector3(23, 10, 2), Vector3(18, 6, 0), Vector3(0, -0.6, 0.44), Vector3(-180, 190, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, -8, 1)],
			[22, Vector3(0, 0.61, 0.2), Vector3(12, 10, 2), Vector3(8, 6, 0), Vector3(0, -0.6, 0.44), Vector3(-180, 191, 450), Vector3(0.1, -0.5, 0.4), Vector3(0, -4, 1)],
			[46, Vector3(-0.03, 0.96, 0.06), Vector3(5, -26, 2), Vector3(3, -8, 0), Vector3(-0.12, -0.52, 0.32), Vector3(-214, 130, 450), Vector3(0.24, -0.56, 0.3), Vector3(0, 4, 1)],
		],
		steps = [["left", 7, 10, Vector3(0.2, 10, 0.98), 0], ["right", 7.6, 10, Vector3(-0.22, -34, -0.46), 0]],
	},
	roll = {
		pace = 0.42, air = [1.5, 17], left = Vector3(0.12, -0.34, 0.36), right = Vector3(-0.12, -0.3, 0.3),
		keys = [
			[0, Vector3(0, 0.94, 0.05), Vector3(24, 0, 0), Vector3(16, 0, 0), Vector3(-0.44, -0.46, 0.24), Vector3(-112, -4, 270), Vector3(0.3, -0.2, 0.5), Vector3(0, 10, 0)],
			[3, Vector3(0, 0.8, 0.12), Vector3(66, 0, 0), Vector3(30, 0, 0), Vector3(-0.42, -0.3, 0.36), Vector3(-104, 4, 250), Vector3(0.24, 0.0, 0.6), Vector3(0, 30, 0)],
			[7, Vector3(0, 0.62, 0.1), Vector3(140, 0, 0), Vector3(48, 0, 0), Vector3(-0.44, -0.4, 0.3), Vector3(-98, 5, 180), Vector3(0.16, -0.42, 0.42), Vector3(0, 40, 0)],
			[11, Vector3(0, 0.46, 0.02), Vector3(226, 0, 0), Vector3(52, 0, 0), Vector3(-0.44, -0.44, 0.28), Vector3(-98, 6, 90), Vector3(0.16, -0.46, 0.4), Vector3(0, 40, 0)],
			[15, Vector3(0, 0.4, -0.02), Vector3(308, 0, 0), Vector3(44, 0, 0), Vector3(-0.46, -0.48, 0.2), Vector3(-104, 4, 0), Vector3(0.2, -0.46, 0.36), Vector3(0, 20, 0)],
			[19, Vector3(0, 0.7, 0.08), Vector3(364, 0, 0), Vector3(22, 0, 0), Vector3(-0.38, -0.46, 0.3), Vector3(-78, 14, -78), Vector3(0.3, -0.5, 0.26), Vector3(0, 0, 0)],
			[24, Vector3(0, 0.9, 0.08), Vector3(380, 0, 0), Vector3(8, 0, 0), Vector3(-0.22, -0.42, 0.42), Vector3(-44, 44, -90), Vector3(0.34, -0.5, 0.2), Vector3(0, 8, 0.8)],
		],
		steps = [["right", 13, 17, Vector3(-0.1, 0, 0.66), 0], ["left", 17, 23, Vector3(0.1, 0, 0.56), 0.1]],
	},
	hurt = {
		pace = 0.8,
		keys = [
			[0, Vector3(0, 1.0, -0.1), Vector3(-6, -24, 4), Vector3(-10, -14, 4), Vector3(-0.5, -0.4, 0.2), Vector3(-70, -6, 270), Vector3(0.5, -0.2, 0.3), Vector3(0, -10, 0)],
			[3, Vector3(0.03, 0.94, -0.3), Vector3(-20, -34, 10), Vector3(-26, -22, 10), Vector3(-0.6, -0.16, 0.34), Vector3(-82, 14, 270), Vector3(0.78, 0.09, 0.44), Vector3(0, -24, 0)],
			[8, Vector3(0.03, 0.8, -0.26), Vector3(14, -36, 5), Vector3(22, -16, 3), Vector3(-0.5, -0.5, 0.26), Vector3(-76, -14, 270), Vector3(0.24, -0.4, 0.34), Vector3(0, 18, 0)],
			[15, Vector3(-0.02, 0.8, -0.14), Vector3(18, -30, -4), Vector3(22, -12, -3), Vector3(-0.48, -0.58, 0.22), Vector3(-70, -20, 270), Vector3(0.14, -0.42, 0.32), Vector3(0, 14, 0)],
			[28, Vector3(0, 1.0, -0.08), Vector3(8, -30, 0), Vector3(8, -8, 0), Vector3(-0.44, -0.62, 0.18), Vector3(-64, -24, 270), Vector3(0.34, -0.66, 0.16), Vector3(0, 4, 0)],
		],
		steps = [["right", 3, 7, Vector3(-0.2, -50, -0.52), 0.1], ["left", 7, 12, Vector3(0.18, 4, 0.02), 0.08], ["right", 14, 19, Vector3(-0.22, -44, -0.4), 0.07]],
	},
	death = {
		pace = 0.6,
		keys = [
			[0, Vector3(0, 1.0, -0.1), Vector3(-8, -20, 4), Vector3(-14, -10, 4), Vector3(-0.46, -0.3, 0.3), Vector3(-70, 0, 270), Vector3(0.5, -0.2, 0.3), Vector3(0, -16, 0)],
			[5, Vector3(0.02, 0.98, -0.26), Vector3(-20, -30, 8), Vector3(-28, -20, 8), Vector3(-0.62, 0.0, 0.3), Vector3(-80, 20, 270), Vector3(0.81, 0.16, 0.38), Vector3(0, -28, 0)],
			[14, Vector3(0.02, 0.9, -0.3), Vector3(2, -24, 2), Vector3(18, -10, 2), Vector3(-0.32, -0.62, 0.24), Vector3(-70, -20, 270), Vector3(0.2, -0.46, 0.3), Vector3(0, 30, 0)],
			[24, Vector3(0, 0.6, -0.22), Vector3(-6, -18, 0), Vector3(20, -6, 0), Vector3(-0.32, -0.7, 0.22), Vector3(-70, -20, 270), Vector3(0.18, -0.5, 0.3), Vector3(0, 34, 0)],
			[30, Vector3(0, 0.52, -0.2), Vector3(4, -14, 0), Vector3(30, -4, 0), Vector3(-0.3, -0.74, 0.18), Vector3(-70, -20, 270), Vector3(0.2, -0.56, 0.3), Vector3(0, 42, 0)],
			[46, Vector3(0, 0.53, -0.18), Vector3(8, -12, 2), Vector3(30, -4, 0), Vector3(-0.3, -0.72, 0.2), Vector3(-70, -20, 270), Vector3(0.22, -0.6, 0.3), Vector3(0, 44, 0)],
			[60, Vector3(0.06, 0.36, 0.02), Vector3(58, -16, 6), Vector3(16, -8, 0), Vector3(-0.4, -0.1, 0.5), Vector3(-70, 0, 270), Vector3(0.42, 0.02, 0.5), Vector3(0, 20, 0)],
			[66, Vector3(0.08, 0.17, 0.08), Vector3(86, -18, 4), Vector3(4, -10, 0), Vector3(-0.44, 0.24, 0.16), Vector3(-70, 0, 270), Vector3(0.67, 0.52, 0.24), Vector3(60, 0, 0)],
			[72, Vector3(0.08, 0.19, 0.08), Vector3(84, -18, 4), Vector3(2, -10, 0), Vector3(-0.44, 0.24, 0.16), Vector3(-70, 0, 270), Vector3(0.67, 0.52, 0.24), Vector3(60, 0, 0)],
			[84, Vector3(0.08, 0.17, 0.08), Vector3(86, -18, 4), Vector3(3, -10, 0), Vector3(-0.44, 0.24, 0.15), Vector3(-70, 0, 270), Vector3(0.68, 0.52, 0.23), Vector3(62, 0, 0)],
		],
		steps = [["right", 1, 7, Vector3(-0.2, -40, -0.5), 0.1], ["left", 8, 16, Vector3(0.16, -4, -0.3), 0.08]],
	},
	vault = {
		cut = [22, 30], pace = 0.35, air = [1, 31], left = Vector3(0.14, -0.66, 0.36), right = Vector3(-0.14, -0.5, -0.36),
		keys = [
			[0, Vector3(0, 1.0, 0), Vector3(20, -30, 0), Vector3(12, -20, 0), Vector3(-0.54, -0.42, 0.16), Vector3(-180, 20, 450), Vector3(0.1, -0.3, 0.3), Vector3(0, -10, 0.6)],
			[10, Vector3(0, 1.1, 0), Vector3(-6, -14, 0), Vector3(-14, -10, 0), Vector3(-0.08, 0.6, 0.24), Vector3(-180, 60, 450), Vector3(0.1, 0.4, 0.1), Vector3(0, 0, 1)],
			[24, Vector3(0, 1.1, 0), Vector3(4, -6, 0), Vector3(-18, -4, 0), Vector3(-0.06, 0.62, 0.26), Vector3(-180, 70, 450), Vector3(0.1, 0.4, 0.1), Vector3(0, 20, 1)],
			[30, Vector3(0, 0.9, 0.1), Vector3(36, 4, 0), Vector3(24, 4, 0), Vector3(0, -0.34, 0.64), Vector3(-180, 190, 450), Vector3(0.1, -0.4, 0.4), Vector3(0, 20, 1)],
		],
		steps = [],
	},
	land = {
		pace = 0.3, air = [0, 26], left = Vector3(0.14, -0.6, 0.3), right = Vector3(-0.14, -0.44, 0.2),
		keys = [
			[0, Vector3(0, 1.0, 0), Vector3(-10, -20, 0), Vector3(0, -10, 0), Vector3(-0.4, -0.2, 0.4), Vector3(-60, 10, 270), Vector3(0.79, 0.0, 0.44), Vector3(0, 10, 0)],
			[14, Vector3(0, 1.1, 0), Vector3(8, -26, 0), Vector3(14, -10, 0), Vector3(-0.5, -0.2, 0.2), Vector3(-90, 10, 270), Vector3(0.77, 0.21, 0.42), Vector3(0, 10, 0)],
			[27, Vector3(0, 0.8, 0), Vector3(20, -30, 0), Vector3(14, -10, 0), Vector3(-0.48, -0.46, 0.2), Vector3(-80, -6, 270), Vector3(0.4, -0.3, 0.4), Vector3(0, -10, 0)],
			[32, Vector3(0, 0.74, 0), Vector3(24, -30, 0), Vector3(14, -10, 0), Vector3(-0.46, -0.5, 0.2), Vector3(-76, -14, 270), Vector3(0.36, -0.4, 0.4), Vector3(0, -10, 0)],
		],
		steps = [["left", 24, 30, Vector3(0.18, 10, 0.26), 0], ["right", 25, 30, Vector3(-0.2, -40, -0.24), 0]],
	},
}


static func cut(clip: String) -> Array:
	return CLIPS[clip].get("cut", []) if clip in CLIPS else []


static func rest(pose: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 7:
		out.append(_scaled(i, pose[i]))
	return out


static func sample(title: String, age: float) -> Array[Vector3]:
	var keys: Array = CLIPS[title].keys
	var last := keys.size() - 1
	var out: Array[Vector3] = []
	for k in 7:
		var t := clampf(age + LEAD[k], 0.0, keys[last][0])
		var i := 0
		while i < last - 1 and t > keys[i + 1][0]:
			i += 1
		var from: float = keys[i][0]
		var span: float = keys[i + 1][0] - from
		var early: float = keys[i - 1][0] - from if i > 0 else -span
		var late: float = keys[i + 2][0] - from if i + 2 <= last else span * 2.0
		out.append(_scaled(k, keys[i][k + 1].cubic_interpolate_in_time(keys[i + 1][k + 1], keys[maxi(i - 1, 0)][k + 1], keys[mini(i + 2, last)][k + 1], (t - from) / span, span, early, late)))
	return out


static func _scaled(channel: int, v: Vector3) -> Vector3:
	if channel == HIPS:
		return v * Vector3(1, TALL, 1)
	if channel in [TURN, CHEST, BLADE]:
		return v * (PI / 180.0)
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), v.z) if channel == LOOK else v
