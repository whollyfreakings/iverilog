# Icarus Verilog, WhollyFreakings fork

This is a fork of [Icarus Verilog](https://github.com/steveicarus/iverilog) by
Stephen Williams and contributors. We use Icarus for our own FPGA work. Here we
collect fixes and SystemVerilog features while they are on their way upstream.

The original project is the place for releases, documentation and general bug
reports. The [original README](../README.md) is unchanged.

## Branches

| Branch | Content |
|---|---|
| `master` | Plain copy of upstream `master`, updated daily. No changes of ours. |
| `whollyfreakings` | Upstream plus the changes listed below. |
| one branch per change | The same change alone, as offered upstream. |

A change enters `whollyfreakings` only after it has passed the full Icarus
regression suite on Linux and Windows and an independent second check. When
upstream accepts a change, or solves the problem in another way, we drop ours.

## Changes compared to upstream

None yet.

## In preparation

- Unpacked structs with integral members
  ([#266](https://github.com/steveicarus/iverilog/issues/266))
- Part selects that reach beyond a packed struct member
- A compiler abort with `-Wselect-range` on packed arrays

## License

GPL-2.0 or later, like Icarus Verilog. See [COPYING](../COPYING).
