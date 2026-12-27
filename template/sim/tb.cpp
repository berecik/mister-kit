// tb.cpp: the test bench of MyCore. The common part (clock, picture, keys, files, script, window, waveforms)
// is in lib/mister_sim.h; here is only what belongs to this machine.   sim/obj_dir/sim --help
#include "Vmycore.h"
#include "Vmycore___024root.h"   // internal signals: t->rootp->mycore__DOT__name
#include "mister_sim.h"

int main(int argc, char **argv) {
	Verilated::commandArgs(argc, argv);
	msim::Options o(argc, argv);
	for (auto &a : o.rest) { printf("unknown option %s\n", a.c_str()); return 2; }
	auto *t = new Vmycore;
	msim::Sim<Vmycore> sim(t, CLK_HZ);

	// inputs that the menu sets on the MiSTer: environment variables here
	t->strip_on = getenv("NOSTRIP") == nullptr;

	sim.audio_src = [&] { return (int16_t)t->audio; };

	// script actions of this machine (return false for an unknown one), e.g. "tape:FILE", "joy:left"
	sim.on_action = [&](const std::string &) { return false; };

	// work done on every clock: models of disks, traces of the CPU (TRACE=1), counters of edges
	// sim.on_clock = [&] { };

	// the state printed after the run; the tests read it
	sim.on_report = [&] {
		auto r = t->rootp;
		printf("keys %u  last %02X  file sum %04X\n", (unsigned)r->mycore__DOT__key_count, (unsigned)r->mycore__DOT__last_code, (unsigned)r->mycore__DOT__file_sum);
	};
	return sim.main(o);
}
