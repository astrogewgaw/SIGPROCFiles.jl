module SIGPROCFiles

using PackedIntegers
using TimeDomainRadioData:
    DynamicSpectrum,
    ObservationInfo,
    TimeSeries,
    dm,
    info,
    nchans,
    nsamples,
    sampletime,
    starttime

export loadhdr
export loadtim
export loadfil
export savehdr
export savetim
export savefil

struct InvalidFile <: Exception end
Base.showerror(io::IO, _::InvalidFile) = print(io, "This is not a valid SIGPROC file.")

str(s) = String(read(s, read(s, Int32)))
str(s, x) = write(s, Int32(sizeof(x)), x)

const TYPES = Dict(
    :filename => String,
    :telescope_id => Int32,
    :telescope => String,
    :machine_id => Int32,
    :data_type => Int32,
    :rawdatafile => String,
    :source_name => String,
    :barycentric => Int32,
    :pulsarcentric => Int32,
    :az_start => Float64,
    :za_start => Float64,
    :src_raj => Float64,
    :src_dej => Float64,
    :tstart => Float64,
    :tsamp => Float64,
    :nbits => Int32,
    :nsamples => Int32,
    :fch1 => Float64,
    :foff => Float64,
    :fchannel => Float64,
    :nchans => Int32,
    :nifs => Int32,
    :refdm => Float64,
    :flux => Float64,
    :period => Float64,
    :nbeams => Int32,
    :ibeam => Int32,
    :hdrlen => Int32,
    :pb => Float64,
    :ecc => Float64,
    :asini => Float64,
    :orig_hdrlen => Int32,
    :new_hdrlen => Int32,
    :sampsize => Int32,
    :bandwidth => Float64,
    :fbottom => Float64,
    :ftop => Float64,
    :obs_date => String,
    :obs_time => String,
    :signed => Int8,
    :accel => Float64,
)

function loadhdr(f::AbstractString)
    return open(f) do s
        return loadhdr(s)
    end
end

function loadhdr(s::IOStream)
    meta = Dict()
    magic = str(s)
    magic != "HEADER_START" && throw(InvalidFile())
    while true
        key = str(s)
        key == "HEADER_END" && break
        typ = TYPES[Symbol(key)]
        meta[Symbol(key)] = (typ == String) ? str(s) : read(s, typ)
    end
    return meta
end

function savehdr(f::AbstractString, meta)
    return open(f, "w") do s
        return savehdr(s, meta)
    end
end

function savehdr(s::IOStream, meta)
    str(s, "HEADER_START")
    for (key, val) in meta
        typ = TYPES[Symbol(key)]
        str(s, String(key))
        (typ == String) ? str(s, val) : write(s, typ(val))
    end
    return str(s, "HEADER_END")
end

const DTYPES = Dict(
    1 => UInt8, 2 => UInt8, 4 => UInt8, 8 => UInt8, 16 => UInt16, 32 => Float32
)

function get(s, nbits)
    data = reinterpret(DTYPES[nbits], read(s))
    return nbits ∈ [1 2 4] ? unpack(data; n = nbits) : data
end

function put(s, data, nbits)
    typ = DTYPES[nbits]
    data = vec(data)
    return if nbits ∈ [1 2 4]
        write(s, pack(UInt8.(data); n = nbits))
    else
        write(s, sizeof(eltype(data)) == sizeof(typ) ? data : typ.(data))
    end
end

function loadtim(f::AbstractString)
    return open(f) do s
        return loadtim(s)
    end
end

function loadtim(s::IOStream)
    meta = loadhdr(s)
    nbits = meta[:nbits]
    data = get(s, nbits)
    return meta, data
end

function loadfil(f::AbstractString)
    return open(f) do s
        return loadfil(s)
    end
end

function loadfil(s::IOStream)
    meta = loadhdr(s)
    nbits = meta[:nbits]
    data = get(s, nbits)
    data = reshape(data, Int64(meta[:nchans]), :)
    return meta, data
end

function savetim(f::AbstractString, meta, data)
    return open(f, "w") do s
        return savetim(s, meta, data)
    end
end

function savetim(s::IOStream, meta, data)
    savehdr(s, meta)
    return put(s, data, meta[:nbits])
end

function savefil(f::AbstractString, meta, data)
    return open(f, "w") do s
        return savefil(s, meta, data)
    end
end

function savefil(s::IOStream, meta, data)
    savehdr(s, meta)
    return put(s, data, meta[:nbits])
end
include("timedomain.jl")

end
