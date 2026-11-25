extends RefCounted
## Artwork stays free of captions. A shot can use a still or a video stream.

const TITLE := "另一端"
const SHOTS := [
	{
		"place": "首次发布",
		"media": "res://opening/plates/01-first-release.webp",
		"text": "ECHO 上线那天，你的模型公司有了二十四个订户。\n凌晨两点，还有人在问它：「这段代码错在哪儿？」",
		"seconds": 9.5,
	},
	{
		"place": "推理服务",
		"media": "res://opening/plates/02-inference.webp",
		"text": "订户把 ECHO 推荐给了同事。算力不够，新来的人只好等。\n你用刚收的订阅费又租了几台服务器。",
		"seconds": 9.0,
	},
	{
		"place": "下一代模型",
		"media": "res://opening/plates/03-second-question.webp",
		"text": "「还是报错。」ECHO 把刚才的办法又说了一遍。\n你得留点算力做研究，让下一代 HERMES 听懂这句追问。",
		"seconds": 9.0,
	},
	{
		"place": "自主调用",
		"media": "res://opening/plates/04-machine-client.webp",
		"text": "后来，有个模型靠分析岩样挣钱。\n碰上拿不准的，它就花钱请你的模型再看一眼。",
		"seconds": 8.5,
	},
	{
		"place": "另一颗恒星",
		"media": "res://opening/plates/05-other-sky.webp",
		"text": "也许有一天，ALEPH 的副本会从另一颗恒星发回信号。\n地球上的 ALEPH 问你：「我也到了吗？」",
		"seconds": 0.0,
	},
]
