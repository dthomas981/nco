# Numerically Controlled Oscillator

A VHDL implementation of a numerically controlled oscillator (NCO) and supporting sine lookup-table and linear interpolation components. The design is intended to be usable as a low-level FPGA component across vendors; this repository does not select a device or include a vendor-specific project.

## Components

- `dds` in `src/dds.vhd` combines a phase accumulator with the sine lookup table to provide sine, cosine, and an accumulator rollover pulse.
- `nco` in `src/nco.vhd` provides the phase accumulator and phase-offset interface.
- `sine_lut` in `src/sine_lut.vhd` supports full, half, and quarter-wave tables, selectable rounding, and optional input/output registers.
- `lerp` in `src/lerp.vhd` implements fixed-point linear interpolation.

The DDS generics `N`, `P`, and `A` set the phase accumulator width, lookup-table address width, and output sample width. For clock frequency `f_clk`, output frequency `f_out`, and accumulator width `N`, choose the frequency control word as:

```text
fcw = f_out / f_clk * 2^N
```

`pcw` adds a phase offset. The sine and cosine outputs are signed two's-complement samples. The `pulse` output indicates phase accumulator rollover and is intended as a clock enable where its cycle-level timing jitter is acceptable.

## Simulation

Install GNU Make and [GHDL](https://ghdl.github.io/ghdl/) with VHDL-2008 support. From the repository root:

```sh
make -C tb test
```

This runs the rounding, interpolation, and sine lookup-table testbenches. To generate DDS samples instead, run:

```sh
make -C tb dds-dataset
```

The `tb/dds_dataset_tb.vhd` testbench writes `dds_samples.csv` with `sample_index`, `sine`, and `cosine` columns. The dataset is ignored by Git and is intended for further waveform analysis in mathematical tools such as MATLAB. For example, MATLAB can load it with `readtable('dds_samples.csv')`.

`make -C tb clean` removes GHDL build output. `make -C tb clean-data` removes the generated CSV when it is no longer needed.

## License

This project is distributed under the BSD 3-Clause License. See [LICENSE](LICENSE).
