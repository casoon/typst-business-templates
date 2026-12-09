// QR Code encoder in plain Typst (ISO/IEC 18004, byte mode, error correction level M,
// versions 1-25 = up to 997 bytes; enough for the EPC payload of a SEPA credit transfer and the
// Swiss QR-bill, whose maximum is 997 characters).
// No package dependency: the symbol is built as one SVG path and embedded as an image.

#let _xor(a, b) = a.bit-xor(b)
#let _shl(a, n) = a.bit-lshift(n)

#let _gf-exp = {
  let t = ()
  let x = 1
  for _ in range(255) {
    t.push(x)
    x = x * 2
    if x >= 256 { x = _xor(x, 0x11d) }
  }
  t + t
}
#let _gf-log = {
  let t = (0,) * 256
  for i in range(255) { t.at(_gf-exp.at(i)) = i }
  t
}
#let _gf-mul(a, b) = if a == 0 or b == 0 { 0 } else { _gf-exp.at(_gf-log.at(a) + _gf-log.at(b)) }

/// Reed-Solomon remainder of `data` for `n` error correction codewords.
#let _rs-remainder(data, n) = {
  let g = (1,)
  for i in range(n) {
    let ng = (0,) * (g.len() + 1)
    for j in range(g.len()) {
      ng.at(j) = _xor(ng.at(j), g.at(j))
      ng.at(j + 1) = _xor(ng.at(j + 1), _gf-mul(g.at(j), _gf-exp.at(i)))
    }
    g = ng
  }
  let gen = g.slice(1)
  let rem = (0,) * n
  for b in data {
    let f = _xor(b, rem.first())
    rem = rem.slice(1) + (0,)
    for j in range(n) { rem.at(j) = _xor(rem.at(j), _gf-mul(gen.at(j), f)) }
  }
  rem
}

// Level M: (EC codewords per block, blocks of group 1, data codewords of group 1, blocks of group 2, data codewords of group 2)
#let _versions = (
  (10, 1, 16, 0, 0), (16, 1, 28, 0, 0), (26, 1, 44, 0, 0), (18, 2, 32, 0, 0),
  (24, 2, 43, 0, 0), (16, 4, 27, 0, 0), (18, 4, 31, 0, 0), (22, 2, 38, 2, 39),
  (22, 3, 36, 2, 37), (26, 4, 43, 1, 44), (30, 1, 50, 4, 51), (22, 6, 36, 2, 37),
  (22, 8, 37, 1, 38), (24, 4, 40, 5, 41), (24, 5, 41, 5, 42), (28, 7, 45, 3, 46),
  (28, 10, 46, 1, 47), (26, 9, 43, 4, 44), (26, 3, 44, 11, 45), (26, 3, 41, 13, 42),
  (26, 17, 42, 0, 0), (28, 17, 46, 0, 0), (28, 4, 47, 14, 48), (28, 6, 45, 14, 46),
  (28, 8, 47, 13, 48),
)
#let _align = (
  (), (6, 18), (6, 22), (6, 26), (6, 30), (6, 34), (6, 22, 38), (6, 24, 42),
  (6, 26, 46), (6, 28, 50), (6, 30, 54), (6, 32, 58), (6, 34, 62),
  (6, 26, 46, 66), (6, 26, 48, 70), (6, 26, 50, 74), (6, 30, 54, 78), (6, 30, 56, 82),
  (6, 30, 58, 86), (6, 34, 62, 90), (6, 28, 50, 72, 94), (6, 26, 50, 74, 98),
  (6, 30, 54, 78, 102), (6, 28, 54, 80, 106), (6, 32, 58, 84, 110),
)

#let _bits(value, count) = range(count - 1, -1, step: -1).map(i => calc.rem(calc.quo(value, calc.pow(2, i)), 2))

#let _mask-hit(mask, x, y) = (
  if mask == 0 { calc.rem(x + y, 2) == 0 }
  else if mask == 1 { calc.rem(y, 2) == 0 }
  else if mask == 2 { calc.rem(x, 3) == 0 }
  else if mask == 3 { calc.rem(x + y, 3) == 0 }
  else if mask == 4 { calc.rem(calc.quo(x, 3) + calc.quo(y, 2), 2) == 0 }
  else if mask == 5 { calc.rem(x * y, 2) + calc.rem(x * y, 3) == 0 }
  else if mask == 6 { calc.rem(calc.rem(x * y, 2) + calc.rem(x * y, 3), 2) == 0 }
  else { calc.rem(calc.rem(x + y, 2) + calc.rem(x * y, 3), 2) == 0 }
)

/// 15 format bits (level M, given mask), most significant bit first via `bit(i)` = bit i.
#let _format-bits(mask) = {
  let rem = mask * 1024
  for i in range(14, 9, step: -1) {
    if calc.rem(calc.quo(rem, calc.pow(2, i)), 2) == 1 { rem = _xor(rem, _shl(0x537, i - 10)) }
  }
  _xor(mask * 1024 + rem, 0x5412)
}

#let _version-bits(version) = {
  let rem = version
  for _ in range(12) { rem = _xor(_shl(rem, 1), calc.quo(rem, 2048) * 0x1F25) }
  version * 4096 + rem
}

#let _penalty(m, size) = {
  let rows = range(size).map(y => range(size).map(x => str(m.at(y * size + x))).join())
  let cols = range(size).map(x => range(size).map(y => str(m.at(y * size + x))).join())
  let score = 0
  // N1 runs of five or more, N3 finder-like patterns
  for line in rows + cols {
    for run in line.matches(regex("0{5,}|1{5,}")) { score += run.text.len() - 2 }
    for i in range(size - 10) {
      let w = line.slice(i, i + 11)
      if w == "10111010000" or w == "00001011101" { score += 40 }
    }
  }
  // N2 blocks of 2x2
  for y in range(size - 1) {
    for x in range(size - 1) {
      let v = m.at(y * size + x)
      if v == m.at(y * size + x + 1) and v == m.at((y + 1) * size + x) and v == m.at((y + 1) * size + x + 1) { score += 3 }
    }
  }
  // N4 dark share
  let dark = m.sum()
  score + 10 * calc.floor(calc.abs(dark * 100 / (size * size) - 50) / 5)
}

/// Module matrix (flat array of 0/1, row by row) and side length of the QR Code for `content` (string).
#let qr-matrix(content) = {
  let data = array(bytes(content))
  // smallest version that fits
  let version = none
  for v in range(1, 26) {
    let info = _versions.at(v - 1)
    let capacity = info.at(1) * info.at(2) + info.at(3) * info.at(4)
    let overhead = if v < 10 { 12 } else { 20 }
    if overhead + 8 * data.len() <= 8 * capacity { version = v; break }
  }
  assert(version != none, message: "qr: content longer than 997 bytes")
  let info = _versions.at(version - 1)
  let capacity = info.at(1) * info.at(2) + info.at(3) * info.at(4)

  // data bit stream
  let bits = (0, 1, 0, 0) + _bits(data.len(), if version < 10 { 8 } else { 16 })
  for b in data { bits += _bits(b, 8) }
  bits += (0,) * calc.min(4, capacity * 8 - bits.len())
  bits += (0,) * calc.rem(8 - calc.rem(bits.len(), 8), 8)
  let codewords = range(calc.quo(bits.len(), 8)).map(i => bits.slice(i * 8, i * 8 + 8).fold(0, (a, b) => a * 2 + b))
  let pad = (0xEC, 0x11)
  let k = 0
  while codewords.len() < capacity { codewords.push(pad.at(calc.rem(k, 2))); k += 1 }

  // blocks, error correction, interleaving
  let blocks = ()
  let pos = 0
  for (count, size) in ((info.at(1), info.at(2)), (info.at(3), info.at(4))) {
    for _ in range(count) {
      blocks.push(codewords.slice(pos, pos + size))
      pos += size
    }
  }
  let ecs = blocks.map(b => _rs-remainder(b, info.at(0)))
  let stream = ()
  for i in range(blocks.map(b => b.len()).fold(0, calc.max)) {
    for b in blocks { if i < b.len() { stream.push(b.at(i)) } }
  }
  for i in range(info.at(0)) { for e in ecs { stream.push(e.at(i)) } }
  let stream-bits = ()
  for c in stream { stream-bits += _bits(c, 8) }

  // function patterns
  let size = 17 + 4 * version
  let m = (0,) * (size * size)
  let fn = (false,) * (size * size)
  let sets = ()
  for (cx, cy) in ((0, 0), (size - 7, 0), (0, size - 7)) {
    for dy in range(-1, 8) {
      for dx in range(-1, 8) {
        let x = cx + dx
        let y = cy + dy
        if x >= 0 and x < size and y >= 0 and y < size {
          let d = calc.max(calc.abs(dx - 3), calc.abs(dy - 3))
          let inside = dx >= 0 and dx <= 6 and dy >= 0 and dy <= 6
          sets.push((x, y, if inside and d != 2 { 1 } else { 0 }))
        }
      }
    }
  }
  for i in range(8, size - 8) {
    sets.push((i, 6, if calc.rem(i, 2) == 0 { 1 } else { 0 }))
    sets.push((6, i, if calc.rem(i, 2) == 0 { 1 } else { 0 }))
  }
  let centers = _align.at(version - 1)
  for ay in centers {
    for ax in centers {
      let on-finder = (ax == 6 and ay == 6) or (ax == 6 and ay == centers.last()) or (ax == centers.last() and ay == 6)
      if not on-finder {
        for dy in range(-2, 3) {
          for dx in range(-2, 3) { sets.push((ax + dx, ay + dy, if calc.max(calc.abs(dx), calc.abs(dy)) != 1 { 1 } else { 0 })) }
        }
      }
    }
  }
  // reserve format and version areas
  for i in range(9) { fn.at(8 * size + i) = true; fn.at(i * size + 8) = true }
  for i in range(8) { fn.at(8 * size + size - 1 - i) = true; fn.at((size - 1 - i) * size + 8) = true }
  if version >= 7 {
    let vb = _version-bits(version)
    for i in range(18) {
      let bit = calc.rem(calc.quo(vb, calc.pow(2, i)), 2)
      let a = size - 11 + calc.rem(i, 3)
      let b = calc.quo(i, 3)
      sets.push((a, b, bit))
      sets.push((b, a, bit))
    }
  }
  sets.push((8, size - 8, 1))
  for (x, y, v) in sets { m.at(y * size + x) = v; fn.at(y * size + x) = true }

  // data placement (zig-zag)
  let i = 0
  let right = size - 1
  while right >= 1 {
    if right == 6 { right = 5 }
    for vert in range(size) {
      for j in range(2) {
        let x = right - j
        let upward = calc.rem(calc.quo(right + 1, 1), 4) < 2
        let y = if upward { size - 1 - vert } else { vert }
        if not fn.at(y * size + x) {
          if i < stream-bits.len() { m.at(y * size + x) = stream-bits.at(i) }
          i += 1
        }
      }
    }
    right -= 2
  }

  // choose the mask with the lowest penalty
  let best = none
  let best-score = none
  for mask in range(8) {
    let t = m
    for y in range(size) {
      for x in range(size) {
        if not fn.at(y * size + x) and _mask-hit(mask, x, y) { t.at(y * size + x) = 1 - t.at(y * size + x) }
      }
    }
    let f = _format-bits(mask)
    let fb(n) = calc.rem(calc.quo(f, calc.pow(2, n)), 2)
    for n in range(0, 6) { t.at(n * size + 8) = fb(n) }
    t.at(7 * size + 8) = fb(6)
    t.at(8 * size + 8) = fb(7)
    t.at(8 * size + 7) = fb(8)
    for n in range(9, 15) { t.at(8 * size + 14 - n) = fb(n) }
    for n in range(0, 8) { t.at(8 * size + size - 1 - n) = fb(n) }
    for n in range(8, 15) { t.at((size - 15 + n) * size + 8) = fb(n) }
    let score = _penalty(t, size)
    if best-score == none or score < best-score { best = t; best-score = score }
  }
  (modules: best, size: size)
}

/// QR Code for `content` as an image of the given `width` including `quiet` modules of white border
/// on each side (default: the four-module quiet zone; 0 = the symbol only).
#let qr-code(content, width: 36mm, alt: "QR code", quiet: 4) = {
  let q = qr-matrix(content)
  let full = q.size + 2 * quiet
  let path = ""
  for y in range(q.size) {
    let x = 0
    while x < q.size {
      if q.modules.at(y * q.size + x) == 1 {
        let start = x
        while x < q.size and q.modules.at(y * q.size + x) == 1 { x += 1 }
        path += "M" + str(start + quiet) + " " + str(y + quiet) + "h" + str(x - start) + "v1h-" + str(x - start) + "z"
      } else { x += 1 }
    }
  }
  let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 " + str(full) + " " + str(full) + "\" shape-rendering=\"crispEdges\"><rect width=\"" + str(full) + "\" height=\"" + str(full) + "\" fill=\"#fff\"/><path d=\"" + path + "\" fill=\"#000\"/></svg>"
  image(bytes(svg), format: "svg", width: width, alt: alt)
}
