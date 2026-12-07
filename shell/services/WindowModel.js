.pragma library

// Pure snapshot reducer: stable order without rebuilding delegates per poll.
function snapshot(raw, previousOrder, hidden, attention) {
    var excluded = hidden.split("\n").filter(s => s.length > 0)
    var map = {}, fresh = [], active = null
    for (var i = 0; i < raw.length; i++) {
        var c = raw[i]
        if (!c.mapped || (!c.title && !c.class) || excluded.indexOf(c.address) >= 0) continue
        var minimized = c.workspace.name === "special:minimized"
        var window = {address:c.address, cls:c.class || c.initialClass || "", title:c.title || c.class,
                      ws:c.workspace.name, minimized:minimized, focus:c.focusHistoryID,
                      monitor:c.monitor, floating:!!c.floating, active:c.focusHistoryID === 0 && !minimized, attention:c.focusHistoryID !== 0 && ((attention || []).indexOf(c.address)>=0 || !!c.urgent)}
        map[c.address] = window
        if (window.active) active = window
        if (previousOrder.indexOf(c.address) < 0) fresh.push(c.address)
    }
    var order = previousOrder.filter(address => map[address] !== undefined).concat(fresh)
    var list = order.map(address => map[address])
    return {order:order, list:list, active:active, byAddress:map, signature:JSON.stringify(list)}
}
