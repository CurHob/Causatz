extends Sprite2D

var currentRow := 0
var lastShadow := 0.0

var imgFinished := false
var loadNextPass := true

@export var sourceImage : Texture2D
var source : Image
@export var targetSize := Vector2i(2048, 2048)
@export var imageName := "Caustics"
@export_subgroup("Color")
@export var causticsColor := Color(0.824, 0.941, 1.0, 1.0)
@export var causticsExposure := 1.0
@export var enableClipping := false
@export var clipMinimum := 0.004
@export_range(0,1) var clipFade := 0.2
@export_subgroup("Deartifact (Slow, experimental)")
@export var quality := Vector2i(32,32) ##Sampling grid for each photon. Set to a PO2 number (8, 16, 32 etc.) for the sake of accuracy.
@export var adaptive := true ##Cuts grid for photons with small differentials in half. Works best when Quality consists of PO2 numbers.
@export var blurMult := Vector2(2,2)
@export var qualityScale := 2.0
@export var qualityMin := Vector2i(4, 4)
var realMin : float
var totalPxInv : float

@export_subgroup("Performance")
@export_range(0,1000) var drawSpeed := 20
@export_range(1,60) var minFrameRate := 60
@export_subgroup("Multipass")
@export var passesFolderName := "Passes"
@export var passes := 16
@export var pass1Number := 0
var passIndex := 0
var currentPass : Image

var dest : Image
var final : Image
var photon := Color(1.1/65536, 1.1/65536, 1.1/65536, 1) #Minimum brightness representable in a 16-bit image
var power := 0.5
var tx : ImageTexture

func _ready() -> void:
	print("Causatz v1.1")
	realMin = lerp(clipMinimum, 0.0, clipFade)
	source = sourceImage.get_image()
	totalPxInv = causticsExposure / (source.get_width() * source.get_height() * passes * max(1, quality.x) * max(1, quality.y))
	print("Inverse Area: ", totalPxInv)
	dest = Image.create(targetSize.x, targetSize.y, false, Image.FORMAT_RGBF)
	final = Image.create(targetSize.x, targetSize.y, false, Image.FORMAT_RGB8)
	tx = ImageTexture.create_from_image(dest)
	texture = tx

func _process(delta: float) -> void:
	#Load next pass once current one is finished
	if loadNextPass:
		if passes > 1:
			var prependage : String #Adhere to Blender's 4-digit frame naming conventions (0001, 0002, 0003...)
			for c in 4 - str(pass1Number).length():
				prependage += "0"
			prependage += str(pass1Number + passIndex)
			currentPass = load("res://" + passesFolderName + "/Pass" + prependage + ".exr").get_image()
		else: 
			currentPass = sourceImage.get_image()
		loadNextPass = false
	
	var passHeight = currentPass.get_height()
	#Account for size of both source and dest image (and brightness setting)
	
	var frameStartTime := Time.get_ticks_msec()
	for row in drawSpeed: #Draw a maximum of this number of rows from light POV image on current frame
		
		if currentRow >= currentPass.get_height():
			break
		var rowSectionStarted := false
		var lastCoordInRow : Vector2
		var lastBlueInRow : float
		for x in currentPass.get_width(): #Loop over 1 row on light POV image
			var sourceColor := currentPass.get_pixel(x, currentRow) #Get pixel on light POV image
			var nextColumn := currentPass.get_pixel(x, currentRow + 1)  #Get pixel on next column
			
			#Then, convert light POV pixel to photon coordinate on target image
			var photonCoord := Vector2(sourceColor.r * targetSize.x, (1 - sourceColor.g) * targetSize.y)
			var yPhotonCoord := Vector2(nextColumn.r * targetSize.x, (1 - nextColumn.g) * targetSize.y)
			print(lastBlueInRow)
			if sourceColor.b < 0.01 or lastBlueInRow < 0.01 or nextColumn.b < 0.01:
				lastBlueInRow = sourceColor.b
				continue #Out-of-bounds pixel positions somehow choke the program if not manually checked (?!?!)
			var ofst := photonCoord - lastCoordInRow
			#var perp := Vector2(ofst.y, -ofst.x)
			var perp := photonCoord - yPhotonCoord
			var rowTravelH : float = ofst.length()
			var rowTravelV : float = perp.length()
			var aq := quality
			var photonValue = sourceColor.b
			var invScl = 1.0 / qualityScale
			
			if adaptive:
				while max(rowTravelH * blurMult.x * invScl, qualityMin.x) < aq.x:
					aq.x /= 2
					photonValue *= 2
				while max(rowTravelV * blurMult.y * invScl, qualityMin.y) < aq.y:
					aq.y /= 2
					photonValue *= 2
			
			
			#Use multiple photons to blur less concentrated caustics areas
			#The more photonCoord moved, the sparser the caustics
			#If quality dimension is NOT more than 1, then center the position in that dimension
			#While one dimension is larger, cut in half
			#While grid is larger than some min size, scale grid by 0.717 and multiply the Photon by 2
			#Min size is min quality (5), or blur size / quality scale (whichever is bigger)
			for xPos in max(1, aq.x): 
				for yPos in max(1, aq.y): 
					#Create value scaled on division, but for now just multiply by blur
					var samplePos : Vector2 = Vector2.ZERO if quality.y < 2 else lerp(-ofst, ofst, float(yPos) / (1 - quality.y)) * blurMult.y
					samplePos += Vector2.ZERO if quality.x < 2 else lerp(-perp, perp, float(xPos) / (1 - quality.x)) * blurMult.x
					var sampleCoord := photonCoord + samplePos
					#If out of bounds, continue
					if sampleCoord.x < 0 or sampleCoord.x >= targetSize.x or sampleCoord.y >= targetSize.y or sampleCoord.y < 0:
						continue
					dest.set_pixelv(sampleCoord, dest.get_pixelv(sampleCoord) + (photon * photonValue * sourceColor.b)) #Add photon to target image (min. 16-bit value)
					
					drawPx(sampleCoord)
			
			lastCoordInRow = photonCoord
			lastBlueInRow = sourceColor.b
		currentRow += 1
		if Time.get_ticks_msec() - frameStartTime > 1000.0 / minFrameRate: #Stop drawing if frame is too slow
			break
	
	#Mark current pass as being finished drawing
	var imgJUSTfinished = false
	if currentRow == passHeight:
		if passIndex < passes and passes > 1:
			passIndex += 1
			currentRow = 0
			loadNextPass = true
		else: 
			imgFinished = true
			imgJUSTfinished = true
			print("Finished Drawing Image. Press ENTER to save. Press RIGHT to see changes.")
			currentRow += 1
	
	if (imgFinished and Input.is_action_just_pressed("ui_right")) or imgJUSTfinished:
		for x in targetSize.x:
			for y in targetSize.y:
				drawPx(Vector2(x, y))
	if Input.is_action_just_pressed("ui_accept"):
		final.save_png("Caustics.png")
		print("IMAGE SAVED IN PROJECT AS [" + imageName + "]")
	
	tx = ImageTexture.create_from_image(final)
	texture = tx
	
func drawPx(dstCoord : Vector2):
	var destPx : Color = dest.get_pixel(dstCoord.x, dstCoord.y) * causticsColor * totalPxInv * targetSize.x * targetSize.y
	if destPx == Color.BLACK:
		return
	destPx = destPx.linear_to_srgb()
	if destPx.v < realMin:
		return
	var clipMult = 1
	if enableClipping:
		clipMult = min((destPx.v - realMin) / (clipMinimum - realMin), 1)
		clipMult = smoothstep(0, 1, clipMult)
	final.set_pixel(dstCoord.x, dstCoord.y, destPx * clipMult)
