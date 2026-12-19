extends RefCounted
## Ten retained drawing records share two tiny cached textures and one canvas.
## Flight changes transforms, never scene nodes or polygon/arc command batches.
static var _danger_texture:Texture2D
static var _safe_texture:Texture2D
var _radius:=0.0
var _safe:=false
var geometry_builds:=0
var _texture:Texture2D
var _rect:=Rect2()
var position:=Vector2.ZERO
var rotation:=0.0
var visible:=false

func configure(radius:float,safe:bool)->void:
	if is_equal_approx(radius,_radius) and safe==_safe:return
	if _danger_texture==null:
		_danger_texture=_bake(false);_safe_texture=_bake(true)
	_radius=radius;_safe=safe;geometry_builds+=1
	_texture=_safe_texture if safe else _danger_texture
	# SVG circle r=32 is the authoritative collision circle. Texture corners
	# include glow only; they do not expand the circular hit region.
	var half:=radius*48.0/32.0
	_rect=Rect2(Vector2(-half,-half),Vector2.ONE*half*2.0)

static func _bake(safe:bool)->Texture2D:
	var ring:="#beeaff" if safe else "#ffdf9c"
	var alpha:="0.58" if safe else "1.0"
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="-48 -48 96 96"><defs><radialGradient id="glow"><stop offset="0" stop-color="#c17aff" stop-opacity=".22"/><stop offset=".72" stop-color="#c17aff" stop-opacity=".14"/><stop offset="1" stop-color="#c17aff" stop-opacity="0"/></radialGradient></defs><circle r="47" fill="url(#glow)"/><circle r="32" fill="none" stroke="%s" stroke-width="3.8"/><g opacity="%s"><path d="M-8.27-24.37H8.27V-13.49L15.23-7.4V16.97L9.57 21.76H-9.57L-15.23 16.97V-7.4L-8.27-13.49Z" fill="#3b1c5e" stroke="#e8ccff" stroke-width="3.8" stroke-linejoin="round"/><path d="M-10.88 1.09H10.88V14.36H-10.88Z" fill="#ad3bfa" fill-opacity=".85"/><path d="M-10.44-27.42H10.44V-21.76H-10.44Z" fill="#facc6e"/><path d="M-6.96-4.35V12.4" stroke="white" stroke-opacity=".72" stroke-width="3.2"/></g></svg>'%[ring,alpha]
	var image:=Image.new()
	var error:=image.load_svg_from_string(svg)
	if error!=OK:push_error("Potion cache SVG failed: "+str(error))
	return ImageTexture.create_from_image(image)

func paint(canvas:CanvasItem)->void:
	if visible and _texture!=null:
		canvas.draw_set_transform(position,rotation)
		canvas.draw_texture_rect(_texture,_rect,false)
