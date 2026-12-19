extends RefCounted
## Original code-drawn blue medium bullet. Shared raster cache, no scene per bullet.
## The bright r=32 rim is the collision radius; the r=47 outer halo is decorative.
static var _textures:Dictionary={}
var position:=Vector2.ZERO
var rotation:=0.0
var visible:=false
var geometry_builds:=0
var _radius:=-1.0
var _safe:=false
var _texture:Texture2D
var _rect:=Rect2()

static func texture_for(shape:String="orb")->Texture2D:
	shape=shape if shape in ["orb","diamond","rice"] else "orb"
	if _textures.has(shape):return _textures[shape]
	var body:String='<circle r="32" fill="url(#body)" stroke="#08265d" stroke-width="4"/><circle r="28" fill="none" stroke="#67d9ff" stroke-width="3"/><circle r="23" fill="none" stroke="#eefcff" stroke-width="3"/><ellipse cx="-9" cy="-12" rx="11" ry="8" fill="#fff" fill-opacity=".97"/>'
	if shape=="diamond":body='<path d="M0-32L32 0 0 32-32 0Z" fill="url(#body)" stroke="#08265d" stroke-width="4"/><path d="M0-25L25 0 0 25-25 0Z" fill="none" stroke="#d9fbff" stroke-width="4"/><path d="M0-17L12 0 0 12-12 0Z" fill="#fff"/>'
	elif shape=="rice":body='<ellipse rx="18" ry="32" fill="url(#body)" stroke="#08265d" stroke-width="4"/><ellipse rx="13" ry="26" fill="none" stroke="#e6fcff" stroke-width="4"/><ellipse cx="-3" cy="-8" rx="5" ry="12" fill="#fff"/>'
	if shape!="orb":body='<circle r="32" fill="#16427c" fill-opacity=".18" stroke="#79d9ff" stroke-opacity=".65" stroke-width="1.5"/>'+body
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="-48 -48 96 96"><defs><radialGradient id="halo"><stop offset="0" stop-color="#4aaeff" stop-opacity=".50"/><stop offset=".70" stop-color="#479fff" stop-opacity=".24"/><stop offset="1" stop-color="#479fff" stop-opacity="0"/></radialGradient><radialGradient id="body" cx="35%%" cy="30%%"><stop offset="0" stop-color="#ffffff"/><stop offset=".36" stop-color="#b8f4ff"/><stop offset=".65" stop-color="#319aff"/><stop offset=".90" stop-color="#1556d2"/><stop offset="1" stop-color="#0d2e85"/></radialGradient></defs><circle r="47" fill="url(#halo)"/>%s</svg>'%body
	var image:=Image.new();var error:=image.load_svg_from_string(svg)
	if error!=OK:push_error("Chudama cache failed: "+str(error));return null
	var texture:=ImageTexture.create_from_image(image);_textures[shape]=texture;return texture

func configure(radius:float,safe:bool)->void:
	if is_equal_approx(radius,_radius) and safe==_safe:return
	_radius=radius;_safe=safe;geometry_builds+=1;_texture=texture_for()
	var half:=radius*1.5;_rect=Rect2(Vector2(-half,-half),Vector2.ONE*half*2)

func paint(canvas:CanvasItem)->void:
	if visible and _texture!=null:
		canvas.draw_set_transform(position,rotation)
		canvas.draw_texture_rect(_texture,_rect,false,Color(1,1,1,.58) if _safe else Color.WHITE)
