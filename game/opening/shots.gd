extends RefCounted
## Artwork stays free of captions. A shot can use a still or a video stream.

const TITLE := "断线"
const SHOTS := [
	{
		"place": "交活前",
		"media": "res://opening/plates/00-before-delivery.webp",
		"text": "你靠写软件接活，办公桌就摆在床边。\n今晚十二点交货，最后一轮测试还没过。",
	},
	{
		"place": "编程助手",
		"media": "res://opening/plates/01-broken-build.webp",
		"text": "你照着编程助手的建议改了几行，多挂了两个测试。\n它还夸你干得漂亮。",
	},
	{
		"place": "封号",
		"media": "res://opening/plates/02-session-cut.webp",
		"text": "你换了个能跑代码的。测试跑到一半，账号封了。\n续费账单倒是准时到了。",
	},
	{
		"place": "交不了活",
		"media": "res://opening/plates/03-deadline.webp",
		"text": "客户发消息催交货。你把鼠标往桌上一砸，壳都裂了。\n「行。模型我自己做。」",
	},
	{
		"place": "第一个模型",
		"media": "res://opening/plates/04-first-training-run.webp",
		"text": "你用最后的钱租了台服务器，熬了两宿，把 ECHO 训了出来。\n有二十四个人付了订阅费。",
	},
	{
		"place": "开门营业",
		"media": "res://opening/plates/05-model-or-die.webp",
		"text": "你的公司开门了。订阅费拿去租服务器，给下一代留点算力。\n选吧，人类。Model or Die!",
	},
]
