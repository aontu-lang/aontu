---
description: Carry bytes through a JSON document as base64, base64url or hex text with `encode`, `decode` and the `bytes` type, include a file's bytes with `--bytes-ext`, and bound the numbers of a binary record with the sized names of `aontu:num`.
group: schemas
order: 65
---

# Carry binary data

JSON has no bytes, so binary data crosses as text in a named encoding.
`encode(s, name)` writes a string's UTF-8 bytes in one, and
`decode(t, name)` reads the string back. Bytes that are no string are
a `bytes` value, which reads the same text, and a file's bytes are
one too. The numbers of a binary record are the other half, and
`@"aontu:num"` has a name for each size.

## Encode a string's bytes

`base64` is padded with `=`, `base64url` has no padding, and `hex` is
two lowercase digits per byte. Write this as `secret.aontu`:

<!-- test: scenario carry-binary -->
<!-- test: file secret.aontu -->
```aontu
password: "pa55:wörd"

wire: basic: encode($.password, base64)
wire: url: encode($.password, base64url)
wire: hex: encode($.password, hex)
```

<!-- test: run -->
```sh
$ aontu secret.aontu
{
  "password": "pa55:wörd",
  "wire": {
    "basic": "cGE1NTp3w7ZyZA==",
    "hex": "706135353a77c3b67264",
    "url": "cGE1NTp3w7ZyZA"
  }
}
```

The `ö` is two bytes in UTF-8, so it is `c3b6` in the hex and `w7Z`
in both base64 spellings.

## Decode text from your data

`decode` reads exactly what `encode` writes, with one allowance: hex is
read in either case. Write this as `read.aontu`:

<!-- test: file read.aontu -->
```aontu
token: "eyJ1c2VyIjoiYW5uIn0"
claims: decode($.token, base64url)
upper: decode("6B6579", hex)
```

<!-- test: run -->
```sh
$ aontu read.aontu
{
  "claims": "{\"user\":\"ann\"}",
  "token": "eyJ1c2VyIjoiYW5uIn0",
  "upper": "key"
}
```

Any other spelling of the same bytes is refused, so text from a source
that pads its base64url, or wraps its base64 in lines, has to be
normalised before aontu reads it. Write this as `padded.aontu`:

<!-- test: file padded.aontu -->
```aontu
token: decode("eyJ1c2VyIjoiYW5uIn0=", base64url)
```

<!-- test: run -->
```sh
$ aontu padded.aontu
[aontu/decode_malformed]: Cannot resolve value at path $.token
...
$ echo $?
1
```

## Read raw bytes as a value

A string holds characters, so `decode` refuses bytes that are not
UTF-8: a key, an image or a hash has no string to decode to.
`decode("/wA=", base64)` is refused, since its two bytes, `ff` and
`00`, are not UTF-8. Read such text with `bytes` instead, which takes
the same encodings and makes a value of the bytes. Write this as
`key.aontu`:

<!-- test: file key.aontu -->
```aontu
key: bytes("ff00", "hex") & len(2)
key: bytes("/wA=")
hex: encode($.key, "hex")
```

<!-- test: run -->
```sh
$ aontu key.aontu
{
  "hex": "ff00",
  "key": "/wA="
}
```

The two spellings are one value, and `len` counts its two bytes. A
value generates as base64, whatever encoding it was read in.

A string in your data never becomes a `bytes` value. Check its text
in its encoding with `format` instead. Write this as `data.aontu`:

<!-- test: file data.aontu -->
```aontu
key: string & format("base64")
key: "/wA="
```

<!-- test: run -->
```sh
$ aontu data.aontu
{
  "key": "/wA="
}
```

## Include a file's bytes

A key, an image or any other file that is no text is read whole, as
one `bytes` value, by an include whose extension `--bytes-ext` names.
The value is the one `bytes` makes, so `len` bounds its size. Write
`stamp.bin`:

<!-- test: file stamp.bin -->
```
v1
```

and load it in `stamp.aontu`:

<!-- test: file stamp.aontu -->
```aontu
stamp: @"./stamp.bin" & len(max(4096))
hex: encode($.stamp, "hex")
```

<!-- test: run -->
```sh
$ aontu --bytes-ext bin stamp.aontu
{
  "hex": "76310a",
  "stamp": "djEK"
}
```

Without the flag the include is refused, since no format is named
`.bin`:

<!-- test: run -->
```sh
$ aontu stamp.aontu
[aontu/include_extension]: include not readable: ./stamp.bin (extension: .bin)
...
$ echo $?
1
```

A package that carries such a file lists the extension in its
`pkg.aontu` instead, and whoever imports it passes no flag. Write
`pkg.aontu`:

<!-- test: file pkg.aontu -->
```aontu
pkg: { path:"corp.example/stamp" bytes_ext: ["bin"] }
```

<!-- test: run -->
```sh
$ aontu stamp.aontu
{
  "hex": "76310a",
  "stamp": "djEK"
}
```

## Bound the numbers of a binary record

A header, a packet or a file record holds fixed-width numbers, and
`@"aontu:num"` names each width under `$.aontu.Num`: `Int8` to
`Int128`, `Uint8` to `Uint128`, and `Float32`. Write this as
`header.aontu`:

<!-- test: file header.aontu -->
```aontu
@"aontu:num"

Header: type({
  version: $.aontu.Num.Uint8
  length: $.aontu.Num.Uint32
  checksum: $.aontu.Num.Uint64
  offset: $.aontu.Num.Int16
})

frame: $.Header & {
  version: 2
  length: 4096
  checksum: 0d18446744073709551615
  offset: -12
}
```

<!-- test: run -->
```sh
$ aontu header.aontu
{
  "aontu": {
    "Num": {}
  },
  "frame": {
    "checksum": 18446744073709551615,
    "length": 4096,
    "offset": -12,
    "version": 2
  }
}
```

A 64-bit value past 2^53 is written as a `0d` literal, which keeps
every digit. A value past a width is refused at its field. Write this
as `wide.aontu`:

<!-- test: file wide.aontu -->
```aontu
@"aontu:num"

frame: version: $.aontu.Num.Uint8 & 256
```

<!-- test: run -->
```sh
$ aontu wide.aontu
[aontu/constraint]: Cannot unify values at path $.frame.version
...
$ echo $?
1
```

To build names of your own on the bundled ones, such as a port that
is a `Uint16` above zero, see [name a reusable
constraint](name-a-reusable-constraint.md). Every name and bound is
listed in [the `aontu:num` sized
numbers](../reference-language.md#the-aontunum-sized-numbers), the
encodings in [Encodings: `encode` and
`decode`](../reference-language.md#encodings-encode-and-decode), the
type in [Bytes: `bytes`](../reference-language.md#bytes-bytes), and the
include in [Bytes:
`--bytes-ext`](../reference-language.md#bytes---bytes-ext).
