extends Node2D

@export var bookNode:BookNode
@export var defaultWaitTime = 2.0
## page -> time wait
@export var pagesToWaitOn:Dictionary[String, float] = {
	#"waitStart": 2.0, # waitStart
	#"gameTitle": 2.0, # gameTitle
	#"waitForDP": 2.0, # waitForDp
	#"showDP": 5.0, # show dp
	#"dpExplain": 4.0, # dpExplain
	#"keep": 3.0,
	#"waitBlip": 4.0, # waitBlip
	#"hahaFunnyBlip": 0.01, #jajaFunnyBlip
	#"waitExplainBlip": 3.0, # waitExplainBlip
	#"explainBlip": 5.0, # explainBlip
	#"waitEnough": 5.0, # waitEnough
}

var canAdvance:bool = true

func _ready() -> void:
	if !bookNode:
		bookNode = get_tree().get_nodes_in_group("bookNode")[0]
	
	await get_tree().physics_frame
	$bookNodePageDelay.start(pagesToWaitOn.get(getPageName(0), defaultWaitTime))

func advance():
	if ($bookNodePageDelay.is_stopped() || GameGlobal.debugMode) && canAdvance:
		bookNode.nextPage()
		specialEffects()
		$bookNodePageDelay.start(pagesToWaitOn.get(getPageName(), defaultWaitTime))

## woooo special effects injected into my bloodstream
func specialEffects():
	if bookNode.currentPage == 1:
		SoundFX.getLayerSoundNode(2).playSounds()
	
	if getPageName() == "balls":
		get_tree().get_nodes_in_group("ballRing")[0].visible = true
	
	if getPageName() == "shop_2":
		waitForSignal(GameGlobal.shopOpened)
	
	if getPageName() == "shop_5":
		waitForSignal(GameGlobal.shopSpawnItem)
	
	if getPageName() == "shop_7":
		waitForSignal(GameGlobal.shopClosed)
	
	if getPageName() == "balls_2":
		waitForSignal(GameGlobal.ballCaught)

func waitForSignal(sig):
	canAdvance = false
	await sig
	canAdvance = true
	advance()

func getPageName(pageNum = -1) -> String:
	if pageNum < 0:
		pageNum = bookNode.currentPage
	
	return bookNode.pages[pageNum].name
