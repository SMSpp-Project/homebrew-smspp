class Smspp < Formula
  desc "Framework to model and solve block-structured optimization problems"
  homepage "https://smspp.gitlab.io/"
  url "https://gitlab.com/api/v4/projects/smspp%2Fsmspp-project/packages/generic/smspp-project/0.8.0/smspp-project-0.8.0.tar.gz"
  sha256 "443563acb9b864675a3ee71895d1d767ca0820a34c3c088363b440ee08034a02"
  license "LGPL-3.0-only"

  bottle do
    root_url "https://ghcr.io/v2/smspp-project/smspp"
    sha256 cellar: :any, arm64_sequoia: "969e35b364b489f5b725ee149601a57a3f735e11dc3a610935739e26eb83a229"
    sha256 cellar: :any, x86_64_linux:  "aa32940f8de71a0274952d8148a40949e05a787ff8a50b6c40cfc6c67e0aa2d5"
  end

  depends_on "cmake" => :build
  depends_on "help2man" => :build
  depends_on "pkgconf" => :build
  depends_on "boost"
  depends_on "boost-mpi"
  depends_on "cadical"
  depends_on "dmeoli/ablemon/ablemon"
  depends_on "eigen"
  depends_on "highs"
  depends_on "liblinear"
  depends_on "libsvm"
  depends_on "minisat"
  depends_on "netcdf-cxx"
  depends_on "open-mpi"
  depends_on "smspp-project/smspp/daqp"
  depends_on "smspp-project/smspp/qpoases"
  depends_on "smspp-project/smspp/stopt"

  def install
    # CPLEX, Gurobi, SCIP and MOSEK are not redistributable, and the C
    # interface of Clarabel is in no formula, so the MILP Solvers come with
    # the HiGHS, DAQP and qpOASES backends alone; MCFLemonSolver takes
    # abLEMON, the maintained fork of LEMON, from its own tap; the channel of
    # the core is brew, so that for a class of a module that the formula
    # lacks the core says how to build it next to Homebrew
    args = %W[
      -DBUILD_SHARED_LIBS=ON
      -DBUILD_tests=OFF
      -DSMSpp_CHANNEL=brew
      -DFETCHCONTENT_FULLY_DISCONNECTED=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_CPLEX=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_GUROBI=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_SCIP=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_PIPS=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_MOSEK=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_Clarabel=ON
      -DCMAKE_DISABLE_FIND_PACKAGE_Torch=ON
      -DHiGHS_ROOT=#{formula_opt_prefix("highs")}
      -DDAQP_ROOT=#{formula_opt_prefix("daqp")}
      -DqpOASES_ROOT=#{formula_opt_prefix("qpoases")}
      -DStOpt_ROOT=#{formula_opt_prefix("stopt")}
      -DCADICAL_ROOT=#{formula_opt_prefix("cadical")}
      -DMINISAT_ROOT=#{formula_opt_prefix("minisat")}
      -DLEMON_ROOT=#{formula_opt_prefix("ablemon")}
    ]

    # the umbrella forces shared libraries and a package registry of its own
    rm "CMakeSettings.txt"

    system "cmake", "-S", ".", "-B", "build", *std_cmake_args, *args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    # every tool finds its configuration files next to the executable, and the
    # examples of the tools are installed with them
    examples = share/"SMS++_tools"
    mcf = shell_output("#{bin}/smspp_mcfblock_solver #{examples}/mcfblock_solver/examples/example.dmx")
    assert_in_delta 14, mcf[/Upper bound = (\S+)/, 1].to_f, 1e-2
    bkb = shell_output("#{bin}/smspp_bkblock_solver #{examples}/bkblock_solver/examples/example.txt")
    assert_in_delta 15, bkb[/Upper bound = (\S+)/, 1].to_f, 1e-2
    system bin/"smspp_ucblock_solver", "--version"
    system bin/"smspp_block_solver", "--help"
    assert_path_exists lib/shared_library("libMCFLemonSolver")

    (testpath/"CMakeLists.txt").write <<~CMAKE
      cmake_minimum_required(VERSION 3.21)
      project(consumer LANGUAGES CXX)
      find_package(SMS++ REQUIRED)
      find_package(UCBlock REQUIRED)
      add_executable(consumer consumer.cpp)
      target_link_libraries(consumer PRIVATE SMS++::SMS++ SMS++::UCBlock)
    CMAKE
    (testpath/"consumer.cpp").write <<~CPP
      #include <UCBlock.h>
      int main() { auto b = SMSpp_di_unipi_it::Block::new_Block( "UCBlock" ); return b ? 0 : 1; }
    CPP
    system "cmake", "-S", testpath, "-B", testpath/"build",
           "-DCMAKE_PREFIX_PATH=#{prefix}"
    system "cmake", "--build", testpath/"build"
    system testpath/"build/consumer"
  end
end
