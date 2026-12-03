# HybridSystem is slated for deletion. PowerSystems copies its subcomponent time series again
# on a document import, so these systems do not survive the cache round trip.
const HYBRID_SYSTEMS = Set([
    "c_sys5_hybrid",
    "c_sys5_hybrid_ed",
    "c_sys5_hybrid_uc",
    "test_RTS_GMLC_sys_with_hybrid",
])

@testset "Test Serialization/De-Serialization PSI Cases" begin
    system_catalog = SystemCatalog(SYSTEM_CATALOG)
    for (name, descriptor) in system_catalog.data[PSITestSystems]
        name in HYBRID_SYSTEMS && continue
        @testset "Test Serialization/De-Serialization for $name" begin
            # build a new system from scratch
            supported_args_permutations = PSB.get_supported_args_permutations(descriptor)
            if isempty(supported_args_permutations)
                sys = build_system(
                    PSITestSystems,
                    name;
                    force_build = true,
                )
                @test isa(sys, System)

                # build a new system from json
                @test PSB.is_serialized(name)
                sys2 = build_system(
                    PSITestSystems,
                    name,
                )
                @test isa(sys2, System)

                PSB.clear_serialized_system(name)
                @test !PSB.is_serialized(name)
            end
            for supported_args in supported_args_permutations
                sys = build_system(
                    PSITestSystems,
                    name;
                    force_build = true,
                    supported_args...,
                )
                @test isa(sys, System)

                # build a new system from json
                @test PSB.is_serialized(name, supported_args)
                sys2 = build_system(
                    PSITestSystems,
                    name;
                    supported_args...,
                )
                @test isa(sys2, System)

                PSB.clear_serialized_system(name, supported_args)
                @test !PSB.is_serialized(name, supported_args)
            end
        end
    end
end

@testset "Test PSI Cases' Specific Behaviors" begin
    """
    Make sure c_sys5_all_components has both a PowerLoad and a StandardLoad, as guaranteed
    """
    function test_c_sys5_all_components()
        sys = build_system(PSITestSystems, "c_sys5_all_components"; force_build = true)
        @test length(PSY.get_components(PSY.StaticLoad, sys)) >= 2
        @test length(PSY.get_components(PSY.PowerLoad, sys)) >= 1
        @test length(PSY.get_components(PSY.StandardLoad, sys)) >= 1
    end
    test_c_sys5_all_components()
end

@testset "Test PSI topology test systems" begin
    base = build_system(PSITestSystems, "c_sys5_uc"; force_build = true)
    base_lines = PSY.get_components(PSY.Line, base)
    arc_of(sys, T, name) = PSY.get_arc(PSY.get_component(T, sys, name))
    endpoints(arc) = (PSY.get_number(PSY.get_from(arc)), PSY.get_number(PSY.get_to(arc)))

    function build_without_reactance_warning(name)
        sys = nothing
        logs, _ = Test.collect_test_logs(; min_level = Logging.Warn) do
            sys = build_system(PSITestSystems, name; force_build = true)
        end
        @test !any(occursin("per-unit reactance", string(log.message)) for log in logs)
        return sys
    end

    @testset "c_sys5_uc_pocket" begin
        sys = build_without_reactance_warning("c_sys5_uc_pocket")
        @test length(PSY.get_components(PSY.ACBus, sys)) ==
              length(PSY.get_components(PSY.ACBus, base)) + 2
        @test PSY.get_number(PSY.get_component(PSY.ACBus, sys, "pocket_6")) == 6
        @test PSY.get_number(PSY.get_component(PSY.ACBus, sys, "pocket_7")) == 7
        @test endpoints(arc_of(sys, PSY.Line, "A")) == (5, 6)
        @test endpoints(arc_of(sys, PSY.Line, "E")) == (7, 4)
        @test endpoints(arc_of(sys, PSY.TwoWindingTransformer, "P")) == (6, 7)
        @test length(PSY.get_components(PSY.Line, sys)) == length(base_lines) + 2
        @test length(PSY.get_components(PSY.TwoWindingTransformer, sys)) == 1
        @test iszero(
            PSY.get_alpha(
                PSY.get_circuit(PSY.get_component(PSY.TwoWindingTransformer, sys, "P")),
            ),
        )
    end

    @testset "c_sys5_uc_switch" begin
        sys = build_system(PSITestSystems, "c_sys5_uc_switch"; force_build = true)
        switches = collect(PSY.get_components(PSY.DiscreteControlledACBranch, sys))
        @test length(switches) == 1
        tie = PSY.get_component(PSY.DiscreteControlledACBranch, sys, "tie")
        @test PSY.get_arc(tie) == arc_of(sys, PSY.Line, "1")
        @test PSY.get_branch_status(tie) == PSY.DiscreteControlledBranchStatus.OPEN
        @test PSY.get_discrete_branch_type(tie) == PSY.DiscreteControlledBranchType.BREAKER
        @test length(PSY.get_components(PSY.Line, sys)) == length(base_lines)
    end

    @testset "c_sys5_uc_parallel_line" begin
        sys = build_system(PSITestSystems, "c_sys5_uc_parallel_line"; force_build = true)
        line = PSY.get_component(PSY.Line, sys, "1")
        copy = PSY.get_component(PSY.Line, sys, "1_copy1")
        @test PSY.get_arc(copy) == PSY.get_arc(line)
        @test PSY.get_rating(copy, PSY.u"SU") ≈ 0.8
        @test PSY.get_rating(line, PSY.u"SU") ≈ 1.0
        @test length(PSY.get_components(PSY.Line, sys)) == length(base_lines) + 1
    end

    @testset "c_sys5_uc_phase_shifter" begin
        sys = build_without_reactance_warning("c_sys5_uc_phase_shifter")
        replaced = last(sort!(collect(base_lines); by = PSY.get_name))
        @test isnothing(PSY.get_component(PSY.Line, sys, PSY.get_name(replaced)))
        transformer = PSY.get_component(PSY.TwoWindingTransformer, sys, "T")
        @test endpoints(PSY.get_arc(transformer)) == endpoints(PSY.get_arc(replaced))
        @test iszero(PSY.get_alpha(PSY.get_circuit(transformer)))
        @test length(PSY.get_components(PSY.Line, sys)) == length(base_lines) - 1
    end
end
