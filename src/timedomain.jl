# Methods on TimeDomainRadioData's containers.

# Header keys always rebuilt from the typed fields on save, and so kept out of
# `info.extras`. All other keys go through `extras`. That includes the optional
# keys with a typed counterpart (`source_name`, `telescope`, `barycentric`,
# `refdm`, `src_raj`, `src_dej`): there the raw value records that the key was
# present, and the typed field supplies the value written back.
const STRUCTURAL = (:nbits, :tsamp, :tstart)
# Filterbank-only structural keys. In a .tim header they are informational
# (the frequency the series came from), so they stay in `extras`.
const FILSTRUCTURAL = (STRUCTURAL..., :nchans, :fch1, :foff)

# SIGPROC packs angles as sexagesimal numbers: RA as hhmmss.s, Dec as ±ddmmss.s.
function sexa2deg(x::Real, scale::Real)
    s, a = sign(x), abs(x)
    d = fld(a, 10000)
    m = fld(a - 10000d, 100)
    sec = a - 10000d - 100m
    return s * scale * (d + m / 60 + sec / 3600)
end

function deg2sexa(v::Real, scale::Real)
    s, a = sign(v), abs(v) / scale
    d = floor(a)
    m = floor(60 * (a - d))
    sec = 3600 * (a - d) - 60m
    return s * (10000d + 100m + sec)
end

function obsinfo(meta, structural)
    extras = Dict{Symbol, Any}(Symbol(k) => v for (k, v) in meta if Symbol(k) ∉ structural)
    return ObservationInfo(;
        source = Base.get(meta, :source_name, ""),
        telescope = Base.get(meta, :telescope, ""),
        ra = haskey(meta, :src_raj) ? sexa2deg(meta[:src_raj], 15) : NaN,
        dec = haskey(meta, :src_dej) ? sexa2deg(meta[:src_dej], 1) : NaN,
        barycentric = Base.get(meta, :barycentric, 0) != 0,
        nbits = Int(meta[:nbits]),
        extras,
    )
end

# Write the packed angle stored at load time unless the angle has since changed.
function angle(info, key, deg, scale)
    isnan(deg) && return nothing
    raw = Base.get(info.extras, key, nothing)
    return if raw !== nothing && isapprox(sexa2deg(raw, scale), deg; atol = 1.0e-9)
        raw
    else
        deg2sexa(deg, scale)
    end
end

defaultnbits(::Type{UInt8}) = 8
defaultnbits(::Type{UInt16}) = 16
defaultnbits(::Type) = 32

function header(x, data_type)
    i = info(x)
    meta = Dict{Symbol, Any}(k => v for (k, v) in i.extras if k ∉ (:src_raj, :src_dej))
    haskey(meta, :data_type) || (meta[:data_type] = data_type)
    haskey(meta, :nsamples) && (meta[:nsamples] = nsamples(x))
    # Optional keys: written if they were in the original header or are now set.
    (haskey(meta, :source_name) || !isempty(i.source)) && (meta[:source_name] = i.source)
    (haskey(meta, :telescope) || !isempty(i.telescope)) && (meta[:telescope] = i.telescope)
    (haskey(meta, :barycentric) || i.barycentric) &&
        (meta[:barycentric] = Int(i.barycentric))
    (haskey(meta, :refdm) || dm(x) != 0) && (meta[:refdm] = dm(x))
    (ra = angle(i, :src_raj, i.ra, 15)) === nothing || (meta[:src_raj] = ra)
    (dec = angle(i, :src_dej, i.dec, 1)) === nothing || (meta[:src_dej] = dec)
    meta[:nbits] = i.nbits > 0 ? i.nbits : defaultnbits(eltype(x))
    meta[:tsamp] = sampletime(x)
    meta[:tstart] = starttime(x)
    return meta
end

function loadfil(::Type{DynamicSpectrum}, f)
    meta, data = loadfil(f)
    return DynamicSpectrum(
        data,
        meta[:fch1],
        meta[:foff],
        meta[:tsamp],
        meta[:tstart],
        Base.get(meta, :refdm, 0.0),
        obsinfo(meta, FILSTRUCTURAL),
    )
end

function loadtim(::Type{TimeSeries}, f)
    meta, data = loadtim(f)
    return TimeSeries(
        data,
        meta[:tsamp],
        meta[:tstart],
        Base.get(meta, :refdm, 0.0),
        obsinfo(meta, STRUCTURAL),
    )
end

function savefil(f, ds::DynamicSpectrum)
    meta = header(ds, 1)
    meta[:nchans] = nchans(ds)
    meta[:fch1] = ds.fch1
    meta[:foff] = ds.foff
    haskey(meta, :nifs) || (meta[:nifs] = 1)
    return savefil(f, meta, parent(ds))
end

function savetim(f, ts::TimeSeries)
    meta = header(ts, 2)
    return savetim(f, meta, parent(ts))
end
