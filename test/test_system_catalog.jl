@testset "list systems" begin
    matpower_systems = list_systems(MatpowerTestSystems)
    c = SystemCatalog()
    @test Set(keys(c.data[MatpowerTestSystems])) == Set(matpower_systems)
    delete!(c.data, MatpowerTestSystems)
    @test_throws ErrorException list_systems(c, MatpowerTestSystems)
end

@testset "linear costs are LinearCurves" begin
    function has_zero_quadratic_term(cost::PSY.ThermalGenerationCost)
        curve = IS.get_value_curve(PSY.get_variable_operation_cost(cost))
        return is_zero_quadratic(curve)
    end
    is_zero_quadratic(::IS.ValueCurve) = false
    is_zero_quadratic(curve::IS.QuadraticCurve) = iszero(IS.get_quadratic_term(curve))
    for (category, name) in (
        (PSITestSystems, "c_sys5_uc"),
        (PSITestSystems, "c_ramp_test"),
        (PSITestSystems, "c_duration_test"),
        (PSISystems, "2Area 5 Bus System"),
        (PSISystems, "sys10_pjm_ac_dc"),
    )
        sys = build_system(category, name; force_build = true)
        for gen in PSY.get_components(PSY.ThermalStandard, sys)
            @test !has_zero_quadratic_term(PSY.get_operation_cost(gen))
        end
    end
end
