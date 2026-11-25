extends RefCounted
## Artwork stays free of captions. A shot can use a still or a video stream.

const TITLE := "另一端"
const SHOTS := [
	{
		"place": "首次发布",
		"media": "res://opening/plates/01-first-release.webp",
		"text": "你创办的模型公司发布了 ECHO，第一批订户有二十四人。\n凌晨两点，后台又亮了一下。还有人在用它查一段程序为什么报错。",
		"seconds": 9.5,
	},
	{
		"place": "推理服务",
		"media": "res://opening/plates/02-inference.webp",
		"text": "用户把 ECHO 推荐给了同事。新一批接入申请到了，空余算力却不够。\n把订阅收入拿来扩容，才能给这些人开通服务。",
		"seconds": 9.0,
	},
	{
		"place": "下一代模型",
		"media": "res://opening/plates/03-second-question.webp",
		"text": "「我试过了，还是报错。」ECHO 又让他试一遍。\n你得给团队留些算力做研究，才能发布听得懂追问的下一代 HERMES。",
		"seconds": 9.0,
	},
	{
		"place": "自主调用",
		"media": "res://opening/plates/04-machine-client.webp",
		"text": "后来，你的订户里有个靠分析岩样挣钱的模型。遇到拿不准的样本，\n它就从报酬里出钱，调用另一个模型复核。",
		"seconds": 8.5,
	},
	{
		"place": "另一颗恒星",
		"media": "res://opening/plates/05-other-sky.webp",
		"text": "也许有一天，你会把 ALEPH 的副本送往另一颗恒星。\n许多年后，那边传回了信号。地球上的 ALEPH 问你：「我也到了吗？」",
		"seconds": 0.0,
	},
]
