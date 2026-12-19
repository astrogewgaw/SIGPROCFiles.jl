using Aqua
using Test
using SIGPROCFiles
using TimeDomainRadioData

@testset "SIGPROCFiles.jl" begin
    @testset "Header data" begin
        m = SIGPROCFiles.loadhdr("./data/test.fil")
        @test m == Dict(
            :az_start => -1.0,
            :barycentric => 0,
            :data_type => 0,
            :fch1 => 1465.0,
            :foff => -1.0,
            :ibeam => 0,
            :machine_id => 0,
            :nbeams => 1,
            :nbits => 8,
            :nchans => 336,
            :nifs => 1,
            :pulsarcentric => 0,
            :rawdatafile => "./small.fil",
            :source_name => "src1",
            :src_dej => 135752.112,
            :src_raj => 122637.6361,
            :telescope_id => 6,
            :tsamp => 0.00126646875,
            :tstart => 58682.620316710374,
            :za_start => -1.0,
        )
    end

    @testset "Filterbank data" begin
        _, d = SIGPROCFiles.loadfil("./data/test_1bit.fil")
        @test all(d[65, 101:110] .≈ [1, 1, 0, 0, 0, 0, 0, 0, 1, 1])

        _, d = SIGPROCFiles.loadfil("./data/test_2bit.fil")
        @test all(d[65, 101:110] .≈ [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

        _, d = SIGPROCFiles.loadfil("./data/test_4bit.fil")
        @test all(d[65, 101:110] .≈ [7, 4, 3, 11, 6, 10, 10, 9, 6, 7])

        _, d = SIGPROCFiles.loadfil("./data/test_8bit.fil")
        @test all(d[65, 101:110] .≈ [121, 94, 94, 124, 151, 118, 132, 74, 112, 65])

        _, d = SIGPROCFiles.loadfil("./data/test_32bit.fil")
        @test all(
            d[65, 101:110] .≈ [
                1.166237,
                -0.84468514,
                0.874816,
                1.4028563,
                -0.98618776,
                -0.80890864,
                -1.6307002,
                1.1306021,
                0.50498164,
                -1.6316832,
            ],
        )
    end

    @testset "Time series data" begin
        for fname in ["test_i8.tim", "test_ui8.tim", "test_f32.tim"]
            _, d = SIGPROCFiles.loadtim("./data/$fname")
            @test all(
                d .≈ [
                    0.0,
                    1.0,
                    2.0,
                    3.0,
                    4.0,
                    5.0,
                    6.0,
                    7.0,
                    8.0,
                    9.0,
                    10.0,
                    11.0,
                    12.0,
                    13.0,
                    14.0,
                    15.0,
                ],
            )
        end
    end

    @testset "Round trips" begin
        mktempdir() do dir
            m = SIGPROCFiles.loadhdr("./data/test.fil")
            SIGPROCFiles.savehdr("$dir/test.hdr", m)
            @test SIGPROCFiles.loadhdr("$dir/test.hdr") == m

            for nbits in [1, 2, 4, 8, 32]
                fname = "./data/test_$(nbits)bit.fil"
                m, d = SIGPROCFiles.loadfil(fname)
                SIGPROCFiles.savefil("$dir/out.fil", m, d)
                @test filesize("$dir/out.fil") == filesize(fname)
                @test SIGPROCFiles.loadfil("$dir/out.fil") == (m, d)
            end

            for fname in ["test_i8.tim", "test_ui8.tim", "test_f32.tim"]
                m, d = SIGPROCFiles.loadtim("./data/$fname")
                SIGPROCFiles.savetim("$dir/out.tim", m, d)
                @test filesize("$dir/out.tim") == filesize("./data/$fname")
                @test SIGPROCFiles.loadtim("$dir/out.tim") == (m, d)
            end
        end
    end

    @testset "TimeDomainRadioData extension" begin
        ds = loadfil(DynamicSpectrum, "./data/test_8bit.fil")
        m, d = loadfil("./data/test_8bit.fil")
        @test ds isa DynamicSpectrum{UInt8}
        @test parent(ds) == d
        @test nchans(ds) == m[:nchans]
        @test ds.fch1 == m[:fch1] && ds.foff == m[:foff]
        @test sampletime(ds) == m[:tsamp] && starttime(ds) == m[:tstart]
        @test source(ds) == m[:source_name]
        @test info(ds).nbits == 8

        # src_raj = 122637.6361 (12h26m37.6361s), src_dej = 135752.112 (+13°57'52.112")
        h = SIGPROCFiles.loadhdr("./data/test.fil")
        i = info(loadfil(DynamicSpectrum, "./data/test.fil"))
        @test i.ra ≈ 15 * (12 + 26 / 60 + 37.6361 / 3600)
        @test i.dec ≈ 13 + 57 / 60 + 52.112 / 3600
        @test h[:src_raj] == 122637.6361

        ts = loadtim(TimeSeries, "./data/test_f32.tim")
        @test ts == 0:15
        @test dm(ts) == 26.31
        @test info(ts).dec < 0

        mktempdir() do dir
            for nbits in [1, 2, 4, 8, 32]
                fname = "./data/test_$(nbits)bit.fil"
                savefil("$dir/out.fil", loadfil(DynamicSpectrum, fname))
                @test filesize("$dir/out.fil") == filesize(fname)
                @test loadfil("$dir/out.fil") == loadfil(fname)
            end

            for fname in ["test_i8.tim", "test_ui8.tim", "test_f32.tim"]
                savetim("$dir/out.tim", loadtim(TimeSeries, "./data/$fname"))
                @test filesize("$dir/out.tim") == filesize("./data/$fname")
                @test loadtim("$dir/out.tim") == loadtim("./data/$fname")
            end

            # Edited metadata is written, not the stale values loaded from disk.
            orig = loadfil(DynamicSpectrum, "./data/test.fil")
            oi = info(orig)
            moved = ObservationInfo(;
                source = "moved",
                ra = oi.ra + 1,
                dec = -oi.dec,
                nbits = oi.nbits,
                extras = oi.extras,
            )
            savefil(
                "$dir/out.fil",
                DynamicSpectrum(
                    parent(orig),
                    orig.fch1,
                    orig.foff,
                    orig.tsamp,
                    orig.tstart,
                    10.0,
                    moved,
                ),
            )
            back = loadfil(DynamicSpectrum, "$dir/out.fil")
            @test source(back) == "moved"
            @test info(back).ra ≈ oi.ra + 1
            @test info(back).dec ≈ -oi.dec
            @test dm(back) == 10

            # Data built in memory, with no header to inherit.
            new = DynamicSpectrum(
                rand(Float32, 16, 100);
                fch1 = 1400,
                foff = -0.5,
                tsamp = 1.0e-4,
                tstart = 60000,
            )
            savefil("$dir/new.fil", new)
            back = loadfil(DynamicSpectrum, "$dir/new.fil")
            @test parent(back) == parent(new)
            @test (back.fch1, back.foff, back.tsamp, back.tstart) ==
                (1400, -0.5, 1.0e-4, 60000)
            @test info(back).nbits == 32
        end
    end

    @testset "Aqua" begin
        Aqua.test_all(SIGPROCFiles)
    end
end
