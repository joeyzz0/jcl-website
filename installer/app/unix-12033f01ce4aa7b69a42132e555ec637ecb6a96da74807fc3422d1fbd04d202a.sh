#!/bin/bash
# The Mac and Linux installer. It does what update.ps1 and get.ps1 do on Windows, with the same list: only listed files change, everything is checked before anything is touched, old files are kept, settings and keybinds are never touched.
# Works with the old bash 3.2 that Macs have.
L="$1"; [ -f "$L" ] || exit 1; C="${HOME:?}/.cobblemon-league-installer/downloads"; T="$(printf '\t')"; mac=0; [ "$(uname)" = Darwin ] && mac=1; [ -n "$JCL_TEST_OS" ] && { mac=0; [ "$JCL_TEST_OS" = mac ] && mac=1; }
sha() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -c1-64; }
size() { wc -c < "$1" | tr -d ' '; }
get() { awk -F'\t' -v k="$1" '$1==k{print $2; exit}' "$L"; }
V="$(get version)"; CORE="$(get core)"; [ -n "$V" ] && [ -n "$CORE" ] || exit 1
pc=16; if [ $mac = 1 ]; then b="$(sysctl -n hw.memsize 2>/dev/null)"; [ -n "$b" ] && pc=$((b/1073741824)); elif [ -r /proc/meminfo ]; then b="$(awk '/^MemTotal/{print $2}' /proc/meminfo)"; [ -n "$b" ] && pc=$(((b+524288)/1048576)); fi
RAM=8192; [ "$pc" -le 17 ] && RAM=6144; [ "$pc" -le 9 ] && RAM=5120          # how much the game may have depends on what this computer has
say() { printf '  %s\n' "$*"; }
gui() { [ -z "$JCL_TEXT" ] && { [ $mac = 1 ] && command -v osascript >/dev/null 2>&1 || { [ $mac = 0 ] && [ -n "$DISPLAY$WAYLAND_DISPLAY" ] && command -v zenity >/dev/null 2>&1; }; }; }
note() { echo; printf '%s\n' "$1" | sed 's/^/  /'; if gui; then if [ $mac = 1 ]; then osascript -e 'on run a' -e 'display dialog (item 1 of a) with title "Cobblemon League Installer" buttons {"OK"} default button 1' -e 'end run' "$1" >/dev/null 2>&1; else zenity --info --no-markup --width=460 --title="Cobblemon League Installer" --text="$1" 2>/dev/null; fi; fi; }
bye() { note "$1"; echo; [ -t 0 ] && read -r -p "  You can close this window. " _; exit "${2:-0}"; }
# choose "question" line line...   prints the number of the line, or nothing
choose() {
  local q="$1" i=1 a x; shift
  if gui; then
    if [ $mac = 1 ]; then a="$(osascript -e 'on run a' -e 'set q to item 1 of a' -e 'set l to rest of a' -e 'set r to choose from list l with title "Cobblemon League Installer" with prompt q default items {item 1 of l}' -e 'if r is false then return ""' -e 'return item 1 of r' -e 'end run' "$q" "$@" 2>/dev/null)"
    else a="$(zenity --list --width=640 --height=380 --title="Cobblemon League Installer" --text="$q" --column="Pick one" -- "$@" 2>/dev/null)"; fi
    for x in "$@"; do [ "$x" = "$a" ] && { echo $i; return; }; i=$((i+1)); done; return
  fi
  { echo; say "$q"; for x in "$@"; do say "  $i. $x"; i=$((i+1)); done; echo; } >&2; read -r -p "  Type a number: " a; case "$a" in ''|*[!0-9]*) ;; *) [ "$a" -ge 1 ] && [ "$a" -lt "$i" ] && echo "$a";; esac
}
# fetch url size sha256 target: goes on where it stopped, and keeps only exactly the right file
fetch() {
  local n=0 b; case "$1" in https://github.com/joeyzz0/jcl-website/releases/download/*|https://cdn.modrinth.com/*|https://edge.forgecdn.net/*|https://mediafilez.forgecdn.net/*) ;; *) WHY="An address in the list isn't one I know."; return 1;; esac
  [ -f "$4" ] && [ "$(size "$4")" = "$2" ] && [ "$(sha "$4")" = "$3" ] && return 0; mkdir -p "$(dirname "$4")"
  while :; do
    [ -f "$4.part" ] && [ "$(size "$4.part")" -ge "$2" ] && break
    curl -fL --connect-timeout 20 --speed-limit 1 --speed-time 30 -# -C - "$1" -o "$4.part"; b=$?
    [ $b = 0 ] && [ "$(size "$4.part")" -ge "$2" ] && break
    [ $b = 33 ] && rm -f "${4:?}.part"; [ $b = 22 ] && { WHY="$(basename "$4") isn't on the website yet. Try again later, or ask on our Discord."; return 1; }; [ $b = 23 ] && { WHY="The drive is full, or I can't write there."; return 1; }
    n=$((n+1)); [ $n -ge 5 ] && { WHY="The download keeps stopping. Check your internet connection and try again. It goes on where it stopped."; return 1; }; say "The connection dropped. Trying again..."; sleep $((n*2))
  done
  if [ "$(sha "$4.part")" != "$3" ]; then rm -f "${4:?}.part"; WHY="The download came out damaged, so I threw it away. Try again."; return 1; fi; mv -f "$4.part" "$4"
}
# what a settings file says, without blank lines and # comments, so a file the game only rewrote isn't taken for a change
says() { tr -d '\r' < "$1" | LC_ALL=C sed "1s/^$(printf '\357\273\277')//;s/^[[:space:]]*//;s/[[:space:]]*\$//" | grep -a -v '^$' | grep -a -v '^#' | awk 'NR>1{printf "\n"}{printf "%s",$0}' > "$C/.says"; sha "$C/.says"; }
packs() {          # launcher<tab>folder of every pack on this computer
  local r d s x who; { if [ $mac = 1 ]; then printf '%s\n' "CurseForge$T$HOME/Documents/curseforge/minecraft/Instances" "Modrinth App$T$HOME/Library/Application Support/ModrinthApp/profiles" "Modrinth App$T$HOME/Library/Application Support/com.modrinth.theseus/profiles" "Prism Launcher$T$HOME/Library/Application Support/PrismLauncher/instances"
  else printf '%s\n' "CurseForge$T$HOME/Documents/curseforge/minecraft/Instances" "CurseForge$T$HOME/curseforge/minecraft/Instances" "Modrinth App$T$HOME/.local/share/ModrinthApp/profiles" "Modrinth App$T$HOME/.local/share/com.modrinth.theseus/profiles" "Modrinth App$T$HOME/.var/app/com.modrinth.ModrinthApp/data/ModrinthApp/profiles" "Prism Launcher$T$HOME/.local/share/PrismLauncher/instances" "Prism Launcher$T$HOME/.var/app/org.prismlauncher.PrismLauncher/data/PrismLauncher/instances"; fi; } |
  while IFS="$T" read -r who r; do [ -d "$r" ] || continue; for d in "$r"/*/; do for s in "" minecraft .minecraft; do x="$d$s"; ls "$x"/mods/jcl_core-*.jar >/dev/null 2>&1 && printf '%s\t%s\n' "$who" "${x%/}"; done; done; done
}
# need folder: writes what has to change to .need and .gone
need() {
  local k h z o u p q w; mkdir -p "$C"; : > "$C/.need"; : > "$C/.gone"
  while IFS="$T" read -r k h z o u p; do case "$k" in
    file) q="$1/$p"; if [ -f "$q" ]; then [ "$(size "$q")" = "$z" ] && [ "$(sha "$q")" = "$h" ] && continue; if [ "$o" = 1 ]; then w="$(says "$q")"; awk -F'\t' -v p="$p" -v w="$w" '$1=="was"&&$2==w&&$3==p{f=1}END{exit !f}' "$L" || continue; fi; fi; printf '%s\t%s\t%s\t%s\n' "$h" "$z" "$u" "$p" >> "$C/.need";;          # a setting the player changed stays theirs
    remove) [ -e "$1/$h" ] && printf '%s\n' "$h" >> "$C/.gone";;
  esac; done < "$L"
}
version_of() { local j v; for j in "$1"/mods/jcl_core-*.jar; do v="$(awk -F'\t' -v s="$(sha "$j")" '$1=="core_was"&&$2==s{print $3; exit}' "$L")"; [ -n "$v" ] && { echo "$v"; return; }; done; }
state() { local v; v="$(version_of "$1")"; [ -z "$v" ] && { echo "other"; return; }; [ "$v" != "$V" ] && { echo "old $v"; return; }; need "$1"; if [ -s "$C/.need" ] || [ -s "$C/.gone" ]; then echo "old $v"; else echo "new"; fi; }
old() { if [ -e "$P/$1" ]; then mkdir -p "$(dirname "$B/$1")" && mv "$P/$1" "$B/$1" || return 1; printf 'back\t%s\n' "$1" >> "$C/.undo"; else printf 'none\t%s\n' "$1" >> "$C/.undo"; fi; }
undo() { local r p; while IFS="$T" read -r r p; do if [ "$r" = back ]; then mv -f "$B/$p" "$P/$p"; elif [ -f "$P/$p" ]; then rm -f "${P:?}/${p:?}"; fi; done < "$C/.undo"; [ -d "$B" ] && find "$B" -depth -type d -empty -exec rmdir {} \; 2>/dev/null; bye "Something went wrong while copying. Everything is back the way it was." 3; }
update() {
  local k=2 h z u p; P="${1:?}"; if command -v lsof >/dev/null 2>&1 && lsof "$P"/mods/jcl_core-*.jar >/dev/null 2>&1; then bye "Minecraft is still open. Close the game, then open this again. Nothing was changed." 3; fi
  say "Checking your files..."; need "$P"; if [ ! -s "$C/.need" ] && [ ! -s "$C/.gone" ]; then bye "You have $V, the newest version."; fi
  while IFS="$T" read -r h z u p; do say "Downloading $(basename "$p") ($((z/1048576+1)) MB)"; fetch "$u" "$z" "$h" "$C/$(printf %s "$h" | cut -c1-12)-$(basename "$p")" || bye "$WHY Nothing was changed." 3; done < "$C/.need"
  B="$P/JCL backup before $V"; while [ -e "$B" ]; do B="$P/JCL backup before $V ($k)"; k=$((k+1)); done; : > "$C/.undo"
  while IFS= read -r p; do old "$p" || undo; say "Removed $(basename "$p")"; done < "$C/.gone"
  if grep -q "$T$CORE\$" "$C/.need"; then for p in "$P"/mods/jcl_core-*.jar; do p="mods/$(basename "$p")"; [ "$p" = "$CORE" ] || [ ! -e "$P/$p" ] || old "$p" || undo; done; fi
  while IFS="$T" read -r h z u p; do old "$p" || undo; mkdir -p "$(dirname "$P/$p")"; cp "$C/$(printf %s "$h" | cut -c1-12)-$(basename "$p")" "$P/$p" && [ "$(sha "$P/$p")" = "$h" ] || undo; say "Updated $(basename "$p")"; done < "$C/.need"
  rm -rf "${HOME:?}/.cobblemon-league-installer/downloads"; bye "Done! You're on $V now. Start the pack like you always do.

Your settings and keybinds are the way you left them. The old files are in \"$(basename "$B")\", in the pack's folder. You can delete it once everything works."
}
install() {          # launcher
  local kind=mrpack f u z h n e; [ "$1" = CurseForge ] && kind=zip; IFS="$T" read -r e u h z n <<EOF
$(awk -F'\t' -v k="$kind" '$1==k' "$L")
EOF
  f="$HOME/Downloads/$n"; say "Downloading the pack ($((z/1048576)) MB)"; fetch "$u" "$z" "$h" "$f" || bye "$WHY" 3
  case "$1" in
    CurseForge) note "The pack is in your Downloads folder: $n

1. In CurseForge, click Import, then Choose .zip file, and pick the file.
2. Tick the box, then press All Files. Don't press the orange button: it leaves out files the pack needs.
3. Give the game $RAM MB of memory: Settings, Minecraft, Java Settings."; [ -z "$JCL_TEST_OS" ] && [ $mac = 1 ] && open -a CurseForge 2>/dev/null;;
    "Modrinth App") note "The pack is in your Downloads folder: $n

1. The Modrinth App opens and starts adding it. If it doesn't, press + in the app and pick the file.
2. If it warns you, press Install anyway.
3. Give the game $RAM MB of memory: the pack's settings, Java and memory, Customize."; if [ -n "$JCL_TEST_OS" ]; then :; elif [ $mac = 1 ]; then open -a "Modrinth App" "$f" 2>/dev/null; else xdg-open "$f" >/dev/null 2>&1 & fi;;
    *) note "The pack is in your Downloads folder: $n

1. Prism opens with the file picked. Press OK. If it doesn't open, choose Add Instance, then Import.
2. Prism asks if you trust the pack: tick the box, then press OK.
3. Give the game $RAM MB of memory: right-click the pack, Edit, Settings, Java."; if [ -n "$JCL_TEST_OS" ]; then :; elif [ $mac = 1 ]; then open -a "Prism Launcher" --args --import "$f" 2>/dev/null || open -a PrismLauncher --args --import "$f" 2>/dev/null; elif command -v prismlauncher >/dev/null 2>&1; then prismlauncher --import "$f" >/dev/null 2>&1 & elif command -v flatpak >/dev/null 2>&1; then flatpak run --file-forwarding org.prismlauncher.PrismLauncher --import @@ "$f" @@ >/dev/null 2>&1 & fi;;
  esac; bye "That's all from here. Open this again whenever you want to look for an update."
}
echo; say "Version $V"; say "Checking your launchers for the pack..."; mkdir -p "$C"; names=(); acts=(); wheres=(); has=""
while IFS="$T" read -r who p; do [ -n "$p" ] || continue; n="$(basename "$p")"; case "$n" in minecraft|.minecraft) n="$(basename "$(dirname "$p")")";; esac; s="$(state "$p")"
  case "$s" in new) names+=("$who: $n (up to date)"); acts+=(none);; old*) names+=("$who: $n (version ${s#old }, update to $V)"); acts+=(update);; *) names+=("$who: $n (a version I don't know, so I can't update it)"); acts+=(none);; esac; wheres+=("$p"); [ "$s" = other ] || has="$has|$who|"
done <<EOF
$(packs)
EOF
for w in "CurseForge" "Modrinth App" "Prism Launcher"; do case "$has" in *"|$w|"*) ;; *) names+=("Install the pack for: $w"); acts+=(install); wheres+=("$w");; esac; done
i="$(choose "Pick where to install or update the pack." "${names[@]}")"; [ -z "$i" ] && bye "Nothing was changed."; i=$((i-1))
case "${acts[$i]}" in update) update "${wheres[$i]}";; install) install "${wheres[$i]}";; *) bye "There's nothing to do for that one.";; esac
