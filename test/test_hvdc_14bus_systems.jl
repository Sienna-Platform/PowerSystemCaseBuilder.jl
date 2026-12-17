@testset "Test HVDC 14-bus systems" begin
    @testset "c_sys14_hvdc_vsc" begin
        sys = build_system(
            PSITestSystems,
            "c_sys14_hvdc_vsc";
            force_build = true,
            add_forecasts = false,
        )
        @test isa(sys, System)
        @test length(collect(PSY.get_components(PSY.TwoTerminalVSCLine, sys))) == 1
    end

    @testset "c_sys14_hvdc_lcc" begin
        sys = build_system(
            PSITestSystems,
            "c_sys14_hvdc_lcc";
            force_build = true,
            add_forecasts = false,
        )
        @test isa(sys, System)
        @test length(collect(PSY.get_components(PSY.TwoTerminalLCCLine, sys))) == 1
    end

    @testset "pti_vsc_hvdc_test_sys rated AC voltage import" begin
        # vsc-hvdc_test.raw: bus 1001 base kV 230.0, bus 1002 base kV 87.0. The VSC
        # record carries no rated AC voltage; make_vscline must fall back to the
        # terminal buses' base voltages.
        sys = build_system(
            PSSEParsingTestSystems,
            "pti_vsc_hvdc_test_sys";
            force_build = true,
        )
        vsc_lines = collect(PSY.get_components(PSY.TwoTerminalVSCLine, sys))
        @test length(vsc_lines) == 1
        vsc = only(vsc_lines)
        arc = PSY.get_arc(vsc)
        @test PSY.get_rated_ac_voltage_from(vsc) ==
              PSY.get_base_voltage(PSY.get_from(arc))
        @test PSY.get_rated_ac_voltage_to(vsc) == PSY.get_base_voltage(PSY.get_to(arc))
        @test PSY.get_rated_ac_voltage_from(vsc) == 230.0
        @test PSY.get_rated_ac_voltage_to(vsc) == 87.0
    end

    @testset "MTHVDC DC voltage targets" begin
        sys = build_system(
            PSISystems,
            "MTHVDC_two_RTS_DA_sys_noForecast";
            force_build = true,
        )
        for bus in PSY.get_components(PSY.DCBus, sys)
            number = PSY.get_number(bus)
            if number == 701 || number == 901
                @test PSY.get_voltage_setpoint(bus, u"CU") == 1.0
            else
                @test isnothing(PSY.get_voltage_setpoint(bus, u"CU"))
            end
        end
    end

    @testset "c_sys5_hybrid natural-unit limits" begin
        sys = build_system(PSITestSystems, "c_sys5_hybrid"; force_build = true)
        expected = Dict(
            "RE+battery" => 500.0,
            "thermal+battery" => 1000.0,
            "load+battery" => 1000.0,
            "all_hybrid" => 1500.0,
        )
        plants = collect(PSY.get_supplemental_attributes(PSY.HybridPowerPlant, sys))
        @test Set(PSY.get_name.(plants)) == Set(keys(expected))
        for plant in plants
            rating = expected[PSY.get_name(plant)]
            @test PSY.get_interconnection_rating(plant) == rating
            @test PSY.get_output_active_power_limits(plant).max == rating
            @test PSY.get_reactive_power_limits(plant).max == 100.0
        end
    end
end
