.pragma library
// These are documented defaults, never presented as observed bindings.
var defaults = [
    ["launcher","Applications","Panels","SUPER+Space"], ["settings","Settings","Panels","Unbound"],
    ["control","Quick settings","Panels","SUPER+X"], ["notifications","Notifications","Panels","SUPER+A"],
    ["clipboard","Clipboard","Panels","SUPER+V"], ["emoji","Emoji","Panels","SUPER+Period"],
    ["overview","Workspace overview","Windows","SUPER+G"], ["switcher","Window switcher","Windows","SUPER+Tab"],
    ["calendar","Calendar","Panels","SUPER+Comma"], ["diagnostics","Diagnostics","Panels","SUPER+Shift+D"],
    ["lock","Lock","Session","SUPER+L"], ["session","Session menu","Session","SUPER+Alt+C"],
    ["caffeine","Stay awake","Session","SUPER+Shift+C"], ["stealth","Stealth mode","Appearance","SUPER+B"],
    ["scanlines","Scanlines","Appearance","SUPER+Shift+O"], ["sounds","Sound mode","Appearance","SUPER+Shift+M"],
    ["wallpaper","Next wallpaper","Appearance","SUPER+Shift+W"], ["wallpaper-prev","Previous wallpaper","Appearance","SUPER+Ctrl+Shift+W"],
    ["recording start","Start recording","Capture","SUPER+Shift+R"], ["recording stop","Stop recording","Capture","SUPER+Ctrl+Shift+R"],
    ["screenshot-region","Region screenshot","Capture","Print"], ["screenshot-full","Full screenshot","Capture","SUPER+Print"],
    ["minimize","Minimize window","Windows","SUPER+N"], ["restore","Restore window","Windows","SUPER+Shift+N"],
    ["maximize","Maximize window","Windows","SUPER+Alt+Up"], ["snap left","Snap left","Windows","SUPER+Alt+Left"],
    ["snap right","Snap right","Windows","SUPER+Alt+Right"], ["snap center","Center window","Windows","SUPER+Alt+Return"]
]
function chord(row) {
    var parts=[], mask=Number(row.modmask)||0
    for (var pair of [[64,"SUPER"],[4,"Ctrl"],[8,"Alt"],[1,"Shift"]]) if (mask & pair[0]) parts.push(pair[1])
    parts.push(row.key || ("code:"+row.keycode))
    return parts.join("+")+(row.release ? " (release)" : "")+(row.submap ? " ["+row.submap+"]" : "")
}
function action(row) {
    var match=String(row.arg || "").match(/(?:owctl|owwin)\s+([^"')]+)/)
    return match ? match[1].trim().replace(/\s+/g," ") : ""
}
function build(rows, available) {
    var conflicts=[], seen={}
    for (var row of rows) {
        var key=String(row.modmask)+":"+(row.key || "code:"+row.keycode)+":"+!!row.release+":"+(row.submap || "")
        var command=row.dispatcher+" "+row.arg
        if (seen[key] && seen[key]!==command && conflicts.indexOf(chord(row))<0) conflicts.push(chord(row))
        seen[key]=command
    }
    var entries=defaults.map(d => {
        var matches=rows.filter(r => action(r)===d[0])
        return {name:d[1],category:d[2],action:d[0],binding:available ? (matches.length ? matches.map(chord).join(" · ") : "Unbound") : d[3],source:available ? "Live Hyprland" : "Documented default",conflict:matches.some(r => conflicts.indexOf(chord(r))>=0)}
    })
    // Include additional OVERWATCH actions rather than losing locally customized binds.
    for (var row of rows) {
        var name=action(row)
        if (name && !defaults.some(d => d[0]===name)) entries.push({name:name,category:"Other Overwatch actions",action:name,binding:chord(row),source:"Live Hyprland",conflict:conflicts.indexOf(chord(row))>=0})
    }
    return {entries:entries,conflicts:conflicts}
}
