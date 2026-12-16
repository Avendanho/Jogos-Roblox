-- Golpe cômico do tapa, em poses. Cada quadro diz o quanto girar cada junta (em graus, X Y Z)
-- por cima da animação que já estiver tocando. Para mudar o golpe, mude os números.
return {
	{ time = 0, joints = {} },
	-- puxa o braço lá atrás e torce o corpo para a direita
	{ time = 0.2, joints = {
		Waist = { 12, -65, 0 },
		Neck = { 0, 40, 0 },
		RightShoulder = { 85, -35, 25 },
		LeftShoulder = { 45, 0, -50 },
	} },
	-- segura um instante, para dar peso
	{ time = 0.26, joints = {
		Waist = { 16, -75, 0 },
		Neck = { 0, 45, 0 },
		RightShoulder = { 100, -45, 30 },
		LeftShoulder = { 50, 0, -55 },
	} },
	-- desce o tapa
	{ time = 0.34, joints = {
		Waist = { -22, 65, 0 },
		Neck = { 0, -30, 0 },
		RightShoulder = { -15, 55, -15 },
		LeftShoulder = { -35, 0, -30 },
	} },
	-- passa do ponto
	{ time = 0.48, joints = {
		Waist = { -28, 90, 0 },
		Neck = { 0, -45, 0 },
		RightShoulder = { -45, 80, -25 },
		LeftShoulder = { -45, 0, -35 },
	} },
	{ time = 0.8, joints = {} },
}
