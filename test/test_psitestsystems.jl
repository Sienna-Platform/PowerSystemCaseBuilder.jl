@testset "Test Serialization/De-Serialization PSI Cases" begin
    system_catalog = SystemCatalog(SYSTEM_CATALOG)
    for (name, descriptor) in system_catalog.data[PSITestSystems]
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

@testset "Hybrid test systems hold HybridPowerPlant members" begin
    # In the 5-bus systems every member sits on the bus of its plant.
    for (name, plants, on_plant_bus) in (
        ("c_sys5_hybrid", 4, true),
        ("c_sys5_hybrid_uc", 1, true),
        ("c_sys5_hybrid_ed", 1, true),
        ("test_RTS_GMLC_sys_with_hybrid", 1, false),
    )
        sys = build_system(PSITestSystems, name)
        attached = collect(PSY.get_supplemental_attributes(PSY.HybridPowerPlant, sys))
        @test length(attached) == plants
        for plant in attached
            members = PSY.get_associated_components(sys, plant)
            @test !isempty(members)
            bus = PSY.get_bus(sys, plant)
            if on_plant_bus
                @test all(m -> PSY.get_bus(m) === bus, members)
            end
        end
    end
end
