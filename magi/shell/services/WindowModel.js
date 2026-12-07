.pragma library

// Pure snapshot reducer: stable order without rebuilding delegates per poll.
function snapshot(raw, previousOrder) {
    var map = {}, fresh = [], active = null
    for (var i = 0; i < raw.length; i++) {
        var c = raw[i]
        if (!c.mapped || (!c.title && !c.class)) continue
        var minimized = false
        var window = {address:c.address, cls:c.class || c.initialClass || "", title:c.title || c.class,
                      ws:c.workspace.name, wsId:c.workspace.id, minimized:minimized, focus:c.focusHistoryID,
                      monitor:c.monitor, floating:!!c.floating, active:c.focusHistoryID === 0 && !minimized}
        map[c.address] = window
        if (window.active) active = window
        if (previousOrder.indexOf(c.address) < 0) fresh.push(c.address)
    }
    var order = previousOrder.filter(address => map[address] !== undefined).concat(fresh)
    var list = order.map(address => map[address])
    return {order:order, list:list, active:active, byAddress:map, signature:JSON.stringify(list)}
}
