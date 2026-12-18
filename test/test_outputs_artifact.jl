const SOLVED_CASE = "matpower_case2_sys"

_artifact_reader(dir) = IS.open_outputs_reader(dir)

function _component_names(sys::PSY.System)
    return sort!([
        string(nameof(typeof(c))) * "/" * PSY.get_name(c) for
        c in PSY.get_components(PSY.Component, sys)
    ])
end

@testset "has_outputs" begin
    @test has_outputs(MatpowerTestSystems, SOLVED_CASE)
    @test has_outputs(PSSEParsingTestSystems, "pti_case14_sys")
    @test !has_outputs(PSITestSystems, "c_sys5")
    @test_throws ErrorException has_outputs(PSITestSystems, "no_such_case")
end

@testset "build_system_with_outputs" begin
    (sys, dir) = build_system_with_outputs(MatpowerTestSystems, SOLVED_CASE)
    @test sys isa PSY.System
    @test _component_names(sys) ==
          _component_names(build_system(MatpowerTestSystems, SOLVED_CASE))

    reader = _artifact_reader(dir)
    entries = IS.list_datasets(reader, "model")
    @test length(entries) == 6
    @test "PowerFlowVoltageMagnitude__ACBus" in entries
    @test "PowerFlowVoltageAngle__ACBus" in entries
    (voltages, _) =
        IS.read_dataset(Float64, reader, "model", "PowerFlowVoltageMagnitude__ACBus")
    @test size(voltages) == (length(PSY.get_components(PSY.ACBus, sys)), 1)

    stamp = mtime(joinpath(dir, "outputs.json"))
    (_, dir2) = build_system_with_outputs(MatpowerTestSystems, SOLVED_CASE)
    @test dir2 == dir
    @test mtime(joinpath(dir2, "outputs.json")) == stamp

    sleep(1.1)
    (_, dir3) = build_system_with_outputs(
        MatpowerTestSystems, SOLVED_CASE; force_build = true,
    )
    @test dir3 == dir
    @test mtime(joinpath(dir3, "outputs.json")) > stamp
    reader = _artifact_reader(dir3)
    @test length(IS.list_datasets(reader, "model")) == 6
end

@testset "build_system_with_outputs: system keywords skip the cache" begin
    (sys, dir) = build_system_with_outputs(
        MatpowerTestSystems, SOLVED_CASE; runchecks = false,
    )
    @test sys isa PSY.System
    @test isfile(joinpath(dir, "outputs.json"))
    @test dir != last(build_system_with_outputs(MatpowerTestSystems, SOLVED_CASE))
end

@testset "build_system_with_outputs: a hand-built case has no artifact" begin
    err = try
        build_system_with_outputs(PSITestSystems, "c_sys5")
        nothing
    catch e
        e
    end
    @test err isa ArgumentError
    @test occursin("PSITestSystems", err.msg)
    @test occursin("c_sys5", err.msg)
end

@testset "clearing a serialized system removes its artifact" begin
    (_, dir) = build_system_with_outputs(MatpowerTestSystems, SOLVED_CASE)
    @test isdir(dir)
    PSB.clear_serialized_system(SOLVED_CASE)
    @test !isdir(dir)
end

@testset "the artifact describes the buses of the System" begin
    for (category, name) in (
        (MatpowerTestSystems, SOLVED_CASE),
        (PSSEParsingTestSystems, "pti_case14_sys"),
        (PSSEParsingTestSystems, "psse_RTS_GMLC_sys"),
    )
        (sys, dir) = build_system_with_outputs(category, name)
        reader = _artifact_reader(dir)
        axis = IS.read_axis_data(reader, "model", "ACBus")
        labels = vec(IS.get_labels(axis))
        bus_names = [PSY.get_name(b) for b in PSY.get_components(PSY.ACBus, sys)]
        @test length(labels) == length(unique(labels))
        @test Set(labels) == Set(bus_names)
        for entry in ("PowerFlowVoltageMagnitude__ACBus", "PowerFlowVoltageAngle__ACBus")
            (values, axis_names) = IS.read_dataset(Float64, reader, "model", entry)
            @test size(values, 1) == length(bus_names)
            @test all(isfinite, values)
        end
    end
end

# Builders that parse a case file through PowerFlowFileParser and then change the System, or
# read a .dyr file, so their artifact would not describe the System they return. A library file
# outside this list that parses a case file must have an artifact.
const LIBRARY_FILES_WITHOUT_OUTPUTS =
    Set([
        "psid_library.jl",
        "psidtest_library.jl",
        "psitest_library.jl",
        "psytest_library.jl",
    ])
const PARSER_BUILDERS_WITHOUT_OUTPUTS = Set([
    "build_psse_ACTIVSg2000_sys",
    "build_psse_modified_14bus_sys",
])

function _parser_builders()
    builders = Dict{String, String}()
    library = joinpath(dirname(pathof(PSB)), "library")
    for file in readdir(library; join = true)
        for block in split(read(file, String), r"^function "m; keepempty = false)
            m = match(r"^(\w+)\(", block)
            if !isnothing(m) && occursin("PowerFlowFileParser", block)
                builders[m[1]] = basename(file)
            end
        end
    end
    return builders
end

@testset "every builder that calls PowerFlowFileParser decides on an artifact" begin
    parser_builders = _parser_builders()
    @test !isempty(parser_builders)
    catalog = PSB.SystemCatalog(PSB.SYSTEM_CATALOG)
    for descriptors in values(catalog.data), (name, descriptor) in descriptors
        builder = string(nameof(PSB.get_build_function(descriptor)))
        has = PSB.has_outputs(PSB.get_category(descriptor), name)
        if haskey(parser_builders, builder)
            excluded =
                parser_builders[builder] in LIBRARY_FILES_WITHOUT_OUTPUTS ||
                builder in PARSER_BUILDERS_WITHOUT_OUTPUTS
            @test has == !excluded
        else
            @test !has
        end
    end
end
