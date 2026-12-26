function cfg = SetCoderCompatibility( cfg, DynamicMemory )
% SETCODERCOMPATIBILITY   Set MATLAB Coder options whose names or support vary across releases.
%
% Local addition (not part of the DynareOBC release), so that MEX files build on MATLAB R2022b
% with recent Apple Command Line Tools, and still build on newer MATLAB releases.

    if isprop( cfg, 'EnableDynamicMemoryAllocation' )
        cfg.EnableDynamicMemoryAllocation = DynamicMemory;
    elseif DynamicMemory
        cfg.DynamicMemoryAllocation = 'AllVariableSizeArrays';
    else
        cfg.DynamicMemoryAllocation = 'Off';
    end

    if isprop( cfg, 'SIMDAcceleration' )
        cfg.SIMDAcceleration = 'Full';
    end

    % Clang 17 calls __kmpc_dispatch_deinit after dynamically scheduled OpenMP loops. The OpenMP
    % library in R2022b and earlier lacks it. LLVM's own definition is empty, so supply the same.
    % It is weak because this code is inserted in every generated C file.
    if ismac && verLessThan( 'matlab', '9.14' )
        Stub = '__attribute__((weak, visibility("hidden"))) void __kmpc_dispatch_deinit( void *loc, int gtid ) { (void)loc; (void)gtid; }';
        cfg.CustomSourceCode = sprintf( '%s\n%s\n', cfg.CustomSourceCode, Stub );
    end
end
