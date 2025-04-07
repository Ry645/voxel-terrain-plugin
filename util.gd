class_name Util

static func setEnabled(node:Node, enabled:bool):
	node.visible = enabled
	node.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED

static func setPropertyForChildren(parent:Node, property:String, value, deep:bool = true):
	for child in parent.get_children():
		if deep:
			setPropertyForChildren(child, property, value, deep)
		
		if property in child:
			child.set(property, value)
