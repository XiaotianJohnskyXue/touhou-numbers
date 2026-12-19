extends RefCounted
static func position_at(row:Dictionary,now_ms:float)->Vector2:
 var age:float=clampf((now_ms-float(row.startedAtMs))/maxf(1,float(row.expiresAtMs-row.startedAtMs)),0,1)
 return Vector2(.5,.48)+Vector2(cos(float(row.angle)+age*.2),sin(float(row.angle)+age*.2))*float(row.radius)
static func opacity_at(row:Dictionary,now_ms:float)->float:
 var age:float=clampf((now_ms-float(row.startedAtMs))/maxf(1,float(row.expiresAtMs-row.startedAtMs)),0,1)
 return clampf(minf(age*8,(1-age)*8),0,1)
