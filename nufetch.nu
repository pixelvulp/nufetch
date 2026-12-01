def get_local_ip [] {
  try {
    ip -4 -o addr show
    | parse -r 'inet\s+(?<ip>\d+\.\d+\.\d+\.\d+)'
    | get ip
    | where $it != '127.0.0.1'
    | first
  } catch { 'unknown' }
}

def get_shell [] {
  try {
    let ppid = (debug info).ppid
    ps | where pid == $ppid | get name.0 | path parse | get stem
  } catch { 'unknown' }
}

def main [] {
  let host = sys host
  let mem  = sys mem
  let cpu  = (sys cpu | get brand | uniq | str join ', ')

  let model = try { open /sys/class/dmi/id/product_name | str trim } catch { 'unknown' }

  let disks = sys disks
    | where mount == '/' or mount == '/home' or mount == '/nix'
    | each {|d|
        let used = ($d.total - $d.free)
        let pct  = (($used / $d.total) * 100 | math round)
        $'(ansi yellow)Disk ($d.mount)(ansi white): ($used) / ($d.total) ($pct)%'
      }

  let info = [
    $'(ansi blue)(whoami)(ansi white)@(ansi blue)($host.hostname)'
    '─────────────────────────────────────'
    $'(ansi yellow)OS(ansi white):      ($host.long_os_version)'
    $'(ansi yellow)Host(ansi white):    ($model)'
    $'(ansi yellow)Kernel(ansi white):  ($host.kernel_version)'
    $'(ansi yellow)Uptime(ansi white):  ($host.uptime)'
    $'(ansi yellow)Shell(ansi white):   (get_shell)'
    $'(ansi yellow)CPU(ansi white):     ($cpu)'
    $'(ansi yellow)Memory(ansi white):  ($mem.used) / ($mem.total)'
    $'(ansi yellow)Local IP(ansi white): (get_local_ip)'
    ...$disks
  ]

  let logo = [
    '          ▗▄▄▄       ▗▄▄▄▄    ▄▄▄▖'
    '          ▜███▙       ▜███▙  ▟███▛'
    '           ▜███▙       ▜███▙▟███▛'
    '            ▜███▙       ▜██████▛'
    '     ▟█████████████████▙ ▜████▛     ▟▙'
    '    ▟███████████████████▙ ▜███▙    ▟██▙'
    '           ▄▄▄▄▖           ▜███▙  ▟███▛'
    '          ▟███▛             ▜██▛ ▟███▛'
    '         ▟███▛               ▜▛ ▟███▛'
    '▟███████████▛                  ▟██████████▙'
    '▜██████████▛                  ▟███████████▛'
    '      ▟███▛ ▟▙               ▟███▛'
    '     ▟███▛ ▟██▙             ▟███▛'
    '    ▟███▛  ▜███▙           ▝▀▀▀▀'
    '    ▜██▛    ▜███▙ ▜██████████████████▛'
    '     ▜▛     ▟████▙ ▜████████████████▛'
  ]

  let max = ([$logo $info] | each { length } | math max)

  0..<$max | each {|i|
    let left  = (try { $logo | get $i } catch { '' })
    let right = (try { $info | get $i } catch { '' })
    $'(ansi cyan)($left | fill -w 48)(ansi reset) ($right)'
  } | str join (char nl) | print
}
