.pragma library
var pages = ["Appearance","Panels","Launcher","Workspaces","Motion and accessibility","Displays","Shortcuts","Audio","Network","Bluetooth","Notifications","Power and session","Diagnostics"]
var entries = [
    {id:"atmosphere",page:"Appearance",name:"Classic Combine and atmosphere",aliases:"preset cinematic operational minimal theme"},
    {id:"stealth",page:"Appearance",name:"Stealth mode",aliases:"plain silent work"},
    {id:"wallpaper",page:"Appearance",name:"Wallpaper",aliases:"background backdrop"},
    {id:"sound-volume",page:"Appearance",name:"Event sound volume",aliases:"effects loudness"},
    {id:"sounds",page:"Appearance",name:"Event sounds",aliases:"effects mute silent"},
    {id:"voice",page:"Appearance",name:"Dispatch voice",aliases:"overwatch chatter announcer"},
    {id:"decode",page:"Appearance",name:"Decode animation",aliases:"scramble text terminal"},
    {id:"scanlines",page:"Appearance",name:"Scanlines",aliases:"crt shader"},
    {id:"static",page:"Appearance",name:"Static transitions",aliases:"broadcast noise"},
    {id:"waveform",page:"Appearance",name:"Audio waveform",aliases:"cava visualizer"},
    {id:"ambient",page:"Appearance",name:"Ambient audio",aliases:"hum lock atmosphere"},
    {id:"taskbar-grouping",page:"Panels",name:"Taskbar grouping",aliases:"group windows application"},
    {id:"taskbar-autohide",page:"Panels",name:"Taskbar auto-hide",aliases:"hidden panel"},
    {id:"taskbar-size",page:"Panels",name:"Taskbar size",aliases:"height panel"},
    {id:"file-search",page:"Launcher",name:"Filename search",aliases:"files folders index"},
    {id:"window-mode",page:"Workspaces",name:"New window mode",aliases:"floating tiling"},
    {id:"motion",page:"Motion and accessibility",name:"Motion preference",aliases:"reduced disabled animation"},
    {id:"text-size",page:"Motion and accessibility",name:"Text size",aliases:"font scale accessibility"},
    {id:"displays",page:"Displays",name:"Displays",aliases:"monitor resolution scale"},
    {id:"shortcuts",page:"Shortcuts",name:"Keyboard shortcuts",aliases:"keybind hotkey bindings guide conflicts"},
    {id:"audio",page:"Audio",name:"Audio devices",aliases:"speaker microphone pipewire volume"},
    {id:"network",page:"Network",name:"Wi-Fi and network",aliases:"wireless internet connection"},
    {id:"bluetooth",page:"Bluetooth",name:"Bluetooth devices",aliases:"pair connect adapter"},
    {id:"notifications",page:"Notifications",name:"Notification preferences",aliases:"dnd quiet dispatch history"},
    {id:"power",page:"Power and session",name:"Power and session",aliases:"battery idle sleep lock"},
    {id:"diagnostics",page:"Diagnostics",name:"Diagnostics and preferences",aliases:"tools errors import export reset"}
]
function search(query) {
    var words=query.trim().toLowerCase().split(/\s+/)
    return entries.filter(e => words.every(word => (e.name+" "+e.page+" "+e.aliases).toLowerCase().indexOf(word)>=0))
}
function get(id) { return entries.find(e => e.id===id) || null }
