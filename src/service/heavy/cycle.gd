extends RefCounted

enum Task { SUPPORT, LOOSEN, PULL, CLAMP, POSITION, BREAK_BEAD, EXTRACT, OFFER,
	MOUNT, INFLATE, UNCLAMP, LIFT, MATCH, TIGHTEN, LOWER }

const STAGES := [
	[Task.SUPPORT, Task.LOOSEN, Task.PULL],
	[Task.CLAMP, Task.POSITION, Task.BREAK_BEAD, Task.EXTRACT],
	[Task.OFFER, Task.MOUNT, Task.INFLATE, Task.UNCLAMP],
	[Task.LIFT, Task.MATCH, Task.TIGHTEN, Task.LOWER],
]
const TITLES := ["RETIRAR RODA", "DESMONTAR PNEU", "MONTAR PNEU", "REINSTALAR RODA"]
const DONE := ["Roda retirada", "Jante livre", "Pneu montado", "Roda instalada"]
const LABELS := {
	Task.SUPPORT: "Apoiar roda",
	Task.LOOSEN: "Desapertar porcas",
	Task.PULL: "Retirar roda",
	Task.CLAMP: "Fixar jante",
	Task.POSITION: "Ajustar disco",
	Task.BREAK_BEAD: "Descolar talão",
	Task.EXTRACT: "Retirar pneu",
	Task.OFFER: "Posicionar pneu",
	Task.MOUNT: "Rodar mandril",
	Task.INFLATE: "Fechar válvula",
	Task.UNCLAMP: "Libertar jante",
	Task.LIFT: "Elevar roda",
	Task.MATCH: "Centrar jante",
	Task.TIGHTEN: "Apertar em cruz",
	Task.LOWER: "Recolher carro",
}
const INSTRUCTIONS := {
	Task.SUPPORT: "Trava a elevação na zona verde\npara apoiar o pneu nos rolos.",
	Task.LOOSEN: "Toca nas porcas ou mantém\no botão para usar a chave.",
	Task.PULL: "Afasta a roda do cubo com o\ncarro elevatório.",
	Task.CLAMP: "Centra a roda e abre as garras\nno interior da jante.",
	Task.POSITION: "Para o disco junto à jante\nquando entrar na zona verde.",
	Task.BREAK_BEAD: "Aciona o motor para soltar\no talão com o disco hidráulico.",
	Task.EXTRACT: "Afasta o pneu da jante\ncom o braço da máquina.",
	Task.OFFER: "Encosta o primeiro talão à\njante no mandril horizontal.",
	Task.MOUNT: "Aciona o motor e guia o pneu\ncom o braço de montagem.",
	Task.INFLATE: "Fecha a válvula na zona verde\npara acertar a pressão.",
	Task.UNCLAMP: "Fecha as garras do mandril\ne transfere a roda para o carro.",
	Task.LIFT: "Usa o carro elevatório para\ncolocar a roda à altura do cubo.",
	Task.MATCH: "Trava a rotação na zona verde\npara alinhar os pernos.",
	Task.TIGHTEN: "Toca na posição laranja ou\nmantém o botão para apertar.",
	Task.LOWER: "Baixa os rolos e retira o\ncarro elevatório.",
}
const TIMED := [Task.SUPPORT, Task.POSITION, Task.INFLATE, Task.MATCH]
const MOTOR := [Task.BREAK_BEAD, Task.MOUNT]
const TOLERANCE := 0.095
const GOALS := {Task.SUPPORT: 0.62, Task.POSITION: 0.44, Task.INFLATE: 0.78, Task.MATCH: 0.5}
const SPIN_SECONDS := 3.0
const NUT_SECONDS := 0.52
const MOVE_SECONDS := 1.65
const ALIGN_SECONDS := 0.45
