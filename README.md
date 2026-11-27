# Pearl Easy Miner

A simple starter that helps you mine **Pearl (PRL)** on the [Kryptex pool](https://pool.kryptex.com/prl).

It looks at your graphics chip, picks a good mining program, and connects to the closest pool computer. This project does **not** include the mining program itself. The first time you run it, the starter can download the official file from the author's GitHub page.

When something goes wrong, Pearl Helper explains it and tells you what to do — free, no account.

---

## Please read this first: the 2% fee

**This miner gives 2% of mining time to the creator. That's about 1 minute every hour.**

That 1 minute happens in **one block**, so the miner does not stop and start over and over. The other **59 minutes**, coins go to **your** wallet.

There is nothing hidden:

- The fee is printed when the miner starts.
- The fee is printed again each time it switches to the creator's minute.
- The creator's wallet and the 2% number are written in plain text in the scripts.

Creator wallet (gets the 2% time):

`prl1p7hw6c2fqld8p0yledm0556zh40tvnfp0vvsev6helys40anz7jfs6d0xz7`

The mining program may also keep its **own** small fee. That is separate, and the starter shows it on the screen too.

You can stop anytime with **Ctrl+C**. This tool does **not** start when your computer boots, and it does **not** install itself in the background.

---

## If Windows Defender blocks it

Windows Security often stops the miner download. This is normal for crypto miners. It is not a virus in this project.

`START.bat` tries to add the exclusion for this folder automatically. Windows will ask you to click Yes. If that does not work, use the steps below.

When that happens, the window shows a red line that starts with **BLOCKED BY WINDOWS SECURITY**.

Do this:

1. Open Windows Security.
2. Click **Virus & threat protection**.
3. Click **Manage settings**.
4. Scroll down to **Exclusions**.
5. Click **Add an exclusion**, then **Folder**.
6. Pick this folder (the one that has `START.bat` in it).
7. Delete the `miners` folder inside it.
8. Double-click `START.bat` again.

Do not try the other miners until this folder is allowed. Windows Security would stop those too.

---

## Quick start in 3 steps

### On Windows

1. Open `PUT INFO HERE.txt` and paste your Pearl wallet address over `PASTE-YOUR-ADDRESS-HERE`. (A wallet address is like your account number for coins. It starts with `prl1`.)
2. Double-click `START.bat`.
3. Leave the window open. The first time, it may download a miner and pick the closest pool. When you see the word `accepted`, you are mining.

### On Linux

1. Open `PUT INFO HERE.txt` and paste your Pearl wallet address over `PASTE-YOUR-ADDRESS-HERE`. (A wallet address is like your account number for coins. It starts with `prl1`.)
2. In this folder, run: `chmod +x mine-pearl.sh && ./mine-pearl.sh`
3. Leave the terminal open. The first time, it may download a miner and pick the closest pool. When you see the word `accepted`, you are mining.

That's it. You can leave `POOL=auto` and `MINER=auto` in `PUT INFO HERE.txt`.

---

## What these words mean

- **Wallet address** — like your account number for coins. On Pearl, it starts with `prl1`. You get one in the official Pearl Wallet.
- **Pool** — a shared computer that collects mining work from many people and pays out the coins. This starter uses Kryptex, and it tries to pick the region closest to you.
- **GPU** — the graphics chip in your computer. That is the part that does the mining.

---

## What you need

- A **GPU** that can mine Pearl:
  - Nvidia **RTX 2000-series or newer** (RTX 3000-series and newer work best)
  - or AMD **RX 6600–6950** (newer AMD Cards may work with KRig too)
- A **Pearl wallet address** that starts with `prl1`  
  Make one in the [official Pearl Wallet](https://pool.kryptex.com/articles/how-to-mine-pearl-en).
- Windows 10/11, or Linux.
- An internet connection.

---

## How this starter picks a miner

It first looks at your GPU:

- On **Windows**, it uses `nvidia-smi` if it is installed, and also asks Windows for the list of graphics chips (`Win32_VideoController`).
- On **Linux**, it uses `nvidia-smi` if it is installed, and also `lspci`.

Then it chooses a program:

1. **Any Nvidia GPU** → **ForgeMiner** (version 2.1.2). AMD graphics built into the processor (names like `AMD Radeon(TM) Graphics`, `Radeon Vega`, or `Radeon 780M` / `680M`, with no `RX`, `Radeon Pro`, or `Instinct`) do not change this. Kryptex lists ForgeMiner for strong Nvidia Pearl speed, and it keeps a **1%** miner fee. PeakMiner and SRBMiner keep **2%**. I could not find a fair official test that showed those two were more than 1% faster at normal settings, so the lower fee is the efficient default. If ForgeMiner cannot start, it tries PeakMiner, then SRBMiner-MULTI.
2. **A separate AMD card and no Nvidia** → **KRig** (version 1.8.2). This means a name with `RX`, `Radeon Pro`, or `Instinct`. KRig is the Kryptex pool's own miner, tuned for AMD, and it keeps **0%** for itself on Kryptex. If KRig cannot start, it uses SRBMiner-MULTI (**2%** fee).
3. **Can't tell** → **SRBMiner-MULTI** (version 3.9.1), which works on Nvidia and AMD, with a **2%** miner fee.

You can choose one yourself in `PUT INFO HERE.txt` by setting `MINER=` to `forge`, `peak`, `krig`, or `srb`.

The starter only downloads the miner it needs, from the official GitHub release, and checks a checksum so the file was not damaged.

Kryptex says some of these miners can use **gzip compression** (a way to send less data to the pool). The official docs do not show an extra switch for that, so the miner turns it on itself if it can. SRBMiner is started with `--disable-cpu`, so your regular processor is not used for mining.

---

## Setup, a little more slowly

1. **Get a wallet address.** Open the official Pearl Wallet and copy the long `prl1...` text. You can share this address to get paid, but never share any recovery words or passwords.
2. **Edit `PUT INFO HERE.txt`.** Put your address after `WALLET=`. You can also change:
   - `WORKER` — a short name for this computer, like `home-pc` (letters and numbers only, no spaces)
   - `POOL` — leave it on `auto` to pick the closest region, or type a pool yourself
   - `MINER` — leave it on `auto`, or pick one of the names above
3. **Start the miner.**
   - Windows: double-click `START.bat`
   - Linux: run `./mine-pearl.sh`
4. **Watch the window.** You should see `accepted` after a short time. You can also check your address on the [Kryptex Pearl pool page](https://pool.kryptex.com/prl).

To stop, press **Ctrl+C**, or just close the window.

---

## Optional tip: a safe power limit

This is optional. You can skip it and still mine just fine.

A **power limit** is a cap on how much electricity the GPU may use. Many cards can mine almost as fast while using less power if you set a slightly lower cap. That can mean less heat, less noise, and a lower power bill.

This starter will **not** change your power limit or your clocks for you.

If you want to try it:

- On **Nvidia**, you can use the Nvidia App, or a command like `nvidia-smi -pl 200` (the number is watts). A common first try is about 70–80% of the card's full power. Then watch the speed. If it only dropped a little, you are probably in a good spot.
- On **AMD**, use your usual AMD software to set a power cap, if it has one.

Do **not** change core or memory clocks unless you know how. That is more risky than a simple power cap. If the card crashes, gets too hot, or looks wrong, take the limit off and go back to normal.

---

## Antivirus note

Mining programs often look scary to antivirus software. That is normal, even when the program is real.

If the download or the miner is blocked:

- Pause antivirus while you download, **or**
- Add **this folder** (or the `miners` folder inside it) to your exclusions.

Only use the official download this script already points to. Do not replace it with a file from a random website.

---

## How the 2% creator fee works

Every hour, the starter:

1. Mines to **your** wallet for **3528 seconds** (59 minutes).
2. Stops the miner once, then mines to the **creator's** wallet for **72 seconds** (about 1 minute).
3. Repeats.

72 seconds is 2% of 3600 seconds (one hour). We do this as **one block per hour** so the miner only reconnects a couple of times an hour, not many times. Reconnecting can waste a little work, so fewer reconnects is better.

The miner program's own fee (0%, 1%, or 2%, depending on which one you run) is separate.

---

## Helpful links

- How to mine Pearl (official Kryptex guide): https://pool.kryptex.com/articles/how-to-mine-pearl-en
- Pearl pool page: https://pool.kryptex.com/prl
- ForgeMiner: https://github.com/0xHashRaptor/ForgeMiner/releases
- PeakMiner: https://github.com/peakminer/peakminer/releases
- KRig: https://github.com/kryptex/krig-miner/releases
- SRBMiner-MULTI: https://github.com/doktor83/SRBMiner-Multi/releases

---

## License

This starter is released under the [MIT License](LICENSE). The miner programs have their own licenses and terms, which belong to their authors.
