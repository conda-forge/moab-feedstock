#include <iostream>
#include "moab/MOABConfig.h"
#include "moab/Core.hpp"
#include "moab/Range.hpp"
#include "moab/DiscreteGeometry/DGMSolver.hpp"

int main()
{
    moab::Core mb;
    const double coords[] = { 0, 0, 0, 1, 0, 0, 0, 1, 0 };
    moab::Range verts;
    if( mb.create_vertices( coords, 3, verts ) != moab::MB_SUCCESS || verts.size() != 3 )
    {
        std::cerr << "failed to create vertices" << std::endl;
        return 1;
    }
    // a class the autotools build compiled into libMOAB but CMake left out
    if( moab::DGMSolver::nchoosek( 5, 2 ) != 10 )
    {
        std::cerr << "DGMSolver::nchoosek(5, 2) != 10" << std::endl;
        return 1;
    }
    std::cout << "MOAB " << MOAB_PACKAGE_VERSION << ": created " << verts.size() << " vertices" << std::endl;
    return 0;
}
