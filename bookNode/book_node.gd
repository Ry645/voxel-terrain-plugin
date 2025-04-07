extends Control
class_name BookNode

var pages:Array[Node]

#func _process(delta: float) -> void:
	#if Input.is_action_just_pressed("space"):
		#nextPage()
	#if Input.is_action_just_pressed("ui_text_backspace"):
		#previousPage()

func _ready() -> void:
	pages = get_children()
	var toRemove:Array
	for page in pages:
		if page.is_in_group("bookStatic"):
			toRemove.append(page)
		if page is AdvanceNode:
			toRemove.append(page)
	
	for page in toRemove:
		# gets rid of bookStatic nodes
		pages.erase(page)
		page.visible = true
	
	# prevent 0 length book node bug
	if pages.size() > $advanceNode.index:
		goToPage($advanceNode.index)

##first page starts at zero
func goToPage(pageNum:int):
	for page in pages:
		page.visible = false
	
	pages[pageNum].visible = true
	$advanceNode.setIndex(pageNum)

func nextPage():
	$advanceNode.advance()

func previousPage():
	$advanceNode.advance(-1)
