def get_local_ip [] {
  try {
    ip -4 -o addr show
    | parse -r 'inet\s+(?<ip>\d+\.\d+\.\d+\.\d+)'
    | get ip
    | where $it != "127.0.0.1"
    | first
  } catch { "unknown" }
}

def get_shell [] {
  try {
    let ppid = (debug info).ppid
    ps | where pid == $ppid | get name.0 | path parse | get stem
  } catch { "unknown" }
}

def get_distro [] {
  # First try the classic ID field
  let id = try {
    open /etc/os-release
    | lines
    | where $it starts-with "ID="
    | first
    | str replace "ID=" ""
    | str trim --char '"'
    | str lowercase
  } catch { "" }

  # Also check ID_LIKE (common on derivatives)
  let id_like = try {
    open /etc/os-release
    | lines
    | where $it starts-with "ID_LIKE="
    | first
    | str replace "ID_LIKE=" ""
    | str trim --char '"'
    | str lowercase
  } catch { "" }

  # Strong NixOS signals
  let is_nixos = (
    ($id == "nixos")
    or ($id_like | str contains "nixos")
    or ($id == "abora")                          # your distro
    or (("/run/current-system" | path exists))
    or (("/nix/var/nix/profiles/system" | path exists))
  )

  if $is_nixos {
    "nixos"
  } else if ($id | is-not-empty) {
    $id
  } else {
    try { (sys host).name | str lowercase } catch { "linux" }
  }
}

def get_packages [] {
  # Fast-ish Nix package count (generation path)
  try {
    let gens = (ls /nix/var/nix/profiles/system-*-link | length)
    $"nix ($gens) gens"
  } catch {
    try {
      # fallback: count top-level packages (slower)
      (nix-store -q --requisites /run/current-system 2>/dev/null | lines | length | into string) + " pkgs"
    } catch { "unknown" }
  }
}

# Logos as lists of lines
let logos = {
  nixos: [
    "          ▗▄▄▄       ▗▄▄▄▄    ▄▄▄▖"
    "          ▜███▙       ▜███▙  ▟███▛"
    "           ▜███▙       ▜███▙▟███▛"
    "            ▜███▙       ▜██████▛"
    "     ▟█████████████████▙ ▜████▛     ▟▙"
    "    ▟███████████████████▙ ▜███▙    ▟██▙"
    "           ▄▄▄▄▖           ▜███▙  ▟███▛"
    "          ▟███▛             ▜██▛ ▟███▛"
    "         ▟███▛               ▜▛ ▟███▛"
    "▟███████████▛                  ▟██████████▙"
    "▜██████████▛                  ▟███████████▛"
    "      ▟███▛ ▟▙               ▟███▛"
    "     ▟███▛ ▟██▙             ▟███▛"
    "    ▟███▛  ▜███▙           ▝▀▀▀▀"
    "    ▜██▛    ▜███▙ ▜██████████████████▛"
    "     ▜▛     ▟████▙ ▜████████████████▛"
  ]

  arch: [
    "                   -`"
    "                  .o+`"
    "                 `ooo/"
    "                `+oooo:"
    "               `+oooooo:"
    "               -+oooooo+:"
    "             `/:-:++oooo+:"
    "            `/++++/+++++++:"
    "           `/++++++++++++++:"
    "          `/+++ooooooooooooo/`"
    "         ./ooosssso++osssssso+`"
    "        .oossssso-````/ossssss+`"
    "       -osssssso.      :ssssssso."
    "      :osssssss/        osssso+++."
    "     /ossssssss/        +ssssooo/-"
    "   `/ossssso+/:-        -:/+osssso+-"
    "  `+sso+:-`                 `.-/+oso:"
    " `++:.                           `-/+/"
    " .`                                 `/"
  ]

  ubuntu: [
    "            .-/+oossssoo+/-."
    "        `:+ssssssssssssssssss+:`"
    "      -+ssssssssssssssssssyyssss+-"
    "    .ossssssssssssssssssydNMMMNyyssso."
    "   /sssssssssssydNMMMNdssdMMMMMNNdysso/"
    "  +ssssssssssydNMMMNhyyyyyyhmNMMMNmhsso+"
    " /sssssssssydNMMMdyyyhhhyyydmMMMMNNdysso/"
    "+ssssssssydNMMNdhsyhhhhhhhhyhNMMMNmhsso+"
    "ossssssydNMMNdhsyhhhhhhhhhhhhmNMMNdysso"
    "ssssssydNMMNdhyhhhhhhhhhhhhhhmNMMNdssso"
    "ssssssydNMMNdhyhhhhhhhhhhhhhhmNMMNdssso"
    "ossssssydNMMNdhsyhhhhhhhhhhhhmNMMNdysso"
    "+ssssssssydNMMNdhsyhhhhhhhhyhNMMMNmhsso+"
    " /sssssssssydNMMMdyyyhhhyyydmMMMMNNdysso/"
    "  +ssssssssssydNMMMNhyyyyyyhmNMMMNmhsso+"
    "   /sssssssssssydNMMMNdssdMMMMMNNdysso/"
    "    .ossssssssssssssssssydNMMMNyyssso."
    "      -+ssssssssssssssssssyyssss+-"
    "        `:+ssssssssssssssssss+:`"
    "            .-/+oossssoo+/-."
  ]

  fedora: [
    "          /:-------------:\\"
    "       :-------------------::"
    "     :-----------/shhOHbmp---:\\"
    "   /-----------omMMMNNNMMD  ---:\\"
    "  :-----------sMMMMNMNMP.    ---:\\"
    " :-----------:MMMdP-------    ---\\"
    ",------------:MMMd--------    ---:\\"
    ":------------:MMMd-------    .---:\\"
    "\\:------------:MMMd------    .---:/"
    " \\:------------:hMMMy---     .----:"
    "  \\:------------:/dMMMh/     ---:/"
    "   \\:------------:oNMMMd/   .--:/"
    "    \\:------------sMMMMMMd+:.--:"
    "     \\:----------:hMMMMMMMMmh+-"
    "      \\:---------:MMMMMMMMMMM:"
    "       \\:--------/MMMMMMMMMM:"
    "        \\:------/MMMMMMMMM:"
    "         \\:----/hMMMMMMMM:"
    "          \\:--/dMMMMMMMd:"
    "           \\:/dMMMMMMd/"
    "            \\dMMMMMd/"
  ]

  debian: [
    "       _,met$$$$$gg."
    "    ,g$$$$$$$$$$$$$$$P."
    "  ,g$$P\"     \"\"\"Y$$.\"."
    " ,$$P'              `$$$."
    "',$$P       ,ggs.     `$$b:"
    "`d$$'     ,$P\"'   .    $$$"
    " $$P      d$'     ,    $$P"
    " $$:      $$.   -    ,d$$'"
    " $$;      Y$b._   _,d$P'"
    " Y$$.    `.`\"Y$$$$P\"'"
    " `$$b      \"-.__"
    "  `Y$$"
    "   `Y$$."
    "     `$$b."
    "       `Y$$b."
    "          `\"Y$b._"
    "              `\"\"\"\""
  ]

  void: [
    "                __.;=====;.__"
    "            _.=+==++=++=+=+===;."
    "             -=+++=+===+=+=+++++=_"
    "        .     -=:``     `--==+=++==."
    "       _vi,    `            --+=++++:"
    "      .uvnvi.       _._       -==+==+."
    "     .vvnvnI`    .;==|;==;.     :|=||=|."
    "+QnndddP`  .j=_='`           `?=.`nvnnnnn."
    " `$$P'  .=~`                `~=_` `yYYYYYYp"
    "  `    -                    .     `"
  ]

  alpine: [
    "       .hddddddddddddddddddddddh."
    "      :dddddddddddddddddddddddddd:"
    "     /dddddddddddddddddddddddddddd\\"
    "    +dddddddddddddddddddddddddddddd+"
    "  `sdddddddddddddddddddddddddddddddds`"
    " `ydddddddddddd++hdddddddddddddddddddy`"
    ".hdddddddddddh`  `+dddddddddddddddddddh."
    ":dddddddddddd:    `sddddddddddddddddddd:"
    "sdddddddddddd-      `yddddddddddddddddds"
    "ydddddddddddd.        `sdddddddddddddddy"
    "ydddddddddddd.          `ydddddddddddddy"
    "sdddddddddddd-            `sddddddddddds"
    ":dddddddddddd:              `yddddddddd:"
    ".hdddddddddddh`               `+hdddddh."
    " `ydddddddddddd++hdddddddddddddddddddy`"
    "  `sdddddddddddddddddddddddddddddddds`"
    "    +dddddddddddddddddddddddddddddd+"
    "     /dddddddddddddddddddddddddddd\\"
    "      :dddddddddddddddddddddddddd:"
    "       .hddddddddddddddddddddddh."
  ]

  gentoo: [
    "         -/oyddmdhs+:."
    "     -o   dNNmhs+:`"
    "    -mMs   `:::-`"
    "   `NMN.      `o."
    "    `NNs.     +m`"
    "     `dMd:    .No"
    "      `mMs:    yN."
    "       `hMd:   +Ms"
    "        `hMN:  .mM`"
    "         `sMN:  dM`"
    "          `oMN: yN`"
    "           `oMN:yN`"
    "            `sMNdN`"
    "             `hMMM`"
    "              `dMM`"
    "               `NM`"
    "                `N`"
  ]

  linux: [
    "        #####"
    "       #######"
    "       ##O#O##"
    "       #VVVVV#"
    "     ##  VVV  ##"
    "    ##   VVV   ##"
    "   ##    VVV    ##"
    "  ##     VVV     ##"
    " ##      VVV      ##"
    "##       VVV       ##"
    "######## VVV ########"
    " #######  V  #######"
    "  #####       #####"
  ]
}

def get_logo [distro: string] {
  let key = match $distro {
    "nixos" | "nix" | "abora" => "nixos"
    "arch" | "archlinux" | "endeavouros" | "manjaro" | "artix" => "arch"
    "ubuntu" | "pop" | "pop_os" | "linuxmint" | "elementary" => "ubuntu"
    "fedora" | "rhel" | "centos" | "rocky" | "almalinux" => "fedora"
    "debian" | "raspbian" | "kali" => "debian"
    "void" => "void"
    "alpine" => "alpine"
    "gentoo" => "gentoo"
    _ => "linux"
  }
  $logos | get $key
}

def main [
  --logo (-l): string = ""   # force a specific logo (nixos, arch, ubuntu, ...)
] {
  let host = sys host
  let mem  = sys mem
  let cpu  = (sys cpu | get brand | uniq | str join ", ")
  let distro = if ($logo | is-empty) {
    get_distro
  } else {
    $logo | str lowercase
  }

  let model = try { open /sys/class/dmi/id/product_name | str trim } catch { "unknown" }

  let disks = sys disks
    | where mount == "/" or mount == "/home" or mount == "/nix" or mount == "/boot"
    | each {|d|
        let used = ($d.total - $d.free)
        let pct  = (($used / $d.total) * 100 | math round)
        $"(ansi yellow)Disk ($d.mount)(ansi white): ($used) / ($d.total) ($pct)%"
      }

  let info = [
    $"(ansi blue)(whoami)(ansi white)@(ansi blue)($host.hostname)"
    "─────────────────────────────────────"
    $"(ansi yellow)OS(ansi white):      ($host.long_os_version)"
    $"(ansi yellow)Host(ansi white):    ($model)"
    $"(ansi yellow)Kernel(ansi white):  ($host.kernel_version)"
    $"(ansi yellow)Uptime(ansi white):  ($host.uptime)"
    $"(ansi yellow)Shell(ansi white):   (get_shell)"
    $"(ansi yellow)Packages(ansi white):(get_packages)"
    $"(ansi yellow)CPU(ansi white):     ($cpu)"
    $"(ansi yellow)Memory(ansi white):  ($mem.used) / ($mem.total)"
    $"(ansi yellow)Local IP(ansi white):(get_local_ip)"
    ...$disks
  ]

  let logo_lines = get_logo $distro
  let color = match $distro {
    "nixos" | "nix" | "abora" => (ansi cyan)
    "arch" | "archlinux" | "endeavouros" | "manjaro" | "artix" => (ansi blue)
    "ubuntu" | "pop" | "pop_os" | "linuxmint" => (ansi red)
    "fedora" => (ansi blue)
    "debian" => (ansi red)
    "void" => (ansi green)
    "alpine" => (ansi blue)
    "gentoo" => (ansi magenta)
    _ => (ansi white)
  }

  let max = ([$logo_lines $info] | each { length } | math max)

  0..<$max | each {|i|
    let left  = (try { $logo_lines | get $i } catch { "" })
    let right = (try { $info | get $i } catch { "" })
    $"($color)($left | fill -w 48)(ansi reset) ($right)"
  } | str join (char nl) | print
}
