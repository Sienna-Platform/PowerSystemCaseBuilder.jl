function transform_load_to_constant_impedance(load::PSY.StandardLoad)
    # Total Load Calculations
    active_power, reactive_power, max_active_power, max_reactive_power =
        _compute_total_load_parameters(load)
    # Set Impedance Power
    PSY.set_impedance_active_power!(load, active_power * u"SU")
    PSY.set_impedance_reactive_power!(load, reactive_power * u"SU")
    PSY.set_max_impedance_active_power!(load, max_active_power * u"SU")
    PSY.set_max_impedance_reactive_power!(load, max_reactive_power * u"SU")
    # Set everything else to zero
    PSY.set_constant_active_power!(load, 0.0 * u"SU")
    PSY.set_constant_reactive_power!(load, 0.0 * u"SU")
    PSY.set_max_constant_active_power!(load, 0.0 * u"SU")
    PSY.set_max_constant_reactive_power!(load, 0.0 * u"SU")
    PSY.set_current_active_power!(load, 0.0 * u"SU")
    PSY.set_current_reactive_power!(load, 0.0 * u"SU")
    PSY.set_max_current_active_power!(load, 0.0 * u"SU")
    PSY.set_max_current_reactive_power!(load, 0.0 * u"SU")
    return
end

function _compute_total_load_parameters(load::PSY.StandardLoad)
    @warn "Load data is transformed under the assumption of a 1.0 p.u. Voltage Magnitude"
    # Constant Power Data
    constant_active_power = PSY.get_constant_active_power(load, u"SU")
    constant_reactive_power = PSY.get_constant_reactive_power(load, u"SU")
    max_constant_active_power = PSY.get_max_constant_active_power(load, u"SU")
    max_constant_reactive_power = PSY.get_max_constant_reactive_power(load, u"SU")
    # Constant Current Data
    current_active_power = PSY.get_current_active_power(load, u"SU")
    current_reactive_power = PSY.get_current_reactive_power(load, u"SU")
    max_current_active_power = PSY.get_max_current_active_power(load, u"SU")
    max_current_reactive_power = PSY.get_max_current_reactive_power(load, u"SU")
    # Constant Admittance Data
    impedance_active_power = PSY.get_impedance_active_power(load, u"SU")
    impedance_reactive_power = PSY.get_impedance_reactive_power(load, u"SU")
    max_impedance_active_power = PSY.get_max_impedance_active_power(load, u"SU")
    max_impedance_reactive_power = PSY.get_max_impedance_reactive_power(load, u"SU")
    # Total Load Calculations
    active_power = constant_active_power + current_active_power + impedance_active_power
    reactive_power =
        constant_reactive_power + current_reactive_power + impedance_reactive_power
    max_active_power =
        max_constant_active_power + max_current_active_power + max_impedance_active_power
    max_reactive_power =
        max_constant_reactive_power +
        max_current_reactive_power +
        max_impedance_reactive_power
    return active_power, reactive_power, max_active_power, max_reactive_power
end

function build_psid_psse_test_avr(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    avr_type = get(kwargs, :avr_type, "")
    if isempty(avr_type)
        @warn(
            "No AVR type provided. Provide avr_type as kwarg when using build_system. By default AC1A will be used."
        )
        avr_type = "AC1A"
    end
    if avr_type == "AC1A_SAT"
        raw_file = joinpath(raw_data, "AC1A/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "AC1A/ThreeBus_ESAC1A_SAT.dyr")
    elseif avr_type == "AC1A"
        raw_file = joinpath(raw_data, "AC1A/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "AC1A/ThreeBus_ESAC1A.dyr")
    elseif avr_type == "EXAC1" || avr_type == "EXST1"
        raw_file = joinpath(raw_data, avr_type, "TVC_System_32.raw")
        dyr_file = joinpath(raw_data, avr_type, "TVC_System.dyr")
    elseif avr_type == "SEXS"
        raw_file = joinpath(raw_data, "SEXS/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "SEXS/ThreeBus_SEXS.dyr")
    elseif avr_type == "SEXS_noTE"
        raw_file = joinpath(raw_data, "SEXS/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "SEXS/ThreeBus_SEXS_noTE.dyr")
    else
        error(
            "Kwarg avr_type = $(avr_type) for PSID/PSSE test not supported. Available kwargs are: $(AVAILABLE_PSID_PSSE_AVRS_TEST)",
        )
    end
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    avr_sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)
    _set_zip_load_model!(avr_sys, :impedance)
    return avr_sys
end

function build_psid_psse_test_tg(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    tg_type = get(kwargs, :tg_type, "")
    if isempty(tg_type)
        @warn(
            "No Turbine Governor type provided. Provide tg_type as kwarg when using build_system. By default GAST will be used.",
        )
        tg_type = "GAST"
    end
    if tg_type == "GAST"
        raw_file = joinpath(raw_data, "GAST/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GAST/ThreeBus_GAST.dyr")
    elseif tg_type == "HYGOV"
        raw_file = joinpath(raw_data, "HYGOV/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "HYGOV/ThreeBus_HYGOV.dyr")
    elseif tg_type == "TGOV1"
        raw_file = joinpath(raw_data, "TGOV1/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "TGOV1/ThreeBus_TGOV1.dyr")
    else
        error(
            "Kwarg tg_type = $(tg_type) for PSID/PSSE test not supported. Available kwargs are: $(AVAILABLE_PSID_PSSE_TGS_TEST)",
        )
    end
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    tg_sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)

    for l in get_components(PSY.StandardLoad, tg_sys)
        transform_load_to_constant_impedance(l)
    end

    return tg_sys
end

function build_psid_psse_test_gen(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    gen_type = get(kwargs, :gen_type, "")
    if isempty(gen_type)
        @warn(
            "No Generator model type provided. Provide gen_type as kwarg when using build_system. By default GENCLS will be used.",
        )
        gen_type = "GENCLS"
    end
    if gen_type == "GENCLS"
        raw_file = joinpath(raw_data, "GENCLS/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENCLS/ThreeBus_GENCLS.dyr")
    elseif gen_type == "GENROE"
        raw_file = joinpath(raw_data, "GENROE/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENROE/ThreeBus_GENROE.dyr")
    elseif gen_type == "GENROE_SAT"
        raw_file = joinpath(raw_data, "GENROE/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENROE/ThreeBus_GENROE_HIGH_SAT.dyr")
    elseif gen_type == "GENROU"
        raw_file = joinpath(raw_data, "GENROU/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENROU/ThreeBus_GENROU.dyr")
    elseif gen_type == "GENROU_NoSAT"
        raw_file = joinpath(raw_data, "GENROU/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENROU/ThreeBus_GENROU_NO_SAT.dyr")
    elseif gen_type == "GENROU_SAT"
        raw_file = joinpath(raw_data, "GENROU/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENROU/ThreeBus_GENROU_HIGH_SAT.dyr")
    elseif gen_type == "GENSAE"
        raw_file = joinpath(raw_data, "GENSAE/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENSAE/ThreeBus_GENSAE.dyr")
    elseif gen_type == "GENSAL"
        raw_file = joinpath(raw_data, "GENSAL/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "GENSAL/ThreeBus_GENSAL.dyr")
    else
        error(
            "Kwarg gen_type = $(gen_type) for PSID/PSSE test not supported. Available kwargs are: $(AVAILABLE_PSID_PSSE_GENS_TEST)",
        )
    end
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    gen_sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)

    for l in get_components(PSY.StandardLoad, gen_sys)
        transform_load_to_constant_impedance(l)
    end

    return gen_sys
end

function build_psid_psse_test_pss(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pss_type = get(kwargs, :pss_type, "")
    if isempty(pss_type)
        @warn(
            "No PSS type provided. Provide pss_type as kwarg when using build_system. By default STAB1 will be used."
        )
        pss_type = "STAB1"
    end
    if pss_type == "STAB1"
        raw_file = joinpath(raw_data, "STAB1/OMIB_SSS.raw")
        dyr_file = joinpath(raw_data, "STAB1/OMIB_SSS.dyr")
    elseif pss_type == "IEEEST"
        raw_file = joinpath(raw_data, "IEEEST/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "IEEEST/ThreeBus_IEEEST.dyr")
    elseif pss_type == "IEEEST_FILTER"
        raw_file = joinpath(raw_data, "IEEEST/ThreeBusMulti.raw")
        dyr_file = joinpath(raw_data, "IEEEST/ThreeBus_IEEEST_with_filter.dyr")
    else
        error(
            "Kwarg tg_type = $(pss_type) for PSID/PSSE test not supported. Available kwargs are: $(AVAILABLE_PSID_PSSE_PSS_TEST)",
        )
    end
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    pss_sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)

    for l in get_components(PSY.StandardLoad, pss_sys)
        transform_load_to_constant_impedance(l)
    end

    return pss_sys
end

function build_psid_test_omib(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    omib_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(omib_sys)

    function dyn_gen_classic(generator)
        return DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(omib_sys),
            synchronous_machine_dynamics = machine_classic(),
            shaft = shaft_damping(),
            excitation_system_dynamics = avr_none(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    gen = [g for g in get_components(Generator, omib_sys)][1]
    case_gen = dyn_gen_classic(gen)
    add_component!(omib_sys, case_gen, gen)

    for l in get_components(PSY.StandardLoad, omib_sys)
        transform_load_to_constant_impedance(l)
    end

    return omib_sys
end

function build_psid_test_threebus_oneDoneQ(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_oneDoneQ(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        case_gen = dyn_gen_oneDoneQ(g)
        add_component!(threebus_sys, case_gen, g)
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_simple_marconato(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_simple_marconato(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_simple_marconato(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        case_gen = dyn_gen_simple_marconato(g)
        add_component!(threebus_sys, case_gen, g)
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_marconato(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_marconato(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_marconato(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        case_gen = dyn_gen_marconato(g)
        add_component!(threebus_sys, case_gen, g)
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_simple_anderson(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_simple_anderson(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_simple_anderson(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        case_gen = dyn_gen_simple_anderson(g)
        add_component!(threebus_sys, case_gen, g)
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_anderson(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_anderson(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_anderson(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        case_gen = dyn_gen_anderson(g)
        add_component!(threebus_sys, case_gen, g)
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_5shaft(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    #Reduce generator output
    for g in get_components(Generator, threebus_sys)
        g.active_power_setpoint = 0.75
    end

    function dyn_gen_five_mass_shaft_order(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_fivemass(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    function dyn_gen_first_order(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        if get_number(get_bus(g)) == 103
            case_gen = dyn_gen_five_mass_shaft_order(g)
            add_component!(threebus_sys, case_gen, g)
        elseif get_number(get_bus(g)) == 102
            case_inv = dyn_gen_first_order(g)
            add_component!(threebus_sys, case_inv, g)
        end
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_vsm_inverter(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    omib_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(omib_sys)

    function inv_darco(static_device)
        return PSY.DynamicInverter(
            PSY.get_name(static_device),
            PSY.get_frequency(omib_sys),
            converter_low_power(),
            outer_control()...,
            inner_control(),
            dc_source_lv(),
            pll(),
            filt(),
        ) #pss
    end

    for l in get_components(PSY.StandardLoad, omib_sys)
        transform_load_to_constant_impedance(l)
    end

    #Attach dynamic generator. Currently use PSS/e format based on bus #.
    device = [g for g in get_components(Generator, omib_sys)][1]
    case_inv = inv_darco(device)
    add_component!(omib_sys, case_inv, device)

    return omib_sys
end

function build_psid_test_threebus_machine_vsm(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_second_order(generator)
        return DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    function inv_case78(static_device)
        active_power_control, reactive_power_control = outer_control()
        return DynamicInverter(;
            name = PSY.get_name(static_device),
            frequency_ref = PSY.get_frequency(threebus_sys),
            converter = converter_high_power(),
            active_power_control = active_power_control,
            reactive_power_control = reactive_power_control,
            inner_control = inner_control(),
            dc_source = dc_source_lv(),
            reference_frame_rotation = pll(),
            filter = filt(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        if get_number(get_bus(g)) == 102
            case_gen = dyn_gen_second_order(g)
            add_component!(threebus_sys, case_gen, g)
        elseif get_number(get_bus(g)) == 103
            case_inv = inv_case78(g)
            add_component!(threebus_sys, case_inv, g)
        end
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_machine_vsm_dynlines(; kwargs...)
    threebus_sys = build_psid_test_threebus_machine_vsm(; kwargs...)
    return threebus_sys
end

function build_psid_test_threebus_multimachine(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)

    function dyn_gen_multi(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_classic(),
            shaft = shaft_damping(),
            excitation_system_dynamics = avr_none(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    function dyn_gen_multi_tg(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_classic(),
            shaft = shaft_damping(),
            excitation_system_dynamics = avr_none(),
            turbine_governor_dynamics = tg_type2(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        if get_number(get_bus(g)) == 101
            case_gen = dyn_gen_multi(g)
            add_component!(threebus_sys, case_gen, g)
        elseif get_number(get_bus(g)) == 102
            case_gen = dyn_gen_multi_tg(g)
            add_component!(threebus_sys, case_gen, g)
        end
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_psat_avrs(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(threebus_sys)

    function dyn_gen_avr_type2(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type2(),
            turbine_governor_dynamics = tg_type1(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    function dyn_gen_simple_avr(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_propr(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    for g in get_components(Generator, threebus_sys)
        if get_number(get_bus(g)) == 102
            case_gen = dyn_gen_avr_type2(g)
            add_component!(threebus_sys, case_gen, g)
        elseif get_number(get_bus(g)) == 103
            case_gen = dyn_gen_simple_avr(g)
            add_component!(threebus_sys, case_gen, g)
        end
    end

    return threebus_sys
end

function build_psid_test_threebus_vsm_reference(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    threebus_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)

    function inv_case78(static_device)
        active_power_control, reactive_power_control = outer_control()
        return DynamicInverter(;
            name = PSY.get_name(static_device),
            frequency_ref = PSY.get_frequency(threebus_sys),
            converter = converter_high_power(),
            active_power_control = active_power_control,
            reactive_power_control = reactive_power_control,
            inner_control = inner_control(),
            dc_source = dc_source_lv(),
            reference_frame_rotation = pll(),
            filter = filt(),
        )
    end

    function dyn_gen_multi_tg(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(threebus_sys),
            synchronous_machine_dynamics = machine_classic(),
            shaft = shaft_damping(),
            excitation_system_dynamics = avr_none(),
            turbine_governor_dynamics = tg_type2(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for g in get_components(Generator, threebus_sys)
        if get_number(get_bus(g)) == 101
            case_gen = inv_case78(g)
            add_component!(threebus_sys, case_gen, g)
        elseif get_number(get_bus(g)) == 102
            case_gen = dyn_gen_multi_tg(g)
            add_component!(threebus_sys, case_gen, g)
        end
    end

    for l in get_components(PSY.StandardLoad, threebus_sys)
        transform_load_to_constant_impedance(l)
    end

    return threebus_sys
end

function build_psid_test_threebus_genrou_avr(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)

    #Replace Gen101 by Source
    remove_component!(ThermalStandard, sys, "generator-101-1")
    add_source_to_ref(sys)

    function dyn_gen_genrou(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(sys),
            synchronous_machine_dynamics = machine_genrou(),
            shaft = shaft_genrou(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    for l in get_components(PSY.StandardLoad, sys)
        transform_load_to_constant_impedance(l)
    end

    #Add GENROU to System
    g = get_component(ThermalStandard, sys, "generator-102-1")
    dyn_gen = dyn_gen_genrou(g)
    add_component!(sys, dyn_gen, g)

    return sys
end

function build_psid_test_droop_inverter(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    omib_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(omib_sys)

    ############### Data Dynamic devices ########################
    function inv_darco_droop(static_device)
        return PSY.DynamicInverter(
            PSY.get_name(static_device),
            PSY.get_frequency(omib_sys), # frequency_ref
            converter_low_power(), # converter
            outer_control_droop()..., # active and reactive power control
            inner_control(), # inner control
            dc_source_lv(), # dc source
            no_pll(), # no pll
            filt(), # filter
        )
    end

    for l in get_components(PSY.StandardLoad, omib_sys)
        transform_load_to_constant_impedance(l)
    end

    device = [g for g in get_components(Generator, omib_sys)][1]
    case_inv = inv_darco_droop(device)
    add_component!(omib_sys, case_inv, device)

    return omib_sys
end

function build_psid_test_gfoll_inverter(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    omib_sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(omib_sys)

    ############### Data Dynamic devices ########################
    function inv_gfoll(static_device)
        return PSY.DynamicInverter(
            PSY.get_name(static_device),
            PSY.get_frequency(omib_sys), # frequency_ref
            converter_low_power(), # converter
            outer_control_gfoll()..., # active and reactive power control
            current_mode_inner(), # inner_control
            dc_source_lv(), # dc source
            reduced_pll(), # pll
            filt_gfoll(), # filter
        )
    end

    for l in get_components(PSY.StandardLoad, omib_sys)
        transform_load_to_constant_impedance(l)
    end

    device = [g for g in get_components(Generator, omib_sys)][1]
    case_inv = inv_gfoll(device)
    add_component!(omib_sys, case_inv, device)

    return omib_sys
end

function build_psid_test_threebus_multimachine_dynlines(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)

    ############### Data Dynamic devices ########################
    function dyn_gen_marconato(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(sys),
            synchronous_machine_dynamics = machine_marconato(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = AVRSimple(1.0),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    function dyn_gen_marconato_tg(generator)
        return PSY.DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(sys),
            synchronous_machine_dynamics = machine_marconato(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = AVRSimple(1.0),
            turbine_governor_dynamics = tg_type2(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    # Add dynamic generators to the system (each gen is linked through a static one)
    for g in get_components(Generator, sys)
        if get_number(get_bus(g)) == 101
            case_gen = dyn_gen_marconato_tg(g)
            add_component!(sys, case_gen, g)
        elseif get_number(get_bus(g)) == 102
            case_gen = dyn_gen_marconato(g)
            add_component!(sys, case_gen, g)
        end
    end

    for l in get_components(PSY.StandardLoad, sys)
        transform_load_to_constant_impedance(l)
    end

    return sys
end

function build_psid_test_pvs(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    pm_data = PowerFlowFileParser.PowerModelsData(raw_data)
    sys = system_from_openapi(pm_data; runchecks = false, sys_kwargs...)
    add_source_to_ref(sys)

    ############### Data Dynamic devices ########################
    function pvs_simple(source)
        return PeriodicVariableSource(;
            name = PSY.get_name(source),
            R_th = PSY.get_R_th(source, u"CU"),
            X_th = PSY.get_X_th(source, u"CU"),
            internal_voltage_bias = 1.0,
            internal_voltage_frequencies = [2 * pi],
            internal_voltage_coefficients = [(1.0, 0.0)],
            internal_angle_bias = 0.0,
            internal_angle_frequencies = [2 * pi],
            internal_angle_coefficients = [(0.0, 1.0)],
        )
    end

    function dyn_gen_second_order(generator)
        return DynamicGenerator(;
            name = PSY.get_name(generator),
            frequency_ref = PSY.get_frequency(sys),
            synchronous_machine_dynamics = machine_oneDoneQ(),
            shaft = shaft_no_damping(),
            excitation_system_dynamics = avr_type1(),
            turbine_governor_dynamics = tg_none(),
            power_system_stabilizer_dynamics = pss_none(),
        )
    end

    #Attach dynamic generator
    gen = [g for g in get_components(Generator, sys)][1]
    case_gen = dyn_gen_second_order(gen)
    add_component!(sys, case_gen, gen)

    #Attach periodic variable source
    source = [s for s in get_components(Source, sys)][1]
    pvs = pvs_simple(source)
    add_component!(sys, pvs, source)

    for l in get_components(PSY.StandardLoad, sys)
        transform_load_to_constant_impedance(l)
    end

    return sys
end

###########################
# Add Test 29 systems here
###########################

function build_psid_test_ieee_9bus(; raw_data, kwargs...)
    return PSY.System(raw_data)
end

function build_psid_psse_test_constantP_load(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    raw_file = joinpath(raw_data, "ThreeBusMulti.raw")
    dyr_file = joinpath(raw_data, "ThreeBus_GENROU.dyr")
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)
    return sys
end

"""The three ways a `StandardLoad` can hold power: constant power, constant current, and
constant impedance."""
const _ZIP_BUCKETS = (:constant, :current, :impedance)

"""The (prefix, suffix) around a bucket name spelling `StandardLoad`'s four power fields per
bucket — `constant_active_power`, `max_constant_active_power`, and the reactive pair."""
const _ZIP_QUANTITIES = (
    ("", "active_power"),
    ("", "reactive_power"),
    ("max_", "active_power"),
    ("max_", "reactive_power"),
)

"""
Give every load in `sys` a single ZIP model: `:constant`, `:current` or `:impedance`.

Stands in for `PSY.set_model!(load, PSY.LoadModels.X)`. PSY removed the `LoadModels` enum in
its load refactor: the model is now structural — which of `StandardLoad`'s `constant_*`,
`current_*` and `impedance_*` pairs carries the power — rather than a tag on the load.

Note this operates on `StandardLoad`, which is what the PSS/E parser emits; the `PowerLoad`
pass is for systems built some other way, and goes through `PSY.convert_component!` so the
load keeps its id, time series and service memberships.
"""
function _set_zip_load_model!(sys::PSY.System, bucket::Symbol)
    bucket in _ZIP_BUCKETS ||
        error("unknown ZIP load bucket $bucket; expected one of $_ZIP_BUCKETS")
    for old_load in collect(get_components(PSY.PowerLoad, sys))
        PSY.convert_component!(sys, old_load, PSY.StandardLoad)
    end
    for load in get_components(PSY.StandardLoad, sys)
        _consolidate_zip_model!(load, bucket)
    end
    return
end

"""
Sum a `StandardLoad`'s three ZIP buckets into `bucket`, zeroing the other two.

Sums rather than moves one bucket: a parsed load can already split its power across the
three, and selecting a model means the whole load behaves that way. Read and written in
device base, the basis the struct stores, so nothing is rescaled.
"""
function _consolidate_zip_model!(load::PSY.StandardLoad, bucket::Symbol)
    for (prefix, suffix) in _ZIP_QUANTITIES
        total = _total_zip_power(load, prefix, suffix)
        for b in _ZIP_BUCKETS
            value = b === bucket ? total : 0.0
            setter = getproperty(PSY, Symbol("set_", prefix, b, "_", suffix, "!"))
            setter(load, value * u"CU")
        end
    end
    return
end

"""
Total of a `StandardLoad`'s three ZIP buckets for one power quantity, in device base.

`prefix` is `""` for the operating point or `"max_"` for the limit, `suffix` is
`"active_power"` or `"reactive_power"` — the halves `_ZIP_QUANTITIES` pairs up. PSY supplies
this aggregate only for `max_active_power` (`get_max_active_power(::StandardLoad, units)`),
so the other three are summed the same way here.
"""
function _total_zip_power(
    load::PSY.StandardLoad,
    prefix::AbstractString,
    suffix::AbstractString,
)
    return sum(
        getproperty(PSY, Symbol("get_", prefix, b, "_", suffix))(load, u"CU")
        for b in _ZIP_BUCKETS
    )
end

function build_psid_psse_test_constantI_load(; kwargs...)
    sys = build_psid_psse_test_constantP_load(; kwargs...)
    _set_zip_load_model!(sys, :current)
    return sys
end

function build_psid_psse_test_exp_load(; kwargs...)
    sys = build_psid_psse_test_constantP_load(; kwargs...)
    # `StandardLoad`, not `PowerLoad`: the PSS/E parser emits the former, so iterating the
    # latter matched nothing and this builder returned a system with no exponential load at
    # all. Powers are summed across the ZIP buckets and passed in device base, which is what
    # the constructor stores.
    for l in collect(get_components(PSY.StandardLoad, sys))
        exp_load = PSY.ExponentialLoad(;
            name = PSY.get_name(l),
            available = PSY.get_available(l),
            bus = PSY.get_bus(l),
            active_power = _total_zip_power(l, "", "active_power"),
            reactive_power = _total_zip_power(l, "", "reactive_power"),
            # PSY renamed these from `active_power_coefficient`/`reactive_power_coefficient`.
            # Same meaning: the voltage exponent, 0 = constant power.
            alpha = 0.0,
            beta = 0.0,
            base_power = PSY.get_base_power(l, u"NU"),
            max_active_power = _total_zip_power(l, "max_", "active_power"),
            max_reactive_power = _total_zip_power(l, "max_", "reactive_power"),
            input_basis = u"CU",
        )
        PSY.remove_component!(sys, l)
        PSY.add_component!(sys, exp_load)
    end
    return sys
end

function build_psid_test_indmotor(; raw_data, kwargs...)
    sys_kwargs = filter_kwargs(; kwargs...)
    raw_file = joinpath(raw_data, "TVC_System_motor.raw")
    dyr_file = joinpath(raw_data, "TVC_System_motor.dyr")
    pm_data = PowerFlowFileParser.PowerModelsData(raw_file)
    sys = system_from_openapi(pm_data, dyr_file; sys_kwargs...)
    return sys
end

function build_psid_test_5th_indmotor(; kwargs...)
    sys = build_psid_test_indmotor(; kwargs...)
    load = first(get_components(PSY.ElectricLoad, sys))
    # Include the induction motor
    dynamic_injector = Ind_Motor(load)
    add_component!(sys, dynamic_injector, load)
    return sys
end

function build_psid_test_3rd_indmotor(; kwargs...)
    sys = build_psid_test_indmotor(; kwargs...)
    load = first(get_components(PSY.ElectricLoad, sys))
    # Include the induction motor
    dynamic_injector = Ind_Motor3rd(load)
    add_component!(sys, dynamic_injector, load)
    return sys
end
