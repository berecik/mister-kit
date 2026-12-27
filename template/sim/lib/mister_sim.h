// mister_sim.h: what every Verilator test bench of a MiSTer core needs. Shared by all cores (do not edit in a core:
// change it in mister-kit and run mister-sync). License: GPL-3.0 or later.
//
//   clock and time in milliseconds          Sim::step(), Sim::ms()
//   the picture -> PNG, size and CRC        Sim::frame, save_png(), frame_crc()
//   PS/2 keys as hps_io delivers them       Sim::key(), key names: ps2_code()
//   files as hps_io delivers them           Sim::send_file()
//   a script of timed actions               Sim::main(): "200:a,+100:enter,+50:load:file.bin"
//   sound -> WAV                            Sim::audio_src, --wav
//   waveforms (FST)                         --fst, in a build made with --trace-fst (make wave)
//   a window with a live picture and keys   --window, when built with SDL2 (make run); msim::Window without Sim
//   SD card images (read and write)         SdModel
//
// The machine module must have these ports: clk, reset, ce_pix, r, g, b, hblank, vblank. Keys need ps2_key[10:0],
// files need ioctl_download, ioctl_wr, ioctl_index, ioctl_addr, ioctl_dout. Everything else goes through hooks.
#pragma once
#include "verilated.h"
#if VM_TRACE_FST
#include "verilated_fst_c.h"
#endif
#include <zlib.h>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <map>
#include <deque>
#include <string>
#include <vector>
#ifdef WITH_SDL
#include <SDL.h>
#endif

namespace msim {

// ---------------------------------------------------------------------------------------------- picture
struct Frame {
	int w = 0, h = 0;
	std::vector<uint8_t> rgb;
};

inline bool save_png(const std::string &name, const Frame &f) {
	if (!f.w || !f.h) return false;
	std::vector<uint8_t> raw;
	raw.reserve((f.w * 3 + 1) * f.h);
	for (int y = 0; y < f.h; y++) {
		raw.push_back(0);
		raw.insert(raw.end(), f.rgb.begin() + y * f.w * 3, f.rgb.begin() + (y + 1) * f.w * 3);
	}
	uLongf n = compressBound(raw.size());
	std::vector<uint8_t> z(n);
	compress(z.data(), &n, raw.data(), raw.size());
	FILE *fp = fopen(name.c_str(), "wb");
	if (!fp) return false;
	auto be = [](uint8_t *b, uint32_t v) { b[0] = v >> 24; b[1] = v >> 16; b[2] = v >> 8; b[3] = v; };
	auto chunk = [&](const char *type, const uint8_t *d, uint32_t len) {
		uint8_t b[4];
		be(b, len); fwrite(b, 1, 4, fp); fwrite(type, 1, 4, fp);
		if (len) fwrite(d, 1, len, fp);
		be(b, crc32(crc32(0, (const Bytef *)type, 4), d, len)); fwrite(b, 1, 4, fp);
	};
	fwrite("\x89PNG\r\n\x1a\n", 1, 8, fp);
	uint8_t h[13] = {0, 0, 0, 0, 0, 0, 0, 0, 8, 2, 0, 0, 0};
	be(h, f.w); be(h + 4, f.h);
	chunk("IHDR", h, 13); chunk("IDAT", z.data(), n); chunk("IEND", nullptr, 0);
	fclose(fp);
	return true;
}

inline uint32_t frame_crc(const Frame &f) { return f.rgb.empty() ? 0 : crc32(0, f.rgb.data(), f.rgb.size()); }

// ---------------------------------------------------------------------------------------------- keys
// PS/2 set 2 code of a key name; +0x100 = extended (E0). -1 = unknown name.
inline int ps2_code(const std::string &name) {
	static const std::map<std::string, int> k = {
		{"a", 0x1C}, {"b", 0x32}, {"c", 0x21}, {"d", 0x23}, {"e", 0x24}, {"f", 0x2B}, {"g", 0x34}, {"h", 0x33}, {"i", 0x43},
		{"j", 0x3B}, {"k", 0x42}, {"l", 0x4B}, {"m", 0x3A}, {"n", 0x31}, {"o", 0x44}, {"p", 0x4D}, {"q", 0x15}, {"r", 0x2D},
		{"s", 0x1B}, {"t", 0x2C}, {"u", 0x3C}, {"v", 0x2A}, {"w", 0x1D}, {"x", 0x22}, {"y", 0x35}, {"z", 0x1A},
		{"0", 0x45}, {"1", 0x16}, {"2", 0x1E}, {"3", 0x26}, {"4", 0x25}, {"5", 0x2E}, {"6", 0x36}, {"7", 0x3D}, {"8", 0x3E}, {"9", 0x46},
		{"`", 0x0E}, {"-", 0x4E}, {"=", 0x55}, {"[", 0x54}, {"]", 0x5B}, {"\\", 0x5D}, {";", 0x4C}, {"'", 0x52},
		{"comma", 0x41}, {".", 0x49}, {"/", 0x4A}, {"space", 0x29}, {"enter", 0x5A}, {"esc", 0x76}, {"bksp", 0x66}, {"tab", 0x0D},
		{"caps", 0x58}, {"shift", 0x12}, {"rshift", 0x59}, {"ctrl", 0x14}, {"alt", 0x11}, {"rctrl", 0x114}, {"ralt", 0x111},
		{"f1", 0x05}, {"f2", 0x06}, {"f3", 0x04}, {"f4", 0x0C}, {"f5", 0x03}, {"f6", 0x0B}, {"f7", 0x83}, {"f8", 0x0A},
		{"f9", 0x01}, {"f10", 0x09}, {"f11", 0x78}, {"f12", 0x07},
		{"up", 0x175}, {"down", 0x172}, {"left", 0x16B}, {"right", 0x174}, {"home", 0x16C}, {"end", 0x169},
		{"pgup", 0x17D}, {"pgdn", 0x17A}, {"ins", 0x170}, {"del", 0x171},
		{"kp0", 0x70}, {"kp1", 0x69}, {"kp2", 0x72}, {"kp3", 0x7A}, {"kp4", 0x6B}, {"kp5", 0x73}, {"kp6", 0x74}, {"kp7", 0x6C},
		{"kp8", 0x75}, {"kp9", 0x7D}, {"kp.", 0x71}, {"kp+", 0x79}, {"kp-", 0x7B}, {"kp*", 0x7C}, {"kp/", 0x14A}, {"kpenter", 0x15A},
	};
	auto it = k.find(name);
	if (it != k.end()) return it->second;
	if (name.size() > 1 && name[0] == '#') return strtol(name.c_str() + 1, nullptr, 16);   // "#1e0" = code by number
	return -1;
}

// A character of "type:text" as key names: "" = unknown, a leading '+' = with Shift (US keyboard).
inline std::string char_key(char c) {
	static const char *plain = "`1234567890-=[]\\;'./", *shifted = "~!@#$%^&*()_+{}|:\">?";
	if (c == ' ') return "space";
	if (c == '\n') return "enter";
	if (c == ',') return "comma";
	if (c == '<') return "+comma";
	if (c >= 'a' && c <= 'z') return std::string(1, c);
	if (c >= 'A' && c <= 'Z') return std::string("+") + char(c + 32);
	if (c && strchr(plain, c)) return std::string(1, c);
	if (const char *p = c ? strchr(shifted, c) : nullptr) return std::string("+") + plain[p - shifted];
	return "";
}

// ---------------------------------------------------------------------------------------------- window
// A live window, usable without Sim (a core with a test bench of its own shows its picture with it):
//   msim::Window win;                       // win.scale, win.name, win.fps (speed limit; 0 = none)
//   per frame:  win.show(rgb, w, h, machine_ms);   // the size may change between frames
//               msim::KeyChange k; while (win.next_key(k)) ...   // one PS/2 change at a time: k.code, k.down
//               if (win.quit) stop;
//   between frames, when none arrives for long: win.poll();
// F12 is not passed on: it saves the picture shown (window.png), like the screenshot of the MiSTer.
struct KeyChange { int code; bool down; };
#ifdef WITH_SDL
inline int sdl_ps2(SDL_Scancode s) {
	if (s >= SDL_SCANCODE_A && s <= SDL_SCANCODE_Z) return ps2_code(std::string(1, char('a' + s - SDL_SCANCODE_A)));
	if (s >= SDL_SCANCODE_1 && s <= SDL_SCANCODE_9) return ps2_code(std::string(1, char('1' + s - SDL_SCANCODE_1)));
	if (s >= SDL_SCANCODE_F1 && s <= SDL_SCANCODE_F12) return ps2_code("f" + std::to_string(1 + s - SDL_SCANCODE_F1));
	static const std::map<int, const char *> m = {
		{SDL_SCANCODE_0, "0"}, {SDL_SCANCODE_RETURN, "enter"}, {SDL_SCANCODE_ESCAPE, "esc"}, {SDL_SCANCODE_BACKSPACE, "bksp"},
		{SDL_SCANCODE_TAB, "tab"}, {SDL_SCANCODE_SPACE, "space"}, {SDL_SCANCODE_MINUS, "-"}, {SDL_SCANCODE_EQUALS, "="},
		{SDL_SCANCODE_LEFTBRACKET, "["}, {SDL_SCANCODE_RIGHTBRACKET, "]"}, {SDL_SCANCODE_BACKSLASH, "\\"},
		{SDL_SCANCODE_SEMICOLON, ";"}, {SDL_SCANCODE_APOSTROPHE, "'"}, {SDL_SCANCODE_GRAVE, "`"}, {SDL_SCANCODE_COMMA, "comma"},
		{SDL_SCANCODE_PERIOD, "."}, {SDL_SCANCODE_SLASH, "/"}, {SDL_SCANCODE_CAPSLOCK, "caps"}, {SDL_SCANCODE_LSHIFT, "shift"},
		{SDL_SCANCODE_RSHIFT, "rshift"}, {SDL_SCANCODE_LCTRL, "ctrl"}, {SDL_SCANCODE_RCTRL, "rctrl"}, {SDL_SCANCODE_LALT, "alt"},
		{SDL_SCANCODE_RALT, "ralt"}, {SDL_SCANCODE_UP, "up"}, {SDL_SCANCODE_DOWN, "down"}, {SDL_SCANCODE_LEFT, "left"},
		{SDL_SCANCODE_RIGHT, "right"}, {SDL_SCANCODE_HOME, "home"}, {SDL_SCANCODE_END, "end"}, {SDL_SCANCODE_PAGEUP, "pgup"},
		{SDL_SCANCODE_PAGEDOWN, "pgdn"}, {SDL_SCANCODE_INSERT, "ins"}, {SDL_SCANCODE_DELETE, "del"},
		{SDL_SCANCODE_KP_0, "kp0"}, {SDL_SCANCODE_KP_1, "kp1"}, {SDL_SCANCODE_KP_2, "kp2"}, {SDL_SCANCODE_KP_3, "kp3"},
		{SDL_SCANCODE_KP_4, "kp4"}, {SDL_SCANCODE_KP_5, "kp5"}, {SDL_SCANCODE_KP_6, "kp6"}, {SDL_SCANCODE_KP_7, "kp7"},
		{SDL_SCANCODE_KP_8, "kp8"}, {SDL_SCANCODE_KP_9, "kp9"}, {SDL_SCANCODE_KP_PERIOD, "kp."}, {SDL_SCANCODE_KP_PLUS, "kp+"},
		{SDL_SCANCODE_KP_MINUS, "kp-"}, {SDL_SCANCODE_KP_MULTIPLY, "kp*"}, {SDL_SCANCODE_KP_DIVIDE, "kp/"}, {SDL_SCANCODE_KP_ENTER, "kpenter"},
	};
	auto it = m.find(s);
	return it == m.end() ? -1 : ps2_code(it->second);
}
struct Window {
	int scale = 2;
	double fps = 60;
	std::string name = "MiSTer core simulator";
	bool quit = false;
	std::deque<KeyChange> keys;
	~Window() { if (started) SDL_Quit(); }
	// false when the window cannot be made
	bool show(const uint8_t *rgb, int w, int h, double machine_ms = -1) {
		if (!started) {
			if (SDL_Init(SDL_INIT_VIDEO)) { printf("SDL: %s\n", SDL_GetError()); quit = true; return false; }
			started = true; t0 = last = SDL_GetTicks();
		}
		if (w != shown.w || h != shown.h) {
			if (!win) {
				win = SDL_CreateWindow(name.c_str(), SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, w * scale, h * scale, SDL_WINDOW_RESIZABLE);
				ren = win ? SDL_CreateRenderer(win, -1, 0) : nullptr;
				if (!ren) { printf("SDL: %s\n", SDL_GetError()); quit = true; return false; }
			} else SDL_SetWindowSize(win, w * scale, h * scale);
			if (tex) SDL_DestroyTexture(tex);
			tex = SDL_CreateTexture(ren, SDL_PIXELFORMAT_RGB24, SDL_TEXTUREACCESS_STREAMING, w, h);
			shown.w = w; shown.h = h;
		}
		shown.rgb.assign(rgb, rgb + (size_t)w * h * 3);
		SDL_UpdateTexture(tex, nullptr, rgb, w * 3);
		SDL_RenderClear(ren); SDL_RenderCopy(ren, tex, nullptr, nullptr); SDL_RenderPresent(ren);
		uint32_t now = SDL_GetTicks(), frame_ms = fps > 0 ? uint32_t(1000 / fps) : 0;
		if (now - last < frame_ms) SDL_Delay(frame_ms - (now - last));      // never faster than the real machine
		last = SDL_GetTicks();
		if (machine_ms >= 0 && ++count % 30 == 0) {
			char title[160];
			snprintf(title, sizeof title, "%s - %.1f s, %.0f%% of real speed", name.c_str(), machine_ms / 1000, machine_ms / (last - t0 + 1) * 100);
			SDL_SetWindowTitle(win, title);
		}
		poll();
		return true;
	}
	void poll() {
		if (!started) return;
		SDL_Event e;
		while (SDL_PollEvent(&e)) {
			if (e.type == SDL_QUIT) quit = true;
			if ((e.type == SDL_KEYDOWN || e.type == SDL_KEYUP) && !e.key.repeat) {
				if (e.key.keysym.scancode == SDL_SCANCODE_F12) { if (e.type == SDL_KEYDOWN && save_png("window.png", shown)) printf("saved window.png\n"); continue; }
				int c = sdl_ps2(e.key.keysym.scancode);
				if (c >= 0) keys.push_back({c, e.type == SDL_KEYDOWN});
			}
		}
	}
	bool next_key(KeyChange &k) { if (keys.empty()) return false; k = keys.front(); keys.pop_front(); return true; }
private:
	SDL_Window *win = nullptr;
	SDL_Renderer *ren = nullptr;
	SDL_Texture *tex = nullptr;
	Frame shown;
	bool started = false;
	uint32_t t0 = 0, last = 0;
	uint64_t count = 0;
};
#else
struct Window {
	int scale = 2;
	double fps = 60;
	std::string name;
	bool quit = false;
	bool show(const uint8_t *, int, int, double = -1) { if (!quit) printf("this build has no window: install SDL2 and build again\n"); quit = true; return false; }
	void poll() {}
	bool next_key(KeyChange &) { return false; }
};
#endif

// ---------------------------------------------------------------------------------------------- options
struct Options {
	double ms = 500, hold = 60, from = 0, to = 1e30;
	std::string rom, script, png, wav, fst;
	bool window = false, quiet = false;
	int scale = 2;
	std::vector<std::string> rest;       // what the library did not understand: for the core's own test bench

	static void usage(const char *prog) {
		printf("usage: %s [options]\n"
		       "  --ms N            run for N milliseconds of the machine's time (default 500; with --window: 0 = until closed)\n"
		       "  --rom FILES       boot.rom, sent as index 0 before reset ends; \"a.rom,4000:b.rom\" = the second from 4000 hex\n"
		       "  --keys SCRIPT     timed actions separated by commas, \"MS:action\" or \"+MS:action\" (after the previous one):\n"
		       "                      a  enter  f1  up ...     press and release a key (see ps2_code in mister_sim.h)\n"
		       "                      down:KEY  up:KEY         press or release only\n"
		       "                      type:TEXT                type a text (US keyboard; no commas)\n"
		       "                      load:FILE[@INDEX]        send a file as the menu does (default index 1)\n"
		       "                      reset                    pulse reset\n"
		       "                      png:FILE                 save the picture at that moment\n"
		       "                      anything else            goes to the core's test bench\n"
		       "  --hold N          how long a key is held, ms (default 60)\n"
		       "  --png FILE        save the last picture\n"
		       "  --wav FILE        save the sound (48 kHz, 16 bits, mono)\n"
		       "  --fst FILE        save waveforms (only in the build made by \"make wave\"); --from MS and --to MS limit them\n"
		       "  --window [SCALE]  show the picture live and take the keys of this computer (only when built with SDL2)\n"
		       "  --quiet           no summary line\n", prog);
	}
	Options(int argc, char **argv) {
		for (int i = 1; i < argc; i++) {
			std::string a = argv[i];
			auto val = [&]() -> std::string { if (i + 1 >= argc) { printf("%s needs a value\n", a.c_str()); exit(2); } return argv[++i]; };
			if (a == "--ms") ms = atof(val().c_str());
			else if (a == "--hold") hold = atof(val().c_str());
			else if (a == "--from") from = atof(val().c_str());
			else if (a == "--to") to = atof(val().c_str());
			else if (a == "--rom") rom = val();
			else if (a == "--keys" || a == "--script") script = val();
			else if (a == "--png") png = val();
			else if (a == "--wav") wav = val();
			else if (a == "--fst") fst = val();
			else if (a == "--quiet") quiet = true;
			else if (a == "--window") { window = true; if (i + 1 < argc && isdigit((unsigned char)argv[i + 1][0])) scale = atoi(argv[++i]); }
			else if (a == "--help" || a == "-h") { usage(argv[0]); exit(0); }
			else rest.push_back(a);
		}
	}
};

// ---------------------------------------------------------------------------------------------- the simulator
template <class Top> struct Sim {
	Top *t;
	double clk_hz;
	uint64_t tick = 0;                    // clocks since the start
	Frame frame;                          // the last complete picture
	uint64_t frames = 0;
	std::function<void()> on_clock;       // called after every rising edge (models of SD cards, traces, counters)
	std::function<int()> audio_src;       // returns the current signed 16-bit sample; needed for --wav
	std::function<bool(const std::string &)> on_action;   // script actions the library does not know; false = error
	std::function<void()> on_report;      // prints the core's own state at the end

	// keys and files are optional: a machine without those ports still simulates
	static constexpr bool has_keys = requires(Top *p) { p->ps2_key; };
	static constexpr bool has_ioctl = requires(Top *p) { p->ioctl_download; };

	Sim(Top *top, double hz) : t(top), clk_hz(hz), cur(MAXW * MAXH * 3) { period_ps = uint64_t(1e12 / hz); }

	double ms() const { return tick * 1000.0 / clk_hz; }

	void step() {
		t->clk = 1; t->eval();
		video();
		if (wav_on) audio();
		if (on_clock) on_clock();
#if VM_TRACE_FST
		if (tfp && trace_live()) tfp->dump(tick * period_ps);
#endif
		t->clk = 0; t->eval();
#if VM_TRACE_FST
		if (tfp && trace_live()) tfp->dump(tick * period_ps + period_ps / 2);
#endif
		tick++;
	}
	void steps(uint64_t n) { while (n--) step(); }
	void run_ms(double m) { uint64_t end = tick + uint64_t(m * clk_hz / 1000); while (tick < end) step(); }

	// a key event exactly as hps_io gives it: bit 10 changes, bit 9 = pressed, bit 8 = extended
	void key(int code, bool pressed) {
		if constexpr (has_keys) {
			key_toggle = !key_toggle;
			t->ps2_key = (key_toggle << 10) | (pressed << 9) | (code & 0x1FF);
		}
	}
	bool key(const std::string &name, bool pressed) {
		int c = ps2_code(name);
		if (c < 0) return false;
		key(c, pressed);
		return true;
	}

	// a file exactly as hps_io gives it: one byte every "gap" clocks. start = address of the first byte.
	bool send_file(const std::string &name, int index, unsigned start = 0, int gap = 8, bool frame_it = true) {
		if constexpr (has_ioctl) {
			FILE *f = fopen(name.c_str(), "rb");
			if (!f) { printf("cannot open %s\n", name.c_str()); return false; }
			if (frame_it) { t->ioctl_index = index; t->ioctl_download = 1; steps(8); }
			int c;
			unsigned addr = start;
			while ((c = fgetc(f)) != EOF) {
				t->ioctl_addr = addr++; t->ioctl_dout = c; t->ioctl_wr = 1; step();
				t->ioctl_wr = 0; steps(gap - 1);
			}
			fclose(f);
			if (frame_it) { t->ioctl_download = 0; steps(8); }
			return true;
		} else {
			printf("%s: the machine has no ioctl ports\n", name.c_str());
			return false;
		}
	}

	// The whole run: reset, boot.rom, the script, the summary. Returns the exit code of the program.
	int main(const Options &o) {
#if VM_TRACE_FST
		if (!o.fst.empty()) {
			Verilated::traceEverOn(true);
			tfp = new VerilatedFstC;
			t->trace(tfp, 99);
			tfp->open(o.fst.c_str());
			trace_from = o.from; trace_to = o.to;
		}
#else
		if (!o.fst.empty()) { printf("this build has no waveforms: use \"make wave\"\n"); return 2; }
#endif
		wav_on = !o.wav.empty();
		if (wav_on && !audio_src) { printf("--wav: the test bench did not set audio_src\n"); return 2; }
		t->reset = 1;
		steps(100);
		if (!o.rom.empty()) {
			if constexpr (has_ioctl) { t->ioctl_index = 0; t->ioctl_download = 1; steps(8); }
			size_t p = 0;
			while (p <= o.rom.size()) {
				size_t e = o.rom.find(',', p);
				std::string part = o.rom.substr(p, e == std::string::npos ? e : e - p);
				unsigned addr = 0;
				size_t c = part.find(':');
				if (c != std::string::npos) { addr = strtoul(part.substr(0, c).c_str(), nullptr, 16); part = part.substr(c + 1); }
				if (!send_file(part, 0, addr, 2, false)) return 1;
				if (e == std::string::npos) break;
				p = e + 1;
			}
			if constexpr (has_ioctl) t->ioctl_download = 0;
		}
		steps(100);
		t->reset = 0;
		if (!parse(o.script, o.hold)) return 2;
		int rc = o.window ? run_window(o) : run_plain(o);
		if (rc) return rc;
		if (!o.png.empty() && !save_png(o.png, frame)) printf("no picture to save in %s\n", o.png.c_str());
		if (wav_on) save_wav(o.wav);
#if VM_TRACE_FST
		if (tfp) { tfp->close(); }
#endif
		if (!o.quiet) printf("time %.1f ms  frames %lu  picture %dx%d  crc %08X\n", ms(), (unsigned long)frames, frame.w, frame.h, frame_crc(frame));
		if (on_report) on_report();
		t->final();
		return 0;
	}

private:
	// --- picture: the active area is measured, not assumed
	static const int MAXW = 2048, MAXH = 1200;
	std::vector<uint8_t> cur;
	int x = 0, y = 0, w = 0;
	bool hb = false, vb = false;
	void video() {
		if (!t->ce_pix) return;
		bool h = t->hblank, v = t->vblank;
		if (!h && !v && x < MAXW && y < MAXH) {
			uint8_t *p = &cur[(y * MAXW + x) * 3];
			p[0] = t->r; p[1] = t->g; p[2] = t->b;
			x++;
		}
		if (h && !hb) { if (x) { if (x > w) w = x; y++; } x = 0; }
		if (v && !vb) {
			if (w && y) {
				frame.w = w; frame.h = y; frame.rgb.resize(w * y * 3);
				for (int l = 0; l < y; l++) memcpy(&frame.rgb[l * w * 3], &cur[l * MAXW * 3], w * 3);
				frames++;
			}
			y = 0; w = 0; x = 0;
		}
		hb = h; vb = v;
	}

	// --- sound
	bool wav_on = false;
	double wav_next = 0;
	std::vector<int16_t> wav;
	void audio() {
		if (tick < wav_next) return;
		wav_next += clk_hz / 48000;
		wav.push_back((int16_t)audio_src());
	}
	void save_wav(const std::string &name) {
		FILE *f = fopen(name.c_str(), "wb");
		if (!f) return;
		uint32_t n = wav.size() * 2, h[] = {36 + n, 16, 0x10001, 48000, 96000, 0x100002, n};
		fwrite("RIFF", 1, 4, f); fwrite(&h[0], 4, 1, f); fwrite("WAVEfmt ", 1, 8, f); fwrite(&h[1], 4, 5, f);
		fwrite("data", 1, 4, f); fwrite(&h[6], 4, 1, f); fwrite(wav.data(), 2, wav.size(), f);
		fclose(f);
	}

	// --- waveforms
	uint64_t period_ps;
#if VM_TRACE_FST
	VerilatedFstC *tfp = nullptr;
	double trace_from = 0, trace_to = 1e30;
	bool trace_live() const { double m = ms(); return m >= trace_from && m <= trace_to; }
#endif

	// --- script
	struct Event { double ms; std::string action; bool done; };
	std::vector<Event> events;
	bool key_toggle = false;

	bool parse(const std::string &script, double hold) {
		double last = 0;
		size_t p = 0;
		while (p < script.size()) {
			size_t e = script.find(',', p);
			std::string item = script.substr(p, e == std::string::npos ? e : e - p);
			p = e == std::string::npos ? script.size() : e + 1;
			if (item.empty()) continue;
			size_t c = item.find(':');
			if (c == std::string::npos) { printf("script: \"%s\" has no time\n", item.c_str()); return false; }
			double ms = item[0] == '+' ? last + atof(item.c_str() + 1) : atof(item.c_str());
			std::string a = item.substr(c + 1);
			if (a.rfind("type:", 0) == 0) {
				for (char ch : a.substr(5)) {
					std::string k = char_key(ch);
					if (k.empty()) { printf("script: cannot type '%c'\n", ch); return false; }
					bool shift = k[0] == '+' && k.size() > 1;
					if (shift) { k = k.substr(1); events.push_back({ms, "down:shift", false}); ms += hold / 2; }
					events.push_back({ms, "down:" + k, false});
					events.push_back({ms + hold, "up:" + k, false});
					if (shift) events.push_back({ms + hold * 1.5, "up:shift", false});
					ms += hold * 2.5;
				}
			} else if (ps2_code(a) >= 0) {
				events.push_back({ms, "down:" + a, false});
				events.push_back({ms + hold, "up:" + a, false});
			} else events.push_back({ms, a, false});
			last = ms;
		}
		return true;
	}
	bool act(const std::string &a) {
		if (a.rfind("down:", 0) == 0 || a.rfind("up:", 0) == 0) {
			bool down = a[0] == 'd';
			if (!key(a.substr(down ? 5 : 3), down)) { printf("script: unknown key in \"%s\"\n", a.c_str()); return false; }
			return true;
		}
		if (a == "reset") { t->reset = 1; steps(200); t->reset = 0; return true; }
		if (a.rfind("load:", 0) == 0) {
			std::string f = a.substr(5);
			int index = 1;
			size_t at = f.rfind('@');
			if (at != std::string::npos) { index = atoi(f.c_str() + at + 1); f = f.substr(0, at); }
			return send_file(f, index);
		}
		if (a.rfind("png:", 0) == 0) { save_png(a.substr(4), frame); return true; }
		if (on_action && on_action(a)) return true;
		printf("script: unknown action \"%s\"\n", a.c_str());
		return false;
	}
	bool due() {
		double m = ms();
		for (auto &e : events)
			if (!e.done && m >= e.ms) { e.done = true; if (!act(e.action)) return false; }
		return true;
	}
	int run_plain(const Options &o) {
		uint64_t end = uint64_t(o.ms * clk_hz / 1000), check = uint64_t(clk_hz / 20000) + 1;   // events every 0.05 ms
		while (tick < end && !Verilated::gotFinish()) {
			if (tick % check == 0 && !due()) return 2;
			step();
		}
		return 0;
	}

	// --- window
	int run_window(const Options &o) {
		Window win;
		win.scale = o.scale;
		uint64_t end = o.ms > 0 && o.ms != 500 ? uint64_t(o.ms * clk_hz / 1000) : ~0ull, shown = 0;
		uint64_t check = uint64_t(clk_hz / 20000) + 1, idle = uint64_t(clk_hz / 10);
		while (!win.quit && tick < end && !Verilated::gotFinish()) {
			uint64_t stop = tick + idle;         // look at the window at least every 0.1 s of machine time
			while (frames == shown && tick < stop) { if (tick % check == 0 && !due()) return 2; step(); }
			if (frames != shown && frame.w) {
				shown = frames;
				if (!win.show(frame.rgb.data(), frame.w, frame.h, ms())) return 2;
			} else win.poll();
			KeyChange k;
			while (win.next_key(k)) { key(k.code, k.down); steps(4); }
		}
		return 0;
	}
};

// ---------------------------------------------------------------------------------------------- SD card
// One image as hps_io serves it (ports sd_rd, sd_wr, sd_ack, sd_lba, sd_buff_addr, sd_buff_dout, sd_buff_din,
// sd_buff_wr, img_mounted, img_size on the machine module). Call clock() from Sim::on_clock.
// The answer comes late on purpose: a model that answers at once hides mistakes that the real MiSTer shows.
template <class Top> struct SdModel {
	Top *t;
	unsigned blk;                     // block size in bytes (512 << BLKSZ of hps_io)
	std::vector<uint8_t> image;
	std::string file;
	bool changed = false;
	SdModel(Top *top, unsigned block = 512) : t(top), blk(block) {}

	bool mount(const std::string &name) {
		FILE *f = fopen(name.c_str(), "rb");
		if (!f) { printf("cannot open %s\n", name.c_str()); return false; }
		fseek(f, 0, SEEK_END); image.resize(ftell(f)); fseek(f, 0, SEEK_SET);
		if (fread(image.data(), 1, image.size(), f) != image.size()) { fclose(f); return false; }
		fclose(f);
		file = name;
		t->img_size = image.size();
		mount_pulse = 2;
		return true;
	}
	// writes the changed image to another file (the original is never touched)
	bool save(const std::string &name) {
		FILE *f = fopen(name.c_str(), "wb");
		if (!f) return false;
		fwrite(image.data(), 1, image.size(), f); fclose(f);
		return true;
	}
	void clock() {
		t->img_mounted = mount_pulse > 0;
		if (mount_pulse) mount_pulse--;
		t->sd_buff_wr = 0;
		switch (state) {
		case 0:
			if (t->sd_rd || t->sd_wr) { writing = t->sd_wr && !t->sd_rd; state = 1; wait = 2000; }
			break;
		case 1:
			if (!--wait) { t->sd_ack = 1; base = (uint64_t)t->sd_lba * blk; n = 0; state = 2; wait = 4; }
			break;
		case 2:
			if (--wait) break;
			if (writing && n) {
				if (base + n - 1 >= image.size()) image.resize(base + n, 0);
				image[base + n - 1] = t->sd_buff_din; changed = true;
			}
			if (n == blk) { t->sd_ack = 0; state = 0; break; }
			t->sd_buff_addr = n;
			if (!writing) { t->sd_buff_dout = base + n < image.size() ? image[base + n] : 0xEE; t->sd_buff_wr = 1; }
			n++; wait = 3;
			break;
		}
	}

private:
	int state = 0, wait = 0, mount_pulse = 0;
	unsigned n = 0;
	uint64_t base = 0;
	bool writing = false;
};

}  // namespace msim
