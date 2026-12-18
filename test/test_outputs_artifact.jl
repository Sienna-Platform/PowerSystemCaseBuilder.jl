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
