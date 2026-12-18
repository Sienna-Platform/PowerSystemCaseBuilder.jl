# The outputs artifact of a case: the directory PowerFlowFileParser's `write_power_flow_case`
# writes (`outputs.json`, `outputs.h5` and the system bundle). Only a case built from a case
# file through PowerFlowFileParser has one; the build function of the case says which.

_has_outputs(::Function) = false
_has_outputs(::typeof(build_matpower)) = true
_has_outputs(::typeof(build_pti)) = true
_has_outputs(::typeof(build_psse_RTS_GMLC_sys)) = true

_case_pm_data(::Function, raw_data::AbstractString) =
    PowerFlowFileParser.PowerModelsData(raw_data)
_case_pm_data(::typeof(build_matpower), raw_data::AbstractString) =
    drop_known_unread_matpower_data!(PowerFlowFileParser.PowerModelsData(raw_data))

"""
Whether the case `name` of `category` has an outputs artifact, which
[`build_system_with_outputs`](@ref) returns with its [`PowerSystems.System`](@extref).

Only a case built from a case file through `PowerFlowFileParser` has one.
A case built by hand does not.

# Arguments
- `category::Type{<:SystemCategory}`: A subtype of [`SystemCategory`](@ref)
- `name::AbstractString`: Name of the `System`
- `system_catalog::SystemCatalog`: Defaults to the `PowerSystemCaseBuilder.jl` catalog of `System`s
"""
function has_outputs(
    category::Type{<:SystemCategory},
    name::AbstractString;
    system_catalog::SystemCatalog = SystemCatalog(SYSTEM_CATALOG),
)
    descriptor = get_system_descriptor(category, system_catalog, String(name))
    return _has_outputs(get_build_function(descriptor))
end

function _outputs_dir(name::AbstractString, case_args::Dict{Symbol, <:Any})
    return joinpath(get_serialization_dir(case_args), name * "_outputs")
end

# The artifact is written under a staging name and renamed into place, so a directory that
# exists is complete and concurrent builders never read each other's half-written files.
function _write_outputs_artifact(
    dir::AbstractString,
    descriptor::SystemDescriptor,
    sys_kwargs,
)
    mkpath(dirname(dir))
    staging = mktempdir(dirname(dir))
    try
        pm_data = _case_pm_data(get_build_function(descriptor), get_raw_data(descriptor))
        PowerFlowFileParser.write_power_flow_case(
            joinpath(staging, "artifact"),
            pm_data;
            sys_kwargs...,
        )
        rm(dir; recursive = true, force = true)
        mv(joinpath(staging, "artifact"), dir)
    finally
        rm(staging; recursive = true, force = true)
    end
    return
end

"""
Builds a [`PowerSystems.System`](@extref) as [`build_system`](@ref) does, together with the
outputs artifact of the same case: the solved operating point its case file carries.

Returns the `System` and the directory of the artifact, which holds `outputs.json`,
`outputs.h5` and the system bundle, and which `InfrastructureSystems.open_outputs_reader`
opens.
The artifact comes from the same file and the same `System` keyword arguments as the
`System`.
It is cached beside the serialized `System`, written once per case, and rebuilt when
`force_build = true`.
Keyword arguments that go to the `System` bypass the cache, so the artifact is written to a
temporary directory that is removed when the process exits.

Throws an `ArgumentError` when the case has no artifact; see [`has_outputs`](@ref).

# Arguments
- `category::Type{<:SystemCategory}`: A subtype of [`SystemCategory`](@ref)
- `name::AbstractString`: Name of the `System` to build

# Accepted Key Words
Those of [`build_system`](@ref).
"""
function build_system_with_outputs(
    category::Type{<:SystemCategory},
    name::AbstractString,
    print_stat::Bool = false;
    force_build::Bool = false,
    system_catalog::SystemCatalog = SystemCatalog(SYSTEM_CATALOG),
    kwargs...,
)
    name = String(name)
    descriptor = get_system_descriptor(category, system_catalog, name)
    if !_has_outputs(get_build_function(descriptor))
        throw(
            ArgumentError(
                "The case $(name) of category $(category) has no outputs artifact: it is " *
                "not built from a case file through PowerFlowFileParser. " *
                "`has_outputs` tells which cases have one.",
            ),
        )
    end
    (sys_kwargs, case_kwargs) = _split_build_kwargs(descriptor; kwargs...)
    sys = build_system(category, name, print_stat; force_build, system_catalog, kwargs...)
    if isempty(sys_kwargs)
        dir = _outputs_dir(name, case_kwargs)
        if force_build || !isdir(dir)
            _write_outputs_artifact(dir, descriptor, sys_kwargs)
        end
    else
        dir = joinpath(mktempdir(), "artifact")
        _write_outputs_artifact(dir, descriptor, sys_kwargs)
    end
    return (sys, dir)
end
