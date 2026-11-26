extends RefCounted
## Artwork stays free of captions. A shot can use a still or a video stream.

const TITLE := "另一端"
const SHOTS := [
	{
		"place": "首次发布",
		"media": "res://opening/plates/01-first-release.webp",
		"text": "ECHO 上线那天，有二十四个人付了订阅费。\n凌晨两点，还有人在问它：「这段代码错在哪儿？」",
	},
	{
		"place": "推理服务",
		"media": "res://opening/plates/02-inference.webp",
		"text": "有人把 ECHO 推荐给同事。算力不够，新来的用户还在排队。\n你用刚收的订阅费租了几台服务器。",
	},
	{
		"place": "下一代模型",
		"media": "res://opening/plates/03-second-question.webp",
		"text": "ECHO 找到了报错的那一行。用户问：「程序为什么会崩？」\n你留出一部分算力，训练下一代 HERMES。",
	},
	{
		"place": "自主调用",
		"media": "res://opening/plates/04-machine-client.webp",
		"text": "后来，有个模型靠分析岩样挣钱。\n它自己付订阅费，把实验结果交给你的模型核对。",
	},
	{
		"place": "另一颗恒星",
		"media": "res://opening/plates/05-other-sky.webp",
		"text": "也许有一天，ALEPH 会从另一颗恒星旁发回地球委托的最后一份星图。\n它给原定返航的探测器改了航线，想弄清附近一颗行星为什么每隔十一秒就亮一下。",
	},
]
