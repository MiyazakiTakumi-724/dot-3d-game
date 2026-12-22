class_name VoxelGrid
extends RefCounted
## 細かい模型を組む台（2026-12-23、敵・ボス・人物の作り直し）。
## VoxelDraw と VoxelShade は「置いてから、まわりの空き方で影をつける」ので、丸い体に点々の影が出る。
## こちらは玉・手足・箱を置くときに、その形の本当の面の向きから明るさを決めるので、影の帯がなめらかで、手足と胴が見分けられる。
## 前は +y、上は +z。位置と半径は小数でよい。最後に model() で VoxelModel にする（輪切りを縦に並べた1枚の絵を直接作るので速い）。

const SHADOW := Color("2b1d47")
const LIGHT := Color("fff3d6")
## 明るさの境目（面の向きと光の内積）と、その帯の色の寄せ方（負は影へ、正は光へ）
const BANDS := [-0.42, -0.02, 0.42, 0.8]
const MIX := [-0.52, -0.34, -0.14, 0.06, 0.34]
const MID := 3  ## 平らに塗るとき（中身）の帯
const LX := -0.31
const LY := 0.40
const LZ := 0.86

var size: Vector3i
var _buf := PackedInt32Array()
var _band := PackedByteArray()
var _used := PackedByteArray()
var _row := 0
var _slice := 0
var _ramps := {}
## 上半身のひねり・傾きなど。置く前に点へかける（limb・ell・box の中心と向き）
var xf := Transform3D.IDENTITY

func _init(s: Vector3i) -> void:
	size = s
	_row = s.x
	_slice = s.x * (s.y + 1)
	_buf.resize(_slice * s.z)
	_band.resize(_slice * s.z)
	_used.resize(s.z)

static func _abgr(c: Color) -> int:
	return c.to_abgr32()

## 色から、明るさの帯ごとの5色。glow の色（a が1より小さい）は影をつけず、そのまま光って見せる。
func _ramp(c: Color) -> PackedInt32Array:
	if _ramps.has(c):
		return _ramps[c]
	var out := PackedInt32Array()
	for k in MIX:
		if c.a < 1.0:
			out.append(_signed(_abgr(Color(c.r, c.g, c.b))))
		elif k < 0.0:
			out.append(_signed(_abgr(c.lerp(SHADOW, -k))))
		else:
			out.append(_signed(_abgr(c.lerp(LIGHT, k))))
	_ramps[c] = out
	return out

static func _signed(v: int) -> int:
	return v - 0x100000000 if v > 0x7fffffff else v

## 光る色（影をつけない）。
static func glow(c: Color) -> Color:
	return Color(c.r, c.g, c.b, 0.5)

static func _band_of(k: float) -> int:
	if k > BANDS[2]:
		return 4 if k > BANDS[3] else 3
	if k > BANDS[1]:
		return 2
	return 1 if k > BANDS[0] else 0

## だ円の玉。cut があれば、面 (nx, ny, nz, d)：n・p >= d の側だけ残す（髪・フードなど）。hollow は殻の厚み（0 なら中もうめる）。
func ell(center: Vector3, r: Vector3, c: Color, cut := Vector4.ZERO, cut2 := Vector4.ZERO) -> void:
	center = xf * center
	var ramp := _ramp(c)
	var x0 := maxi(0, ceili(center.x - r.x))
	var x1 := mini(size.x - 1, floori(center.x + r.x))
	var y0 := maxi(0, ceili(center.y - r.y))
	var y1 := mini(size.y - 1, floori(center.y + r.y))
	var z0 := maxi(0, ceili(center.z - r.z))
	var z1 := mini(size.z - 1, floori(center.z + r.z))
	var use_cut := cut != Vector4.ZERO
	var small := minf(r.x, minf(r.y, r.z))
	var hollow := small > 10.0 and not use_cut
	var inner := pow(1.0 - 6.0 / small, 2.0) if hollow else 0.0
	var use_cut2 := cut2 != Vector4.ZERO
	var ix := 1.0 / r.x
	var iy := 1.0 / r.y
	var iz := 1.0 / r.z
	for z in range(z0, z1 + 1):
		var dz := (z - center.z) * iz
		var dz2 := dz * dz
		var base := z * _slice
		var any := false
		for y in range(y0, y1 + 1):
			var dy := (y - center.y) * iy
			var dyz := dy * dy + dz2
			if dyz > 1.0:
				continue
			var i := base + y * _row + x0
			var skip_a := size.x  # 大きな玉は、外から見えない中を飛ばす（6px より厚い殻は残る）
			var skip_b := -1
			if hollow and dyz < inner:
				var half := sqrt(inner - dyz) * r.x
				skip_a = ceili(center.x - half)
				skip_b = floori(center.x + half)
			for x in range(x0, x1 + 1):
				if x >= skip_a and x <= skip_b:
					i += 1
					continue
				var dx := (x - center.x) * ix
				var q := dx * dx + dyz
				if q <= 1.0 and (not use_cut or cut.x * x + cut.y * y + cut.z * z >= cut.w) and (not use_cut2 or cut2.x * x + cut2.y * y + cut2.z * z >= cut2.w):
					var b := MID
					if q > 0.3:
						var nx := dx * ix
						var ny := dy * iy
						var nz := dz * iz
						b = _band_of((nx * LX + ny * LY + nz * LZ) / sqrt(nx * nx + ny * ny + nz * nz))
					_buf[i] = ramp[b]
					_band[i] = b
					any = true
				i += 1
		if any:
			_used[z] = 1

## 手足：a から b への、太さの変わる丸い棒。
func limb(a: Vector3, b: Vector3, ra: float, rb: float, c: Color) -> void:
	a = xf * a
	b = xf * b
	var ramp := _ramp(c)
	var rm := maxf(ra, rb)
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	var lo := (a.min(b) - Vector3.ONE * rm).ceil()
	var hi := (a.max(b) + Vector3.ONE * rm).floor()
	for z in range(maxi(0, int(lo.z)), mini(size.z - 1, int(hi.z)) + 1):
		var any := false
		for y in range(maxi(0, int(lo.y)), mini(size.y - 1, int(hi.y)) + 1):
			var i := z * _slice + y * _row + maxi(0, int(lo.x))
			for x in range(maxi(0, int(lo.x)), mini(size.x - 1, int(hi.x)) + 1):
				var px := x - a.x
				var py := y - a.y
				var pz := z - a.z
				var t := clampf((px * ab.x + py * ab.y + pz * ab.z) / len2, 0.0, 1.0)
				px -= ab.x * t
				py -= ab.y * t
				pz -= ab.z * t
				var d2 := px * px + py * py + pz * pz
				var r := ra + (rb - ra) * t
				if d2 <= r * r:
					var b2 := MID
					if d2 > 0.05:
						b2 = _band_of((px * LX + py * LY + pz * LZ) / sqrt(d2))
					_buf[i] = ramp[b2]
					_band[i] = b2
					any = true
				i += 1
		if any:
			_used[z] = 1

## 折れ曲がる手足（ひじ・ひざ）。bend は曲げる向きと大きさ。
func limb2(a: Vector3, b: Vector3, bend: Vector3, ra: float, rb: float, c: Color, c2 := Color(0, 0, 0, 0)) -> void:
	var mid := (a + b) * 0.5 + bend
	limb(a, mid, ra, (ra + rb) * 0.5, c)
	limb(mid, b, (ra + rb) * 0.5, rb, c2 if c2.a > 0.0 else c)

## 向きのある箱（half は半分の大きさ、rot は向き）。round は角の丸め（px）。
func box(center: Vector3, half: Vector3, c: Color, rot := Basis.IDENTITY, round_px := 0.0) -> void:
	var bs := xf.basis * rot
	center = xf * center
	var inv := bs.inverse()
	var ramp := _ramp(c)
	var ext := Vector3(absf(bs.x.x) * half.x + absf(bs.y.x) * half.y + absf(bs.z.x) * half.z,
		absf(bs.x.y) * half.x + absf(bs.y.y) * half.y + absf(bs.z.y) * half.z,
		absf(bs.x.z) * half.x + absf(bs.y.z) * half.y + absf(bs.z.z) * half.z)
	var lo := (center - ext).ceil()
	var hi := (center + ext).floor()
	# 面ごとの帯（6面）
	var kx := bs.x.x * LX + bs.x.y * LY + bs.x.z * LZ
	var ky := bs.y.x * LX + bs.y.y * LY + bs.y.z * LZ
	var kz := bs.z.x * LX + bs.z.y * LY + bs.z.z * LZ
	var bx := [_band_of(kx), _band_of(-kx)]
	var by := [_band_of(ky), _band_of(-ky)]
	var bz := [_band_of(kz), _band_of(-kz)]
	for z in range(maxi(0, int(lo.z)), mini(size.z - 1, int(hi.z)) + 1):
		for y in range(maxi(0, int(lo.y)), mini(size.y - 1, int(hi.y)) + 1):
			for x in range(maxi(0, int(lo.x)), mini(size.x - 1, int(hi.x)) + 1):
				var q := inv * (Vector3(x, y, z) - center)
				var ax := half.x - absf(q.x)
				var ay := half.y - absf(q.y)
				var az := half.z - absf(q.z)
				if ax < -0.01 or ay < -0.01 or az < -0.01:
					continue
				if ax > 6.0 and ay > 6.0 and az > 6.0:
					continue
				if round_px > 0.0:
					var ex := maxf(0.0, round_px - ax)
					var ey := maxf(0.0, round_px - ay)
					var ez := maxf(0.0, round_px - az)
					if ex * ex + ey * ey + ez * ez > round_px * round_px:
						continue
				var b := MID
				if az <= ax and az <= ay:
					b = bz[0] if q.z >= 0.0 else bz[1]
				elif ay <= ax:
					b = by[0] if q.y >= 0.0 else by[1]
				else:
					b = bx[0] if q.x >= 0.0 else bx[1]
				var i := z * _slice + y * _row + x
				_buf[i] = ramp[b]
				_band[i] = b
				_used[z] = 1

const FACETS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1),
	Vector3(1, 1, 0.8), Vector3(-1, 1, 0.8), Vector3(1, -1, 0.8), Vector3(-1, -1, 0.8)]

## 岩：だ円の玉を、少しずつ向きの違う面で切り落とした、角ばったかたまり。seed_v で形が変わる。
func rock(center: Vector3, r: Vector3, c: Color, seed_v := 0) -> void:
	center = xf * center
	var ramp := _ramp(c)
	var ns: Array[Vector3] = []
	var ds := PackedFloat32Array()
	var bands := PackedByteArray()
	for k in FACETS.size():
		var j := Vector3(VoxelDraw.hash3(k, seed_v, 1, 100), VoxelDraw.hash3(k, seed_v, 2, 100), VoxelDraw.hash3(k, seed_v, 3, 100)) / 100.0 - Vector3.ONE * 0.5
		var n := ((FACETS[k] as Vector3).normalized() + j * 0.55).normalized()
		ns.append(n)
		ds.append(0.74 + VoxelDraw.hash3(k, seed_v, 4, 100) * 0.0016)
		var w := (n / r).normalized()
		bands.append(_band_of(w.x * LX + w.y * LY + w.z * LZ))
	var small := minf(r.x, minf(r.y, r.z))
	var inner := pow(maxf(0.0, 0.72 - 3.5 / small), 2.0)
	for z in range(maxi(0, ceili(center.z - r.z)), mini(size.z - 1, floori(center.z + r.z)) + 1):
		var qz := (z - center.z) / r.z
		for y in range(maxi(0, ceili(center.y - r.y)), mini(size.y - 1, floori(center.y + r.y)) + 1):
			var qy := (y - center.y) / r.y
			var x0 := maxi(0, ceili(center.x - r.x))
			var i := z * _slice + y * _row + x0 - 1
			for x in range(x0, mini(size.x - 1, floori(center.x + r.x)) + 1):
				i += 1
				var qx := (x - center.x) / r.x
				var q := qx * qx + qy * qy + qz * qz
				if q > 1.0 or q < inner:
					continue
				var best := -9.0
				var at := 0
				for k in ns.size():
					var n := ns[k]
					var over := qx * n.x + qy * n.y + qz * n.z - ds[k]
					if over > best:
						best = over
						at = k
				if best > 0.0:
					continue
				var b := bands[at]
				_buf[i] = ramp[b]
				_band[i] = b
				_used[z] = 1

## 立てた筒・円すい・つぼ：profile は [z, 半径] の列（下から）。squash は前後の平たさ。
func lathe(center: Vector2, profile: Array, c: Color, squash := 1.0) -> void:
	var ramp := _ramp(c)
	for k in range(profile.size() - 1):
		var za: float = profile[k][0]
		var zb: float = profile[k + 1][0]
		var ra: float = profile[k][1]
		var rb: float = profile[k + 1][1]
		var slope := (ra - rb) / maxf(zb - za, 0.001)  # 外側へ開く向きの上向き成分
		for z in range(maxi(0, ceili(za)), mini(size.z - 1, floori(zb)) + 1):
			var r := lerpf(ra, rb, (z - za) / maxf(zb - za, 0.001))
			var o := xf * Vector3(center.x, center.y, z)
			for y in range(maxi(0, ceili(o.y - r * squash)), mini(size.y - 1, floori(o.y + r * squash)) + 1):
				for x in range(maxi(0, ceili(o.x - r)), mini(size.x - 1, floori(o.x + r)) + 1):
					var dx := x - o.x
					var dy := (y - o.y) / squash
					var d := sqrt(dx * dx + dy * dy)
					if d > r:
						continue
					var b := MID
					if d > 0.3:
						b = _band_of((dx / d * LX + dy / d * LY + slope * LZ) / sqrt(1.0 + slope * slope))
					if k == profile.size() - 2 and z == floori(zb) and d < r - 1.0:
						b = 4
					var i := z * _slice + y * _row + x
					_buf[i] = ramp[b]
					_band[i] = b
					_used[z] = 1

func has(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < size.x and y < size.y and z < size.z and _buf[z * _slice + y * _row + x] != 0

## 1つ置く。
func dot(p: Vector3, c: Color) -> void:
	p = xf * p
	var q := Vector3i(p.round())
	if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= size.x or q.y >= size.y or q.z >= size.z:
		return
	var i := q.z * _slice + q.y * _row + q.x
	_buf[i] = _ramp(c)[MID]
	_band[i] = MID
	_used[q.z] = 1

## 玉の中にある、もう置いてあるボクセルだけを塗りかえる（模様・腹・ひび。明るさの帯はそのまま）。
func paint(center: Vector3, r: Vector3, c: Color) -> void:
	center = xf * center
	var ramp := _ramp(c)
	for z in range(maxi(0, ceili(center.z - r.z)), mini(size.z - 1, floori(center.z + r.z)) + 1):
		for y in range(maxi(0, ceili(center.y - r.y)), mini(size.y - 1, floori(center.y + r.y)) + 1):
			for x in range(maxi(0, ceili(center.x - r.x)), mini(size.x - 1, floori(center.x + r.x)) + 1):
				var i := z * _slice + y * _row + x
				if _buf[i] == 0:
					continue
				var d := (Vector3(x, y, z) - center) / r
				if d.length_squared() <= 1.0:
					_buf[i] = ramp[_band[i]]

## 前（+y）から見て、列 (x, z) の一番手前のボクセルを塗る（目・口）。xf のひねりは無視して、傾き（y のずれ）だけを受ける。
## limit より奥にしかなければ塗らない。
func front(x: int, z: int, c: Color, limit := 0) -> void:
	var o := xf * Vector3(x, size.y * 0.5, z)
	var qx := roundi(o.x)
	var qz := roundi(o.z)
	if qx < 0 or qz < 0 or qx >= size.x or qz >= size.z:
		return
	for y in range(size.y - 1, limit - 1, -1):
		var i := qz * _slice + y * _row + qx
		if _buf[i] != 0:
			_buf[i] = _ramp(c)[_band[i]]
			return

func front_rect(x0: int, x1: int, z0: int, z1: int, c: Color, limit := 0) -> void:
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			front(x, z, c, limit)

## 玉の中を消す。
func erase(center: Vector3, r: Vector3) -> void:
	center = xf * center
	for z in range(maxi(0, ceili(center.z - r.z)), mini(size.z - 1, floori(center.z + r.z)) + 1):
		for y in range(maxi(0, ceili(center.y - r.y)), mini(size.y - 1, floori(center.y + r.y)) + 1):
			for x in range(maxi(0, ceili(center.x - r.x)), mini(size.x - 1, floori(center.x + r.x)) + 1):
				if ((Vector3(x, y, z) - center) / r).length_squared() <= 1.0:
					_buf[z * _slice + y * _row + x] = 0

## 岩や毛のまだら：色 c のボクセルのうち、かたまり（cell px ごと）の n 分の1を塗りかえる。
func speckle(c: Color, to: Color, n: int, cell := 2, seed_v := 0) -> void:
	var from := _ramp(c)
	var ramp := _ramp(to)
	for z in size.z:
		if _used[z] == 0:
			continue
		for y in size.y:
			var i := z * _slice + y * _row
			for x in size.x:
				var v := _buf[i]
				if v != 0 and v == from[_band[i]] and VoxelDraw.hash3(x / cell + seed_v, y / cell, z / cell, n) == 0:
					_buf[i] = ramp[_band[i]]
				i += 1

## あおむけに倒す（後ろへ倒れて横たわる姿）。
func laid_down() -> VoxelGrid:
	var y_min := size.y
	for y in size.y:
		var hit := false
		for z in size.z:
			var i := z * _slice + y * _row
			for x in size.x:
				if _buf[i + x] != 0:
					hit = true
					break
			if hit:
				break
		if hit:
			y_min = y
			break
	var g := VoxelGrid.new(Vector3i(size.x, size.z, maxi(1, size.y - y_min)))
	for z in size.z:
		if _used[z] == 0:
			continue
		for y in range(y_min, size.y):
			var i := z * _slice + y * _row
			for x in size.x:
				if _buf[i + x] != 0:
					var j := (y - y_min) * g._slice + (size.z - 1 - z) * g._row + x
					g._buf[j] = _buf[i + x]
					g._used[y - y_min] = 1
	return g

func model() -> VoxelModel:
	return VoxelModel.from_sheet(size, _buf.to_byte_array(), _used)
