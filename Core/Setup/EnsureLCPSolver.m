function Rebuilt = EnsureLCPSolver
% ENSURELCPSOLVER   Rebuild the LCP solver from its bundled source if its MEX file does not work.
%
% The macOS binary that tbxmanager downloads dates from 2013. It looks for MATLAB's libraries in its
% own folder, so it does not load on current MATLAB releases. Returns true if a working replacement
% was installed. The original is kept alongside it, with the extension .orig.

    Rebuilt = false;

    if ispc || LCPWorks
        return;
    end

    MEXPath = which( 'lcp' );
    [ SourceFolder, ~, Extension ] = fileparts( MEXPath );
    if ~strcmp( Extension, [ '.' mexext ] )
        return;
    end

    SourceFiles = fullfile( SourceFolder, { 'lcp.c', 'lcp_main.c', 'lcp_matrix.c', 'lumod_dense.c' } );
    if ~all( cellfun( @( File ) exist( File, 'file' ) == 2, SourceFiles ) )
        return;
    end

    fprintf( '\n' );
    disp( 'The LCP solver does not work. Attempting to rebuild it from source.' );
    fprintf( '\n' );

    BuildFolder = tempname;
    mkdir( BuildFolder );
    CleanUp = onCleanup( @() rmdir( BuildFolder, 's' ) );

    try
        mex( '-largeArrayDims', '-outdir', BuildFolder, SourceFiles{:}, '-lmwblas', '-lmwlapack' );

        % Test the new file before replacing the old one.
        addpath( BuildFolder );
        clear lcp;
        rehash path;
        NewWorks = LCPWorks;
        clear lcp;
        rmpath( BuildFolder );
        if ~NewWorks
            error( 'dynareOBC:LCPRebuild', 'The rebuilt LCP solver did not pass its test.' );
        end

        if exist( [ MEXPath '.orig' ], 'file' ) ~= 2
            copyfile( MEXPath, [ MEXPath '.orig' ] );
        end
        movefile( fullfile( BuildFolder, [ 'lcp.' mexext ] ), MEXPath, 'f' );
        rehash path;
        Rebuilt = LCPWorks;
    catch Error
        warning( 'dynareOBC:LCPRebuild', '%s', [ 'Failed to rebuild the LCP solver, due to the error: ' Error.message ] );
    end

    if Rebuilt
        disp( 'Rebuilt the LCP solver.' );
        fprintf( '\n' );
    end

end

function Works = LCPWorks
    M = [ 2, 1; 1, 2 ];
    q = [ -1; -1 ];
    try
        [ z, ~, ~, ExitFlag ] = lcp( M, q );
        Works = ExitFlag == 1 && norm( z - [ 1; 1 ] / 3, Inf ) < 1e-8;
    catch
        Works = false;
    end
end
