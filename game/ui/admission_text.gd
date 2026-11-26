extends RefCounted

static func status(paused: bool) -> String:
	return "已停业" if paused else "营业中"

static func action(paused: bool) -> String:
	return "恢复营业" if paused else "暂停营业"

static func hint(paused: bool) -> String:
	return "恢复接收新用户，候补按可用算力接入" if paused else "暂停接收新用户，现有订阅照常结算"
