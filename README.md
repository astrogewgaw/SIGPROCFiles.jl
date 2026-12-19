<div align="center">
<h1><code>SIGPROCFiles.jl</code></h1>
<h4><i>I/O for SIGPROC filterbank and time series files, in Julia.</i></h4>
<br/>

![License][license]
![GitHub Stars][stars]
[![Gitmoji Badge][gitmoji_badge]][gitmoji]
[![CI][ci_badge]][ci]
[![Coverage][coverage_badge]][coverage]
[![Code Style: Blue][blue_badge]][blue]
[![Code Style: Runic][runic_badge]][runic]

<br/>
</div>

<div align="justify">

This package loads and saves [**`SIGPROC`**][sigproc] filterbank (`*.fil`) and time series (`*.tim`) files, in pure Julia. These formats are used by the `SIGPROC` library, and are used and supported by a vast number of radio telescopes and libraries. Currently, the following features are already present, or planned for future releases:

- [x] Loading SIGPROC filterbank files.
- [x] Loading SIGPROC time series data.
- [x] Saving SIGPROC filterbank files.
- [x] Saving SIGPROC time series data.
- [x] Support for 8/16/32-bit filterbank and time series data.
- [x] Support for 1/2/4-bit filterbank data (via [**`PackedIntegers.jl`**][PI]).
- [ ] Memory mapping, for files too large to be read directly into memory.

Install it by typing and running:

```bash
] add SIGPROCFiles
```

in the Julia REPL.

## Usage

```julia
using SIGPROCFiles

meta = loadhdr("obs.fil")                # a Dict of the header's fields
meta, data = loadfil("obs.fil")          # data: an nchans × nsamples matrix
meta, data = loadtim("obs.tim")          # data: a vector

savefil("copy.fil", meta, data)
savetim("copy.tim", meta, data)
```

The data are read at the bit depth in the header, `nbits`: 1, 2 and 4-bit samples are unpacked to `UInt8`, 8 and 16-bit samples are read as unsigned integers, and 32-bit samples as floats. Saving packs them back to the same depth.

## TimeDomainRadioData

Filterbank files also load into, and save from, the containers of [**`TimeDomainRadioData.jl`**][tdd], which keep their metadata (frequencies, sampling time, start time, DM, source, telescope, position) and are taken by other packages, such as the `*Dedispersion.jl` packages:

```julia
using SIGPROCFiles, TimeDomainRadioData

ds = loadfil(DynamicSpectrum, "obs.fil")   # a DynamicSpectrum
ts = loadtim(TimeSeries, "obs.tim")        # a TimeSeries

savefil("new.fil", ds)
savetim("new.tim", ts)
```

Header fields that the containers do not hold are kept in their `info`, so they survive a round trip.

</div>

[gitmoji]: https://gitmoji.dev
[sigproc]: https://sigproc.sourceforge.net
[PI]: https://github.com/astrogewgaw/PackedIntegers.jl
[tdd]: https://github.com/astrogewgaw/TimeDomainRadioData.jl
[gitmoji_badge]: https://img.shields.io/badge/gitmoji-%20😜%20😍-FFDD67.svg?style=for-the-badge
[stars]: https://img.shields.io/github/stars/astrogewgaw/SIGPROCFiles.jl?style=for-the-badge
[license]: https://img.shields.io/github/license/astrogewgaw/SIGPROCFiles.jl?style=for-the-badge
[ci]: https://github.com/astrogewgaw/SIGPROCFiles.jl/actions/workflows/CI.yml
[ci_badge]: https://img.shields.io/github/actions/workflow/status/astrogewgaw/SIGPROCFiles.jl/CI.yml?branch=main&label=CI&style=for-the-badge
[coverage]: https://codecov.io/gh/astrogewgaw/SIGPROCFiles.jl
[coverage_badge]: https://img.shields.io/codecov/c/github/astrogewgaw/SIGPROCFiles.jl?style=for-the-badge
[blue]: https://github.com/JuliaDiff/BlueStyle
[blue_badge]: https://img.shields.io/badge/code%20style-blue-4495d1.svg?style=for-the-badge
[runic]: https://github.com/fredrikekre/Runic.jl
[runic_badge]: https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black?style=for-the-badge
