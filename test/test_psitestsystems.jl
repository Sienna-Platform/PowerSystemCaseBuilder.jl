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

# Plant name => (member names, interconnection limit in MW); `nothing` is no limit.
const HYBRID_PLANTS = Dict(
    "c_sys5_hybrid" => Dict(
        "RE+battery" => (["WindBusA", "batt_hybrid_1"], 500.0),
        "thermal+battery" => (["Solitude", "batt_hybrid_2"], 1000.0),
        "load+battery" => (["Bus3", "batt_hybrid_3"], 1000.0),
        "all_hybrid" => (["Bus4", "Sundance", "WindBusB", "batt_hybrid_4"], 1500.0),
    ),
    "c_sys5_hybrid_uc" => Dict("RE+battery" => (["WindBusA", "batt_hybrid_1"], 500.0)),
    "c_sys5_hybrid_ed" => Dict("RE+battery" => (["WindBusA", "batt_hybrid_1"], 500.0)),
)

_plant_limit(::Nothing) = nothing
_plant_limit(limits) = limits.max

@testset "Hybrid test systems hold HybridPowerPlant members" begin
    for (name, expected) in HYBRID_PLANTS
        fresh = build_system(PSITestSystems, name; force_build = true)
        cached = build_system(PSITestSystems, name)
        for sys in (fresh, cached)
            plants = Dict(
                PSY.get_name(p) => p for
                p in PSY.get_supplemental_attributes(PSY.HybridPowerPlant, sys)
            )
            @test Set(keys(plants)) == Set(keys(expected))
            for (plant_name, (members, limit)) in expected
                plant = plants[plant_name]
                attached = PSY.get_associated_components(sys, plant)
                @test Set(PSY.get_name.(attached)) == Set(members)
                bus = PSY.get_bus(plant)
                @test all(m -> PSY.get_bus(m) === bus, attached)
                @test PSY.get_interconnection_rating(plant) == limit
                @test _plant_limit(PSY.get_output_active_power_limits(plant)) == limit
                @test _plant_limit(PSY.get_input_active_power_limits(plant)) == limit
                @test PSY.get_reactive_power_limits(plant) == (min = 0.0, max = 100.0)
                @test isnothing(PSY.get_operation_cost(plant))
            end
        end
    end
    for name in ("c_sys5_hybrid_uc", "c_sys5_hybrid_ed")
        sys = build_system(PSITestSystems, name)
        @test all(
            r -> PSY.has_time_series(r),
            PSY.get_components(PSY.RenewableDispatch, sys),
        )
        # The plant member WindBusA and WindBusB share profile 1; WindBusC takes profile 2.
        profile = Dict(
            PSY.get_name(r) =>
                PSY.get_time_series_values(PSY.SingleTimeSeries, r, "max_active_power")
            for r in PSY.get_components(PSY.RenewableDispatch, sys)
        )
        @test profile["WindBusA"] == profile["WindBusB"]
        @test profile["WindBusA"] != profile["WindBusC"]
        bare = build_system(PSITestSystems, name; add_forecasts = false, force_build = true)
        @test !any(
            r -> PSY.has_time_series(r),
            PSY.get_components(PSY.RenewableDispatch, bare),
        )
    end
    rts = build_system(PSITestSystems, "test_RTS_GMLC_sys_with_hybrid")
    plant = only(PSY.get_supplemental_attributes(PSY.HybridPowerPlant, rts))
    @test PSY.get_name(plant) == "Test H"
    @test length(PSY.get_associated_components(rts, plant)) == 4
    @test isnothing(PSY.get_output_active_power_limits(plant))
end

@testset "c_sys5_uc_import_export has the source and its offers" begin
    # The first build is fresh and the second one is read from the cache.
    for force_build in (true, false)
        sys = build_system(PSITestSystems, "c_sys5_uc_import_export"; force_build)
        source = only(PSY.get_components(PSY.Source, sys))
        @test PSY.get_name(source) == "source"
        @test PSY.get_name(PSY.get_bus(source)) == "nodeC"
        @test PSY.get_active_power_limits(source, u"CU") == (min = -2.0, max = 2.0)
        cost = PSY.get_operation_cost(source)
        @test cost isa PSY.ImportExportCost
        @test PSY.get_energy_import_weekly_limit(cost) == 1e6
        @test PSY.get_energy_export_weekly_limit(cost) == 1e6
        breakpoints = [0.0, 100.0, 105.0, 120.0, 200.0]
        import_curve = PSY.make_import_curve(breakpoints, [5.0, 10.0, 20.0, 40.0])
        export_curve = PSY.make_export_curve(breakpoints, [12.0, 8.0, 4.0, 1.0])
        @test isequal(PSY.get_import_offer_curves(cost), import_curve)
        @test isequal(PSY.get_export_offer_curves(cost), export_curve)
    end
end
