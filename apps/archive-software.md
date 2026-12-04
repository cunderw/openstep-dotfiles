# Archive software for OPENSTEP 4.2 Intel: manifest

Date: 2026-12-02. Trial VMs: build VM `apps`, then a fresh build VM `apps2` for the final script run
(qcow2 overlays on `openstep42.bash-2026-12-02.img`).
The default items are in the user's VM since 2026-12-02 and the batch 2 items since 2026-12-03. `install-archive-software.sh` in this folder installs the items.

## How to install

1. Download each URL in `archive-software-urls.txt` (format `ITEM URL`) into `STAGING/ITEM/`.
2. Check the sha256 values below.
3. Run the script from the Mac:

```
STAGING=/path/to/staging apps/install-archive-software.sh /path/to/guest -            # default (user's) VM
STAGING=/path/to/staging apps/install-archive-software.sh /path/to/guest apps emacs   # one item in build VM apps
```

- The second argument is the VM name for `guest -vm`. `-` selects the default (user's) VM.
- The script skips an item that is already installed. `FORCE=1` installs it again.
- Run it only when the guest is idle. Reboot the guest after `sb16`.
- The default list has the items with result "works": sb16 x11 python perl cvs rcs classdump mpegplay doom samples.
- Opt-in items (name them on the command line): xs3mod omniweb movie create emacs resound omnipdf theshelf
  traveler granulator tree3d rsynth eval cedarword launchbar hextris chronographer owplugins taskmaster
  imageagent superdraw dotfiles cultureshock calliope irc.
- Small root disk: set `APPDIR=/LocalDisk/Apps X11DIR=/LocalDisk GUEST_TMP=/LocalDisk/tmp-sw DICTDIR=/LocalDisk/lib/dict`. The script then puts the
  .app folders in APPDIR with a symbolic link in `/LocalApps` each, and X11R6.3 in X11DIR with links `/usr/X11R6.3` and `/usr/X11R6`.
  Workspace opens an app through the link at once. `open -a NAME` finds it only after the next login (Workspace restart).
  Emacs (opt-in) always goes to `/LocalApps`.
- On a fresh build VM (`apps2`), the final script installed the default list in 4 minutes. A second run skipped every item.
  After a reboot with sound, the driver loaded, `sndplay` played, and Perl, Python, CVS, RCS and class-dump ran.

## Items

All sizes are in bytes.

| Name | Category | URL | sha256 | Licence | Install method | Install path | Trial result | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| SoundBlaster16 driver 4.01 | Driver | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/drivers/openstep/released/SoundBlaster16.pkg.compressed (45594) | d5d29a03668666356fab3d0241ce5f47234136d8f9c84445bc66e3dde1221127 | NeXT driver, part of OPENSTEP | Activate the driver that OPENSTEP 4.2 already has. Copy `Default.table` to `Instance0.table`. Add `SoundBlaster16` to "Active Drivers". Reboot. | `/usr/Devices/SoundBlaster16.config` | works | The base system already has a driver with the same version (4.01). The download is not needed. The kernel log shows "SoundBlaster16 at dma channels 1 and 5 irq 5". `sndplay` plays sound. See "Sound result". |
| Xnext 3.03 server | X11 server | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/X11/Xnext-server.3.03.m.NIS.b.tar.gz (2371119) | 8f9d81020540e43b50ea19c57fd86cf9f48ee02be4aa461d617edd24cbaecbc0 | Shareware, US$20. Pay the author if you keep it. | gnutar into `/LocalApps` | `/LocalApps/Xnext.app` | works | The X screen is a window (800x600, 24 bit). A licence panel opens at each start (Accept, Register, Terminate). Read `Xnext.3.03.HOWTO` and `Xnext.3.03.README` (same folder as the server). |
| X11R6.3 basic, lib, fonts | X11 clients and libraries | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/X11/X11R6.3-basic.m.NIS.b.tgz (2839577), .../X11R6.3-lib.m.NIS.b.tgz (2632030), .../X11R6.3-fonts.m.d.tgz (5889979) | basic c99fe9c58e085a802fef7f80b8adfed84dc870bf4a510df259ca0630bc966ee0; lib 169b4c9d27b6615a429c677fdc63959d38911125092913eb70b1e3f2d1167360; fonts c10736246520325b7f56b2ecbed37831f494e079a48b30a77ebfd57f90c2729d | X11 (MIT style) | gnutar into `/usr` | `/usr/X11R6.3`, link `/usr/X11R6` | works | `xclock` and `xterm` run in the Xnext window. Add `/usr/X11R6.3/bin` to PATH. Set `DISPLAY=localhost:0.0`. Xnext runs `~/.xinitrc` with csh. `X11R6.3-libfonts.m.I.tgz` (6342847, d6c1540a673fb13c42dbbf5dffad75f90d7966045f737978eb945fd697e62160) is downloaded but not used: it has the same files with uncompressed fonts. |
| Python 1.4 | Interpreter | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/unix/developer/language/python/python.14.m.NIS.b.tgz (11199), .../python.14.framework.NIS.tgz (1266450) | bin c2b067b1211c60b8195dac104685430ddc1af39fca2a345c343a6a86404ba605; framework 959f9e629a3b7db80461b1e53bcda4fbb9bbcb5e561f1b479e29c33828378d00 | Python licence (CWI) | gnutar | `/usr/local/bin/python`, `/LocalLibrary/Frameworks/Python.framework` | works | `import sys, string` works. Python needs Gdbm.framework (next row). |
| Gdbm framework 1.7.3 | Library | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/unix/developer/language/c_and_friends/gdbm.framework.b.NIS.tgz (39175) | 14223c15b7d3ed99d70a9a7968d92c2d33a188fc8a62043a81ed66be2bf366d6 | GPL | gnutar (part of item `python`) | `/usr/local/gnu/Frameworks/Gdbm.framework` | works | Without it, dyld stops python: "can't open library ... Gdbm.framework". |
| Perl 5.004_04 | Interpreter | https://ftp.nice.ch/pub/next/unix/script/perl.5.004_04.NIHS.bd.pkg.tar.gz (3332728) | 02cc54d070f0cf2cfcefe7ff9cddf091cf1a12c3a0867d21d16462e4d3e01cc4 | Artistic or GPL | Unpack the package payload `perl.pkg/perl.tar.gz` into `/usr/local` | `/usr/local/bin/perl`, `/usr/local/lib/perl5` | works | `perl -v` reports "built for next-fat". |
| CVS 1.9 | Version control | https://ftp.nice.ch/pub/next/unix/developer/cvs.1.9.NIHS.b.tar.gz (852117) | e67d7d19f09634e97b0f157f5e53acf8a51524304b787a0f9ef3b79825da6053 | GPL | Package payload into `/usr/local` | `/usr/local/bin/cvs` | works | `cvs -v` reports 1.9 client/server. |
| RCS 5.7 | Version control | https://ftp.nice.ch/pub/next/unix/developer/rcs.5.7.NIHS.b.pkg.tar.gz (838110) | afa65b9c588d7ace69499dfc556a64a400459455ac78d6ee4026d119e0400f4b | GPL | Package payload into `/usr/local` | `/usr/local/bin/rcs`, `ci`, `co` | works | `rcs -V` reports 5.7. |
| class-dump 2.1.1 | Dev tool | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/unix/developer/debugging/class-dump.2.1.1.m.NIS.bs.tgz (68069) | 2f5f458e261aaceffc9b8ecb799286687be35e4ace30eed2f9a033612aa3aefd | GPL | Copy the binary | `/usr/local/bin/class-dump` | works | Dumps the classes of XS3mod. |
| Emacs for NeXTstep 4.20a1 (GNU Emacs 19.34) | Editor | https://ftp.nice.ch/pub/next/unix/editor/Emacs_for_NeXTstep.4.20a1.NIHS.b.tar.gz (9065407) | a848ba15f90213ea784ab3cfeec7b161d633295a93a146787b2788e45cb32108 | GPL | Package payload into `/LocalApps`, then the package post_install (dump and links), then a wrapper | `/LocalApps/Emacs.app`, links in `/usr/local/bin` | fails (GUI); `emacs -batch` works | The dump (`temacs ... dump`) stops with "Memory fault". The wrapper `apps/emacs-wrapper.sh` (sha256 ae5abdfdf8ccde00ad71b7cff4c7193353b15aa4427c610353a4493192d6e6c1) runs the undumped temacs. Batch mode opens and reads files. The Emacs.app window does not open. Terminal mode is not tested. Opt-in item. |
| Create 5.2.1 (Stone Design) | Drawing | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/pub/StoneDesign/OpenStep/Create.5.2.1.m.NIS.b.tar.gz (7533190) | aaf7158ebff50ab3f08c3df1466b6e919fd5baa80f16df3f3ef5543b69706d4e | Commercial. Runs as a demo without a licence. No serial was used. | Package payload into `/LocalApps` | `/LocalApps/Create.app` | launches (opt-in) | At start it shows "License Limit Exceeded" with Quit, Demo, New License. |
| OmniWeb 3.1rc2a | Web browser | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/mirrors/omnigroup/OpenStep/OmniWeb-3.1rc2a-OSM-NIS.gnutar.gz (4904946) | b2bfeed633947a9260dbd444e19643669caf7daba8e218fdc46acd5756108dbd | Omni free single-user licence (file in the bundle) | gnutar into `/LocalApps` | `/LocalApps/OmniWeb.app` | launches (opt-in); installed in the user's VM 2026-12-03 | The window and a JavaScript alpha warning open. No page load was tested. |
| XS3mod 1.1 | Audio player (MOD, S3M, XM, IT, MPEG audio) | https://ftp.nice.ch/pub/next/audio/player/XS3mod.1.1.NI.b.tar.gz (1181079) | 16cc5d121676b022ef431f7164fd2694b009251eff3c59320e72a12d1f8a7478 | Free beta (README) | gnutar into `/LocalApps` | `/LocalApps/XS3mod.app` | fails (Stop) | Plays the sample `XS3mod.app/anne-sop.xm` through SB16. The Stop/Pause button breaks it: in 3 of 3 runs playback stopped and XS3mod froze (busy cursor; only kill ends it). In 1 run (with QEMU `wavcapture`) the whole guest kernel hung. Opt-in item. See "Sound result". |
| MPEGPlay 2.6 | Video player | https://ftp.nice.ch/pub/next/graphics/movie/MPEGPlay.2.6.NIHS.b.tar.gz (180172) | 4aeb73bbf4d8b8b1aaf161fb51ed2d5a2b9fbb8b1b263a227f66fe65c33af231 | Free, GNU terms (Info text) | gnutar into `/LocalApps` | `/LocalApps/MPEG_Play.app` | works | Plays `hula_small.mpg` (160x120 MPEG-1). Open files with Command-O. |
| Movie 3.0 | Video player | https://ftp.nice.ch/pub/next/graphics/movie/Movie.3.0.NIHS.bs.tar.gz (3694801) | 47bac86eff81b46673cb90732408874abd8d681c7782a657e0ca1526206ce251 | Free ("Copyright: none", README) | gnutar into `/LocalApps` | `/LocalApps/Movie.app` | launches (opt-in) | The process starts and the dock icon shows. Opening a file was not tested. |
| Sample files | Media samples | from the Movie archive (above) and XS3mod archive | see the two rows above | as the parent archive | gnutar (item `samples`) | `/usr/local/share/sw-samples/hula_small.mpg`, `objects.mpeg`; XM in `/LocalApps/XS3mod.app/anne-sop.xm` | works | MPEG-1 clips and an XM module. |
| NeXTdoom 1.2 | Game | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/mirrors/games/id/NeXTdoom1_2.tar.gz (2156333) | 2f67c2a3d39be2ac7076961c863a35e2477696eabb9e2830dd7ef733af439091 | id Software shareware (doom1.wad is the shareware episode) | gnutar into `/LocalApps` | `/LocalApps/Doom.app` | works | Fat binary (m68k, i486). The demo plays in a small "VGA Console" window. It uses 100% CPU. |
| Resound 2.5 | Sound editor | https://ftp.nice.ch/pub/next/audio/editor/Resound.2.5.NIHS.b.tar.gz (866993) | 3d86c0b41aa9d1c43a7593c817ef0fabd21d37ae1a1afccbf84dd325fbf19dec | Not stated in the archive (freely distributed NEXTSTEP 3.x app) | gnutar into APPDIR; the effect modules (`*.rmod`) into `/LocalLibrary/Resound` (README) | `APPDIR/Resound.app` (1786 KB), `/LocalLibrary/Resound` (721 KB) | works (opt-in, batch 2) | NEXTSTEP 3.x binary (i486 slice, 3.x shlibs). Before item `sb16` and a reboot, it stopped with a bus error in `_init_shlibs` while it loaded its nib (with and without the modules). After `sb16` and a reboot, it started and opened `Basso.snd` and showed the waveform. Play: QEMU `wavcapture` recorded 8192 frames, peak 9798. Edit: a drag selection, Edit > Delete and Document > Save changed the file from 3776 to 3476 samples. |
| OmniPDF 3.0b4b | PDF viewer | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/mirrors/omnigroup/OpenStep/OmniPDF-3.0b4b-OSM-NIS.pkg.tar.gz (746166) | cb5ea64047a77631bb4aafe718659f310a42aec7a2d65ae6cbbc7d40d61bc6cd | Omni free single-user licence (`OmniPDF-FreeSingleUser.omnilicense` in the bundle) | Package payload with `installer_bigtar` into APPDIR | `APPDIR/OmniPDF.app` (1565 KB) | works (opt-in, batch 2) | i486 slice. Needs the Omni frameworks 1998G (next row). It opened a one-page PDF 1.2 test file (Helvetica text and a blue rectangle) and drew both correctly. |
| Omni Frameworks 1998G2 | Library (for OmniPDF) | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/mirrors/omnigroup/OpenStep/OmniFrameworks-1998G2-OSM-NIS.pkg.tar.gz (3674762) | b80d02a1dbf19fbd4645cbfb583a7f12e8f40429ab41316f7ff57a33a986910d | Omni licence (not read; `OmniSourceLicense.html` is on the mirror) | Package payload with `installer_bigtar` into `/LocalLibrary/Frameworks` (part of item `omnipdf`) | `/LocalLibrary/Frameworks/O*.framework` (12 frameworks, 8257 KB) | works | Version folder `1998G`, the version that OmniPDF links. OmniWeb 3.1 has its own 1999C copies inside its bundle, so the two do not collide. |
| TheShelf 0.3.3a | Workspace shelf tool | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/tools/workspace/TheShelf.0.3.3a.m.NIS.bd.tgz (309678) | 7861e76faba124e68e223b551a11bfbf7a567bcdd2092a7e2e35f1dc29b7f082 | GPL (README) | gnutar into APPDIR | `APPDIR/TheShelf.app` (1176 KB) | works (opt-in, batch 2) | Needs MiscKit 2.0.5 and IconKit 4.2.1 (next rows). It opens a shelf panel across the bottom of the screen with the tabs Processes, Applications, Documents and Temporary; the Processes tab lists the running apps. |
| MiscKit 2.0.5 frameworks | Library (for TheShelf) | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/developer/resources/MiscKit.2.0.5.m.NIS.b.tgz (1293811) | 00a77d775ceead5d0b64a9fb5b7a3bf47f4c8074f8750b8569fa16f5acdd97ae | MiscKit licence (not stated in this binary archive) | gnutar; MiscFoundation, MiscSupport, MiscAppKit into `/LocalLibrary/Frameworks` (part of item `theshelf`) | `/LocalLibrary/Frameworks/Misc*.framework` (4762 KB) | works | MiscEOF is not installed (TheShelf does not use it). |
| IconKit 4.2.1 framework | Library (for TheShelf) | https://discmaster.textfiles.com/file/29330/Peanuts-Update.iso/OpenStep/developer/resources/IconKit.4.2.1.m.NIS.b.tgz (135287) | 0dfad7de5eb0ee6816eac9113cb07922943d201be9860c2c9368e1655928e76e | Unclear. The 1997 port announcement says the original author did not give the source away explicitly. | gnutar into `/LocalLibrary/Frameworks` (part of item `theshelf`) | `/LocalLibrary/Frameworks/IconKit.framework` (492 KB) | works | The shelf bundles ApplicationTrayShelf and IconViewShelf link it. Without it, dyld stops TheShelf. |
| Eval | Objective-C and PostScript evaluator (service) | https://ftp.nice.ch/pub/next/developer/apps/Eval.NIHS.bs.tar.gz (29376) | 134264dbe5acd4d75e0715c6ea00297d77ab350d5dbbec47f6a9604102dad3b7 | Not stated (Glen Diener, CCRMA; freely distributed) | /bin/tar into APPDIR (opt-in item `eval`) | `APPDIR/Eval.app` (51 KB) | fails in the trial; installed for the user's own trial | NEXTSTEP 3.x binary. gnutar skips every entry of this archive without an error; the NeXT `/bin/tar` reads it. The app launches. After a new login its services Eval/ObjC, Eval/PostScript and Eval/Show Transcript register, and Show Transcript opens the Transcript window. But Eval/ObjC (`[Eval printf: ...]`, the call that launched Eval) and Eval/PostScript (with Eval already running) gave no output in the Transcript. No `cc` process and no temporary files in /tmp were seen after the calls. |
| Traveler 1.2 | Relativistic star-travel simulator | https://ftp.nice.ch/pub/next/science/astronomy/Traveler.1.2.NI.b.gnutar.gz (318009) | c2ae73e72c6489c44d6d901d10cba171ab11c911197cc9b12b2f4540f1759e85 | Free (candidate list; no README in the archive) | gnutar; the archive holds one tar file `Traveler`, which holds Traveler.app | `APPDIR/Traveler.app` (1586 KB) | installed, not tested | NEXTSTEP 3.x binary with an i386 slice (3.x shlibs). Inner tar: 8 entries, all relative. |
| Granulator 1.3 | Granular synthesizer | https://ftp.nice.ch/pub/next/audio/apps/Granulator.1.3.I.b.tar.gz (29824) | 920806f9f90392b3c51b08aa44708bb7a47ab36196bf4df51f6abd77500200ed | Not stated (Aeldrik Pander, 1997) | gnutar into APPDIR | `APPDIR/Granulator.app` (97 KB) | installed, not tested | Intel only (non-fat i386), 3.x shlibs. Needs a mono 16-bit sound file and the SB16 driver. Use few voices under TCG. |
| Tree3D 3.1 | 3-D tree generator | https://ftp.nice.ch/pub/next/graphics/3d/Tree3D.3.1.NIHSA.bs.tar.gz (55669) | 13dbe1e93239a0e8b6d3fe9398fc8da27d70e0bb4e74307f8eb413dc2c503f2e | Free ("feel free to do what you want with it", README) | gnutar; only Tree3D.app into APPDIR (source not installed) | `APPDIR/Tree3D.app` (197 KB) | installed, not tested | Fat binary with an i386 slice, 3.x shlibs. |
| rsynth 2.0 | Text to speech (command line) | https://ftp.nice.ch/pub/next/unix/audio/rsynth.2.0.NIHS.b.tar.gz (188398) | 636738dc9f2301a77b96d5d91a1394c895aa29955e01a438c976fa94b4361cc9 | Public domain parts (README) | Copy `say`, `mkdictdb`, `dlookup` to `/usr/local/bin` | `/usr/local/bin/say` (352256), `mkdictdb`, `dlookup` | installed, smoke check only | Fat binaries with an i386 slice. They link only libsys_s: gdbm is linked in statically, so no Gdbm.framework is needed. Smoke check: `dlookup -d a hello` gives `HH AH L OW1`. `say -d a "hello from open step"` returned 0 after 1.9 s; the audio was not captured. |
| CMU pronouncing dictionary 0.4 (rsynth add-on) | Data (for rsynth) | https://ftp.nice.ch/pub/next/unix/audio/rsynth-addon-cmudict.tar.gz (5574668) | ba26106406e9cd9b2c1151d9c0b9abb15dc4363c3db792af3c4bc41efad88128 | CMU: use unrestricted (README) | The script unpacks only `cmudict.0.4.Z` in the guest and builds `aDict.db` with `mkdictdb`. `bDict.db` (the default of `say`) is a link to it. | `DICTDIR/aDict.db` (10657792), link `/usr/local/lib/dict` -> DICTDIR | installed | With the small-root-disk settings, DICTDIR is `/LocalDisk/lib/dict`. |
| CedarWord 1.1 | Word processor | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/pub/NEXTTOYOU/97.1-Fruehjahr/APPSTOYOU/CedarWord.1.1.NIHS.b.tar.gz (5103423) | cbf5d6a24b316566639aea90c804f5447212542c69c85e2c795af6207db8c738 | Commercial; needs a registration key (README). Demo behaviour not checked. | Package payload (NeXT Installer tar, 251 entries, all under `CedarWord.app/`) with `installer_bigtar`, then a gnutar copy into APPDIR | `APPDIR/CedarWord.app` (7681 KB) | installed, not tested | Fat binary with an i386 slice, 3.x shlibs only. |
| LaunchBar 1.10 | App and file launcher | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/pub/NEXTTOYOU/97.1-Fruehjahr/APPSTOYOU/LaunchBar.1.10.NIHS.b.tar.gz (340337) | 40cf97936dd5c7d540948131e0a1ab96b15c431dfc65e3c85eb1554a448b1240 | Unknown (candidate list) | gnutar into APPDIR | `APPDIR/LaunchBar.app` (807 KB) | installed, not tested | LaunchBar and its helper LBLauncher have an i386 slice and link 3.x shlibs only (with libdbkit_s). |
| Hextris 0.1 | Game (hexagonal Tetris) | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/pub/MiscKit/games/Hextris.0.1.m.NIS.b.tar.gz (688641) | 2a645d3dbed07ef49870ba8a3b3bafb76b86d782422d437f33497ab84c39e6ed | Free (candidate list) | gnutar into APPDIR | `APPDIR/Hextris.app` (887 KB) | installed, not tested | OPENSTEP 4.x binary with an i386 slice. Links only AppKit, Foundation and System. |
| Chronographer 1.20 | Calendar and scheduler | https://ftp.nice.ch/pub/next/tools/calendars/Chronographer.1.20.NIHS.b.tar.gz (3025798) | 86eb5d46e689f711c6a30e63e0bdb4e9b3700d8c97c225ef5241ce1702bd32f3 | Shareware (README) | Package payload (normal tar, 73 entries under `./Chronographer.app/`), then the post_install action (delete three old files), then a gnutar copy into APPDIR | `APPDIR/Chronographer.app` (5655 KB) | installed, not tested | Fat binary with an i386 slice, 3.x shlibs only. |
| OmniWeb plug-ins (JavaScript 1999-07-20, Flash 19990621, QuickTime 19990621, telnet 1999-10-21, OneTimeSetup 1999-10-21) | Browser plug-ins | https://fsck.technology/software/NeXT/next.68k.org%20Archive/otto/html/openstep.se/resources/files/mirrors/omnigroup/OpenStep/OmniWebPlugIns/JavaScript-OWPlugin-1999-07-20-OSM-NIS.gnutar.gz (549285), Flash-OWPlugin-19990621-OSM-NIS.gnutar.gz (91826), QuickTime-OWPlugin-19990621-OSM-NIS.gnutar.gz (18188), telnet-OWPlugin-1999-10-21-OSM-NIS.gnutar.gz (14033), OneTimeSetup-OWPlugin-1999-10-21-OSM-NIS.gnutar.gz (10453) | JavaScript b13f0c7f8a07d4dc395d64da4d1433f6a49c6a70465328316e96fcd23dc4213c; Flash 6f1c3562c2930b16a7408c1ed9811dbd866aa2b68dcab03a251e57920a7acf91; QuickTime f6d50bd0067dc2006f1cd5f34f1b3824deccb9a9d2977ac0a5f18618e7091011; telnet 76247a104eb77d5d430a2f32ef91e0fc928441851147924840177934e19021ef; OneTimeSetup 49855b9fadc84bd6b6d7233cec4a7b8fad6483b67f6c5c7f22f3e233e31d2006 | Omni (binary; `OmniSourceLicense.html` on the mirror, not read) | gnutar into `/LocalLibrary/PlugIns` (item `owplugins`) | `/LocalLibrary/PlugIns/*.plugin` (2341 KB) | installed, not tested | All have an i386 slice. OmniWeb 3.1 searches `~/Library/PlugIns`, then `/LocalLibrary/PlugIns`, then its own wrapper (`OFBundleRegistryConfig` in its Info-nextstep.plist). The plug-ins link the Omni frameworks 1999C at `/LocalLibrary/Frameworks/...`; those paths do not exist, but the OmniWeb launcher puts `OmniWeb.app/Resources/Frameworks` in `DYLD_FRAMEWORK_PATH`, and every linked 1999C framework is there. OmniWeb has its own JavaScript.plugin; which copy registers was not checked. |
| TaskMaster 1.81 (Lighthouse Design) | Project manager | https://discmaster.textfiles.com/file/30708/BGCD_8_Apps.iso/LighthouseApps/TaskMaster-1.81-MIHS/TaskMaster.pkg/TaskMaster.tar.Z (3973452) | a48b3a48c04729f048dd07957c2e85009fab67d14c37e2f164fa3e34db1147bb | Commercial; demo mode (candidate list) | Package payload (NeXT Installer tar, 151 entries, all under `TaskMaster.app/`) with `installer_bigtar`, then a gnutar copy into APPDIR | `APPDIR/TaskMaster.app` (13089 KB) | installed, not tested | Fat binary with an i386 slice, 3.x shlibs only. Only the `.tar.Z` of the package is used (`.info` and `.sizes` are kept in staging). FilterServicer 2.1 (MS Project import) is optional and not installed. |
| Image Agent 1.2e (Bacchus) | Image filter and conversion service | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/graphic/ImageAgent.1.2e.NI.b.tar.gz (1681544) | 010136cc09786401dfeaa033421dd5c3cddaaaccfd714511e34628eef051a369 | Commercial. The release notes give a free network licence password, which NetShield must enter. | Payloads of IA.pkg (`./Services/ImageAgent.service`) and IA-IconList.pkg (a dummy app that registers image extensions), copied with gnutar | `/LocalLibrary/Services/ImageAgent.service` (2842 KB), `APPDIR/IA-IconList.app` (258 KB) | installed, not tested; licensing not done | All binaries have an i386 (i486) slice and link 3.x shlibs only. It is a Services-menu service; Workspace reads services at login. NetShield_ImageAgent.pkg is NOT installed: its post_install edits `/etc/inetd.conf` and `/etc/rc.local`, sends HUP to inetd, kills processes with `kill -9` and starts a licence daemon (issd6). Without it the service is probably not licensed. |
| SuperDraw 4.0 (Impact Software) | Drawing program | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/graphic/SuperDraw.4.0.NIHS.b.tar.gz (8353690) | 229d87c8d5a63b70ab60fef84e6afb4186e96b0e57a40cfd9315f4c957cf29d2 | Commercial, licence key per host (README). A host-free key costs money (SuperDrawLicense.README); not downloaded. | Package payload (normal tar, `./SuperDraw.app`) copied with gnutar into APPDIR | `APPDIR/SuperDraw.app` (13802 KB) | installed, not tested | Quad-fat binary with an i486 slice, 3.x shlibs. The app holds an XNet licence server (`installLicenseServer`, issd6, locald6). The script does not run it, because it edits `/etc/rc.local` and `/etc/inetd.conf`. Without a key it probably runs as a demo or refuses (not checked). |
| DotFiles 2.0 (SmartSoft) | Shows hidden files (Services menu) | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/tools/DotFiles.2.0.NIH.b.tar.gz (130495) | a81c747852b4576b5fca0b063dea73ef1ef89090d11bfeb220b705927c8a60df | Free to use and give away, not to sell (README) | gnutar into APPDIR | `APPDIR/DotFiles.app` (158 KB) | installed, not tested | i386 slice, 3.x shlibs. The README says it works through a Services-menu command, so the service appears after a new login. |
| CultureShock 1.1 | Game | https://discmaster.textfiles.com/file/33341/NEBULA.bin/Apps/Games/aa_m68k_Intel_Only/CultureShock/CultureShock.pkg/CultureShock.tar.Z (712306) | 9a79d2850636f47fa61a9a67298d4d2f76f32acc72189e3253c9c8c4e9f94641 | Freeware (candidate list); README names Intel and NeXTstep 3.0 or later | Package payload (normal tar, 108 entries under `./`) copied with gnutar into APPDIR | `APPDIR/CultureShock.app` (733 KB) | installed, not tested | i386 slice, 3.x shlibs. Only the `.tar.Z` of the Nebula package is used. |
| Calliope 4038 | Music notation editor | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/audio/Calliope.4038.NI.b.tar.gz (1860705) | e5e9809260046b60573d148b615fc9384c83007c3623e8c5d74e24fbc4eb44f3 | Free (README, University of Cambridge) | gnutar into APPDIR | `APPDIR/Calliope.app` (3675 KB) | installed, not tested; needs the Sonata font | m68k and i486 binary, 3.x shlibs. The README says it needs the fonts Sonata, Calliope and Figures-Normal. |
| Calliope fonts (from CalliopeLibrary) | Fonts (for Calliope) | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/audio/CalliopeLibrary.d.tar.gz (1752207) | f8255c8f730dd580e9927ed6a9d316ccce785307667a07519c8c5f30c4831dd1 | Calliope and Figures-Normal: from the author, empty copyright notice. Sonata: Adobe copyright, a commercial font. | Only `Calliope.font` and `Figures-Normal.font` into `/LocalLibrary/Fonts` (part of item `calliope`) | `/LocalLibrary/Fonts` (66 KB) | installed | The library also has `Sonata.font`. Its header says "Copyright (c) 1986, 1991 Adobe Systems Incorporated", and the Calliope README says to get Sonata from a vendor, so the script does not install it. The archive has no free substitute. The user must install a licensed Sonata font in `/LocalLibrary/Fonts` or `~/Library/Fonts`. The library also has examples, lessons and an FAQ (not installed). |
| IRC.app 0.5J | IRC client (NeXT GUI) | https://ftp.nice.ch/pub/next/connectivity/conferences/IRC.0.5.NIHS.bs.tar.gz (172059) | e58fcb32ad79f467838351d40c75f61ae9f1db4dc14dd19116e2490b087d36ce | GPL 2 (Norihiro Itoh, 1995; `Documentation/COPYING`) | gnutar; only `IRC/IRC.app` into APPDIR (item `irc`; the source is not installed) | `APPDIR/IRC.app` (222 KB) | connects (opt-in); installed in the user's VM 2026-12-03 | Fat binary (m68k, i386, hppa, sparc), 3.x shlibs. Plain text only (no TLS). It shows no server text: the handlers for the welcome, the MOTD and NOTICE are empty. See "IRC clients". |
| SBSoundMidi 3.38, SBMixer 1.0 (Stephen Brandon, Glasgow) | Sound driver and mixer | https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/system/SBSoundMidi.3.38.I.b.tar (184320), https://archive.org/download/ftpsites_www.nextcube.org/www.nextcube.org.tar/www.nextcube.org/pub/MustHave/NeXTSTEP/system/SBMixer.1.0.I.b.tar (397312) | SBSoundMidi 43cd91885c61389afbb7ee97b0a606d50e71b1fb718ce3d16eeae43f37e1b8fa; SBMixer e9f3022f6afec85e6f289122fd30c3bab4a81729222d8b58633ebb5883d854dc | University of Glasgow licence: personal use, no redistribution. Configure shows a licence panel; without "Accept" audio stays disabled. | not installed | none | works on DMA 5 only, equal to stock SB16 under QEMU, not installed (trial 2026-12-03 in a build VM) | i386 binaries (driver `SBSoundMidi_reloc`, `SBServer`, SBMixer app with 3.x shlibs). It replaces the stock SB16 driver and needs a reboot. No entry has an absolute path or `..`. |

## Batch 2 result (2026-12-03)

- Trial VM: build VM `trial2` (overlay on the default base, `OPENSTEP_SOUND=1`), with APPDIR=/LocalDisk/Apps,
  X11DIR=/LocalDisk and GUEST_TMP=/LocalDisk/tmp-sw.
- Works: Resound (open, play, edit, save), OmniPDF (opens and draws a PDF), TheShelf (shelf panel opens).
- Fails: Eval (services register, but evaluation gives no output).
- The new dependencies go into `/LocalLibrary` on the root disk: Omni frameworks 8257 KB, MiscKit 4762 KB,
  IconKit 492 KB, Resound modules 721 KB (about 14 MB in total).
- OmniPDF and the Omni frameworks use the NeXT Installer tar format. Only `/NextAdmin/Installer.app/installer_bigtar`
  reads it; the script uses it in the guest. All entries of both payloads start with `./` and none has `..` (checked with `installer_bigtar -tvf`).
- User's VM, 2026-12-03: the script installed resound, omnipdf and theshelf with the small-root-disk settings.
  The first run failed for MiscKit and IconKit: `mv` cannot move a folder from /LocalDisk to the root disk.
  The script now copies those frameworks with gnutar. Every library that the three apps and the shelf bundles
  link exists. Root disk free space went from 317418 KB to 303186 KB. The functional checks ran in `trial2` only.

## Batch 3 (2026-12-03): installed without a trial

- The user asked for these items without a functional trial: traveler, granulator, tree3d, rsynth, and eval
  (eval failed its trial in batch 2).
- Checks done: sha256, a list of each archive before unpack (no absolute path, no `..`, no link), an i386 slice
  (`lipo -info`, `file`), and in the user's VM: each binary is in place, has an i386 slice, every linked library
  exists, and each `/LocalApps` link resolves.
- Install: `DICTDIR=/LocalDisk/lib/dict` with the small-root-disk settings. Root disk free space went from 303186 KB
  to 302610 KB. The rsynth dictionary (9329 KB) is on /LocalDisk.
- Second part of batch 3: cedarword, launchbar, hextris, chronographer, with the same checks. They need no
  framework outside the system. Root disk free space stayed 302610 KB. /LocalDisk free: 1787472 KB.
- Third part of batch 3: omniweb (`APPDIR/OmniWeb.app`, 14846 KB), owplugins and taskmaster, with the same checks.
  After it: / 1084893 KB free (after a cleanup by the user), /LocalDisk 1759537 KB free.

## Batch 4 (2026-12-03): installed without a trial

- Items: imageagent, superdraw, dotfiles, cultureshock, calliope. Same checks as batch 3. No reboot of the user's VM.
- archive.org (nextcube.org tar) returned 503 for most requests. The downloads retried slowly and kept a file only if
  `gzip -t` or `tar t` read it to the end.
- Two licence servers are NOT set up in the user's VM (Image Agent NetShield, SuperDraw XNet). Test on 2026-12-03 in build VM `swlic`, with no key entered:
  - SuperDraw `installLicenseServer` (csh, XNet version 68): copies `issd6` to `/LocalLibrary/Licensing/bin` (mode 700), runs `kill -9` on all `issd6` and `locald6` processes, and adds `/LocalLibrary/Licensing/bin/issd6 -i` to `/etc/rc.local`. It edits `/etc/inetd.conf` only if a line has RPC program 300162/2; the base image has none. `issd6` registers RPC 300162 version 2 (TCP and UDP) with the portmapper. SuperDraw still says "This program is not yet licensed": the licence key is per Host ID and costs money. No gain.
  - NetShield_ImageAgent 1.1b (`NetShield_ImageAgent.pkg`, m68k and i486): its `post_install` rewrites `/etc/inetd.conf` (comments out 300162 lines) and sends `kill -HUP` to inetd, then runs `kill -9` on all `issd6` and `locald6` processes (this stops the SuperDraw server). It adds `<install dir>/NetShield_ImageAgent.app/issd6` to `/etc/rc.local` and starts it with nohup. Its version line does not match the SuperDraw line, so `rc.local` gets two `issd6` lines. The NetShield panel needs a password from Bacchus (the release notes have one), so the test stopped there. Image Agent still shows "Image Agent has not been properly licensed". No gain without the key.
  - No setuid files. After one reboot the VM boots clean (same boot messages as the base image), both `issd6` processes run, and SuperDraw opens and draws in demo mode.
  - Recommendation: do not install either server in the user's VM. Without a key they give nothing, and they add root daemons and `kill -9` steps.
- Calliope needs the commercial Adobe Sonata font, which the user must supply.
- SBSoundMidi and SBMixer: trial on 2026-12-03 in a build VM (`OPENSTEP_SOUND=1`, QEMU sb16 at 0x220, IRQ 5, DMA 1 and 5). Result: works on DMA 5 only, equal to stock SB16 under QEMU, not installed. The install script does not have these items, because the driver needs Configure and a licence click.
  - Install steps used: unpack `SBSoundMidi.config` into `/usr/Devices`. Run Configure as root. In Audio, remove Sound Blaster 16 and add "SBSoundMidi driver for non-PnP cards (v3.38)". Click Accept on the licence panel. Set IRQ 5 and DMA 5. Click Done and Save, then reboot.
  - DMA 1 fails: the boot log says "License found. Enabling driver.", but `sndplay` takes 5.9 s and QEMU gets no samples.
  - DMA 5 works: the boot log says "SBSoundMidi at dma channel 5 irq 5". `sndplay Basso.snd` takes 0.4 s, and the QEMU capture (8192 frames, peak 9798) is identical to the stock SB16 driver.
  - SBMixer opens and connects to the driver, and its sliders move. Master Out at minimum does not change the QEMU output, so the mixer has no measurable effect. QEMU has no MIDI device.
  - Fallback to stock SB16 (not checked with a reboot): in `/usr/Devices/System.config/Instance0.table`, replace `SBSoundMidi` with `SoundBlaster16` in "Active Drivers". Copy `SoundBlaster16.config/Default.table` to `SoundBlaster16.config/Instance0.table` (mode 644), because Configure's Remove deletes it. Then reboot. Do not rerun the `sb16` item for this: it adds SoundBlaster16 but leaves SBSoundMidi active on the same ports and IRQ.
- After it: / 1060562 KB free, /LocalDisk 1740911 KB free.

## IRC clients (2026-12-03)

### IRC.app 0.5J (item `irc`)

- The README is in Japanese (EUC). It says: written for NEXTSTEP 3.2J, tested against ircd 2.8.20. The app has a filter "only Japanese channel" in its channel panel.
- The app reads four defaults of owner `IRC`: `ServerName`, `ServerPort`, `NickName`, `RealName`. When all four exist, it connects at launch and opens the channel panel. Else it opens Preferences. Set them in Preferences, or with `dwrite IRC ServerName irc.libera.chat` (and the others) as the user.
- Test in the user's VM: defaults irc.libera.chat, port 6667, a test nick. The app connected at launch and opened its channel panel (`shots/irc-app-1.png` in the staging folder). `netstat` showed the connection ESTABLISHED for more than 29 minutes. So registration and the server PING worked. No channel was joined and no message was sent.
- The app shows no welcome text and no MOTD. Its source has empty handlers for these replies.
- The List button sends `LIST`. On a large network the reply is very long. The Open button joins the channel in the text field.
- Quit the app (Command-Q) to disconnect. It then sends `QUIT`.

### ircII 20260115 (openstep-pkg package `ircii`)

- Terminal client with TLS. The recipe is `ircii/` in openstep-pkg. Install it with `sh ./pkg install ircii`.
- Start: `irc NICK SSLIRC/irc.libera.chat:6697` (TLS with certificate and host name check). `irc -SSL ...` and `/server -SSL HOST PORT` do the same.
- Test in the user's VM as `me` (no tty, dumb mode `irc -d -q`): TLS connection, welcome and full MOTD from Libera.Chat, then `/quit`. No channel was joined and no message was sent.
- Negative tests in the build VM: a connection by IP address (wrong host name) and a connection with `SET SSL_CA_FILE` to a missing file both stopped with "certificate verify failed".

## Sound result

- Warning: XS3mod Stop/Pause is not safe. XS3mod froze in 3 of 3 runs. In the first run the guest kernel hung
  (CPU loop at CPL 0, guest agent dead, `system_reset` needed). That run had QEMU `wavcapture` active. The
  other two runs had no capture; only XS3mod froze, and `kill` ended it. Do not use XS3mod while a build runs.
  `sndplay` (also when killed during playback) did not show the problem.
- QEMU: `vm/start` now takes `OPENSTEP_SOUND=1`. It uses `-audiodev coreaudio,id=audio0 -device sb16,audiodev=audio0,iobase=0x220,irq=5,dma=1,dma16=5`. Without it, the audio device is `none`. `run-patched.sh` (user's VM) already uses CoreAudio with the same sb16 defaults.
- The driver loads at boot: "SoundBlaster16 hardware version is 4.5", "SoundBlaster16 at dma channels 1 and 5 irq 5".
- `sndplay /NextLibrary/Sounds/Basso.snd` returns 0. QEMU `wavcapture` recorded 3769 non-zero samples (peak 19596) for a 3776-sample sound. So the guest audio reaches the QEMU audio output.
- XS3mod played an XM module for about 15 s: the capture has non-zero samples (peak 12672).
- An interrupted `sndplay` (kill after 1 s) did not hang the guest.
- After XS3mod froze and was killed, `sndplay` still worked. The cause of the freeze is not known.

## X11 result

- Xnext.app starts as user `me`. Its X screen is 800x600, 24 bit.
- `~/.xinitrc` (csh) started `xclock` and `xterm`. Both drew in the Xnext window. The xterm shows the prompt `openstep>`.
- Xnext shows a shareware licence panel at each start.
- Test `.xinitrc`:

```
sleep 3
setenv DISPLAY localhost:0.0
/usr/X11R6.3/bin/xclock -geometry 160x160+40+40 &
/usr/X11R6.3/bin/xterm -geometry 80x24+220+40 &
```

## Cub'X-Window 5.0 result (2026-12-03)

Cub'X-Window 5.0 (Intuitive Systems, 1995) is a commercial X11R6 server. It needs a serial number and an activation key. The install script does not handle it.

- Media: `CUBXWINDOW.iso` from `https://fsck.technology/software/NeXT/NeXTSTEP%20Applications/Cub%27X-Window%20NeXTSTEP/` (456396800 bytes, sha256 914a54965c797c29a211bb5c35244c5b32c715e877607104c7455a7534752e44).
- Do not use the copy in `OpenStep Applications/CUBX Windows 5.0 for OpenStep/`. It is 20 KB short, and the end of `Package.cxp/package.pib` cannot be read.
- The installer `ISInstaller.app` is quad fat (i486 slice). It must run as root. Its setuid bit does not work from the CD.
- A live CD change in a running guest does not work. After a QEMU medium change, reads fail ("Bad address") or the guest shows "Insert Disk". Copy `ISInstaller.app` (400 MB) to a disk instead, for example with `scp`.
- The installer asks for the serial and the key at start. It offers a Demo mode, which installs only "Cub'X-Window Essentials" (twm only).
- A full install is 124 MB (`du`). It has the X11R6 clients, Motif 1.2 (`mwm`, in `X11R5`), XView (`olwm`, `olvwm`), `fvwm`, `fvwm2`, `tvtwm`, Bowman with Wharf, Tcl/Tk, Ghostscript, xv, xfig and Mosaic.
- Setuid root files: `mkxlink`, `X11R6/bin/xterm`, `X11R6/bin/xload`.
- The "License server" module copies `ISLicenseServer` to `/usr/lib/IS/`, starts it at once, and adds two lines to the end of `/etc/rc.local`. A reboot is not necessary. The installer backs up rc.local as `/etc/rc.local.before_cubx`.
- `scripts/postDeletion.sh` has a bug: it copies rc.local to `/etc/rc.local/before_cubx` (a slash, not a dot). Back up rc.local by hand before you delete the package.
- In the user's VM, the app is in `/LocalDisk/Apps/CubXWindow.app`, with the link `/LocalApps/CubXWindow.app`.

### Display

- The default mode is "inside NeXTSTEP". Each X top-level window is a separate WindowServer window on the Workspace desktop (rootless). X windows and OPENSTEP windows can overlap in any order.
- Other modes: "inside with X root window", "inside with one layer", and "outside" (full screen). Set the mode in Preferences, or with `dwrite CubXWindow Screen0Run Inside|InsideWithXRoot|InsideOneLayer|Outside` as the user.
- The original system `xinitrc` starts `mwm` if `/usr/X11R5/bin/mwm` exists, else `twm`. It also starts the "Login" xterm. In the user's VM, Bowman is now the default (see below).
- Bowman (`/usr/X11R6/bin/bowman`) gives NeXT-style title bars with miniaturize and close buttons, and NeXT-style miniwindows. Bowman draws `xclock` with no title (`system.bowmanrc`). Cub'X has no SHAPE extension, so Xlib prints "extension SHAPE missing" for Bowman.
- Hide and unhide of CubXWindow.app hide and show all X windows.

### X11 links and Xnext

- At each launch, `mkxlink` makes these links: `/usr/X11 -> /usr/X11R6`, `/usr/X11R5` and `/usr/X11R6` -> `/LocalApps/CubXWindow.app/X11R5` and `X11R6`, `/usr/bin/X11`, `/usr/lib/X11` and `/usr/include/X11`.
- This replaces the X11R6.3 link `/usr/X11R6 -> X11R6.3`. `/usr/X11R6.3` does not change.
- Xnext 3.03 still runs after the change. The X11R6.3 `xclock` and `xterm` drew in the Xnext window with the Cub'X links in place.
- To restore the old link: `rm /usr/X11R6 && ln -s X11R6.3 /usr/X11R6`.

### Bowman as the default window manager

How Cub'X selects its startup file:

- CubXWindow.app runs `startx -- :0 -fe_context ... -inside ...`. The app gives no client file to `startx`.
- `startx` uses `$HOME/.xinitrc` if it exists. Else it uses `/usr/X11R6/lib/X11/xinit/xinitrc`, which is the file in the app.
- The app strings show no window manager setting. The only per-user file in the strings is `~/.cubxlauncher`, the Launcher configuration.
- Xnext also reads `~/.xinitrc` (with csh). It does not read the system `xinitrc`. Thus a `~/.xinitrc` changes Xnext too, and the system `xinitrc` changes only Cub'X.

The change (2026-12-03, user's VM, as root):

```sh
X=/LocalDisk/Apps/CubXWindow.app/X11R6/lib/X11
cd $X/xinit && cp -p xinitrc xinitrc.orig
sed -e 's#^if \[ -f /usr/X11R5/bin/mwm \]; then#if [ -f /usr/X11R6/bin/bowman ]; then#' \
    -e 's#^  /usr/X11R5/bin/mwm  &#  /usr/X11R6/bin/bowman \&#' xinitrc.orig > xinitrc
cd $X/bowman && cp -p system.bowmanrc system.bowmanrc.orig
sed -e 's/^Module Wharf/# Module Wharf (off: the OPENSTEP dock covers it)/' \
    system.bowmanrc.orig > system.bowmanrc
chmod 644 $X/xinit/xinitrc $X/bowman/system.bowmanrc
```

- The `xinitrc` now starts Bowman if `/usr/X11R6/bin/bowman` exists, else `twm`. The "Login" xterm does not change.
- Wharf is off. Its geometry `63x384-1+10` puts it at the top right, under the OPENSTEP dock. Its buttons start `xclock`, `xbiff`, `xv`, `xpaint` and `netscape`. `xpaint` and `netscape` are not installed. Start Wharf by hand from the Bowman "Modules" menu.
- Test: Cub'X started `xinit`, `bowman` and the Login xterm with no manual step. Bowman drew a NeXT-style title bar on the Login xterm. After a Cub'X quit, Xnext started as before (licence panel, empty 800x600 screen, because `~/.xinitrc` does not exist).
- To undo: `cd $X/xinit && cp -p xinitrc.orig xinitrc`, and `cd $X/bowman && cp -p system.bowmanrc.orig system.bowmanrc`.
- A reinstall of Cub'X replaces both files. Do the change again after a reinstall.

### Bowman close button: Delete, not Destroy

The title-bar close button was bound to `Destroy` (`system.bowmanrc` line 32: `Mouse 0 2 A Destroy`).
`Destroy` kills the X client. Thus the close button on one GIMP dialog ended GIMP, and unsaved images were lost.

Bowman 0.93e (`Sources/contrib/bowman-0.93e` on the Cub'X CD, `bowman/functions.c`) has three functions:

- `Delete` sends WM_DELETE_WINDOW. A client without that protocol gets a bell, and its window stays open.
- `Close` sends WM_DELETE_WINDOW if the client has the protocol. Else it kills the client.
- `Destroy` kills the client.

The change (2026-12-03, user's VM, as root):

```sh
X=/LocalDisk/Apps/CubXWindow.app/X11R6/lib/X11
cd $X/bowman && cp -p system.bowmanrc system.bowmanrc.pre-delete
sed 's/^Mouse 0         2       A       Destroy $/Mouse 0         2       A       Delete /' \
    system.bowmanrc.pre-delete > system.bowmanrc
chmod 644 system.bowmanrc
```

- Only the close button changes. The "Window Ops" and "Window Ops2" menus keep both `Destroy` and `Delete`.
  Use `Destroy` in these menus to kill a client that does not close.
- Bowman reads the file at start. Quit Cub'X and start it again after a change.
- Test: the close button closed the GIMP Color Palette, and GIMP stayed. The palette opened again from the GIMP menu.
  The close button also closed a test xterm, and the Login xterm and GIMP stayed.
- The X11R6 Login xterm has WM_DELETE_WINDOW (`xprop WM_PROTOCOLS`). GIMP's Motif shells handle it too (test above).
  LinCity, Xconq and XEphem are not tested. For an app without the protocol, the close button only rings the bell.
- To undo: `cd $X/bowman && cp -p system.bowmanrc.pre-delete system.bowmanrc`, then restart Cub'X.

## Checks on the Mac

- Each archive was listed before unpacking. No entry has an absolute path or `..`.
- Symbolic links: cvs, perl and rcs have a link `X.pkg/X.tar.Z -> /tmp/##gzip_package##X.tar.Z` (the gzip_package installer trick). Emacs has two relative links inside Emacs.app. The install does not follow them.
- i386 slices (`lipo -info`, `file`): CedarWord, LaunchBar (and LBLauncher), Hextris, Chronographer, Traveler, Granulator, Tree3D, rsynth (say, mkdictdb, dlookup), Resound (i486) and its modules, OmniPDF (i486), Omni frameworks, TheShelf, MiscKit, IconKit, Eval, Xnext, X11 clients and libraries, Python, Gdbm, Perl (i486), CVS, RCS, class-dump (i486), Create (i486), OmniWeb, XS3mod, MPEGPlay, Movie (i486), Doom (i486).
- No code from the archives ran on the Mac.

## Not done

- SoundBlaster16 package: not installed, because the base system has the same driver.
- Emacs GUI: the dump crashes. A fix needs a debug of `unexec` on this system.
- Terminal Emacs, OmniWeb page load and Movie.app playback: not tested.
- Files that gnutar unpacks as root keep the archive owner (uids 100, 3013, 9274). Modes are world-readable.

## Trial method (build VM)

- `./guest` runs in a different Mach bootstrap than the desktop. `open` fails ("can't open connection to Workspace").
- A small root helper, `deskrun PID USER CMD`, copies the bootstrap port of the Workspace of `me` (same method as nxpbsync in openstep-clipsync). Then GUI apps reach the WindowServer. The source is `apps/deskrun.c`. The install script does not need it.
- Screenshots came from QEMU `screendump`.
