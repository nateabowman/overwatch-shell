.pragma library
function group(windows, pins, monitor, groupApplications) {
    // Keep the old one-tab-per-window behavior unless grouping is explicitly enabled.
    if (groupApplications === undefined) groupApplications = true
    var groups = [], byId = {}
    function ensure(id, appId) { if (!byId[id]) { byId[id] = {id:id,appId:appId || id,windows:[],pinned:false,active:false,minimized:false,attention:false}; groups.push(byId[id]) }; return byId[id] }
    for (var pin of pins) ensure(pin.toLowerCase(),pin.toLowerCase()).pinned = true
    for (var window of windows) {
        if (monitor !== null && window.monitor !== monitor) continue
        var appId = window.cls.toLowerCase()
        var entry = ensure(groupApplications ? appId : window.address, appId)
        entry.windows.push(window); entry.active = entry.active || window.active
        entry.attention = entry.attention || !!window.attention
    }
    for (var entry of groups) entry.minimized = entry.windows.length>0 && entry.windows.every(w => w.minimized)
    return groups
}

// Resolve the explicit window target independently from application identity.
function resolve(windows, appId, address, monitor) {
    return windows.filter(w => (!address || w.address===address) && w.cls.toLowerCase()===appId.toLowerCase() && (monitor===null || w.monitor===monitor))
}
