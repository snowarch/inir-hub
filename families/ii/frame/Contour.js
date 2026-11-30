// Clockwise inner opening. Drawing and the Wayland region use the same vertices.
// Each edge uses local (along, inward) coordinates; no orientation-specific paths.
function opening(w, h, bands, radius, joinRadius, capRadius, bodies) {
    if (w <= 0 || h <= 0) return []
    const lengths = [w, h, w, h]
    const cross = [h, w, h, w]
    const edges = ["top", "right", "bottom", "left"]
    const profiles = edges.map((edge, i) => {
        const base = Math.max(0, bands[i])
        const spans = bodies.filter(b => b.edge === edge && b.depth > base + 0.01 && b.span > 0)
            .map(b => ({
                lo: Math.max(0, b.center - b.span / 2),
                hi: Math.min(lengths[i], b.center + b.span / 2),
                depth: Math.min(cross[i] - bands[(i+2)%4], b.depth),
                corner: b.corner ?? false
            })).sort((a,b) => a.lo-b.lo)
        const merged = []
        for (const s of spans) {
            const last = merged[merged.length-1]
            if (last && s.lo - last.hi < 2 * joinRadius) {
                last.hi = Math.max(last.hi, s.hi)
                last.depth = Math.max(last.depth, s.depth)
                last.corner = last.corner || s.corner
            } else merged.push(s)
        }
        const first = merged[0], last = merged[merged.length-1]
        const start = first?.corner && first.lo <= bands[(i+3)%4] + radius + joinRadius
        const end = last?.corner && last.hi >= lengths[i] - bands[(i+1)%4] - radius - joinRadius
        return { base, spans: merged, start: start ? first.depth : base, end: end ? last.depth : base,
            startJoined: !!start, endJoined: !!end }
    })
    const points = []
    function point(i, t, d) {
        return i === 0 ? [t,d] : i === 1 ? [w-d,t] : i === 2 ? [w-t,h-d] : [d,h-t]
    }
    function line(i,t,d) { points.push(point(i,t,d)) }
    function quad(i,ct,cd,t,d) {
        const a = points[points.length-1], c = point(i,ct,cd), b = point(i,t,d)
        const extent = Math.max(Math.abs(a[0]-b[0]),Math.abs(a[1]-b[1]))
        const n = Math.max(1, Math.ceil(Math.sqrt(extent)*2))
        for (let j=1;j<=n;j++) {
            const k=j/n, z=1-k
            points.push([z*z*a[0]+2*z*k*c[0]+k*k*b[0], z*z*a[1]+2*z*k*c[1]+k*k*b[1]])
        }
    }
    const corners = profiles.map((p,i) => {
        const prev = profiles[(i+3)%4], next = profiles[(i+1)%4]
        return Math.max(0, Math.min(radius, (lengths[i]-prev.end-next.start)/2,
            (cross[i]-p.start-profiles[(i+2)%4].end)/2))
    })
    for (let i=0;i<4;i++) {
        const p=profiles[i], prev=profiles[(i+3)%4], next=profiles[(i+1)%4]
        const start=prev.end+corners[i], end=lengths[i]-next.start-corners[(i+1)%4]
        line(i,start,p.start)
        let cursor=start
        for (let j=0;j<p.spans.length;j++) {
            const s=p.spans[j]
            const lo=Math.max(cursor, Math.min(end,s.lo))
            const hi=Math.max(lo,Math.min(end,s.hi))
            const joinsStart=j===0 && p.startJoined
            const joinsEnd=j===p.spans.length-1 && p.endJoined
            const depth=Math.max(p.base,s.depth), bump=depth-p.base
            const fuse=Math.max(0,Math.min(joinRadius,bump/2,
                joinsStart ? hi-lo : lo-cursor, joinsEnd ? hi-lo : end-hi))
            const cap=Math.max(0,Math.min(capRadius,bump-fuse,(hi-lo)/2))
            if (!joinsStart) {
                line(i,lo-fuse,p.base)
                quad(i,lo,p.base,lo,p.base+fuse)
                line(i,lo,depth-cap)
                quad(i,lo,depth,lo+cap,depth)
            }
            if (joinsEnd) { line(i,end,depth); cursor=end; break }
            line(i,Math.max(cursor,hi-cap),depth)
            quad(i,hi,depth,hi,depth-cap)
            line(i,hi,p.base+fuse)
            quad(i,hi,p.base,hi+fuse,p.base)
            cursor=hi+fuse
        }
        line(i,end,p.end)
        const corner=corners[(i+1)%4]
        quad(i,lengths[i]-next.start,p.end,lengths[i]-next.start,p.end+corner)
    }
    return points
}

function path(w,h,points) {
    if (!points.length) return ""
    return "M0 0 H"+w+" V"+h+" H0 Z M"+points.map(p=>p[0].toFixed(3)+" "+p[1].toFixed(3)).join(" L")+" Z"
}

// Scan-convert the hole, not the full screen. Consecutive identical spans
// are one region; the compositor never blurs the transparent opening.
function runs(w,h,points,ox,oy,clipW,clipH) {
    if (!points.length || w<=0 || h<=0) return []
    const inset = 0.5
    const ymin=Math.max(0,Math.ceil(oy+inset-0.5)), ymax=Math.min(clipH,Math.ceil(oy+h-inset-0.5))
    const xmin=Math.max(0,Math.ceil(ox+inset-0.5)), xmax=Math.min(clipW,Math.ceil(ox+w-inset-0.5))
    if (xmax<=xmin || ymax<=ymin) return []
    // The hole is expanded by half a pixel in both directions. Sample the
    // top, centre and bottom of a pixel row; all three must be outside it.
    // This is linear in height and path edges, not a per-pixel screen walk.
    const rows=Array.from({length:ymax-ymin},()=>[])
    for (const dy of [-inset,0,inset]) {
        const crossings=Array.from({length:ymax-ymin},()=>[])
        for(let j=0;j<points.length;j++) {
            const a=points[j], b=points[(j+1)%points.length]
            if(a[1]===b[1]) continue
            const lo=Math.max(ymin,Math.ceil(Math.min(a[1],b[1])+oy-0.5-dy))
            const hi=Math.min(ymax,Math.ceil(Math.max(a[1],b[1])+oy-0.5-dy))
            for(let y=lo;y<hi;y++) crossings[y-ymin].push(ox+a[0]+(b[0]-a[0])*(y+0.5+dy-oy-a[1])/(b[1]-a[1]))
        }
        for(let y=ymin;y<ymax;y++) {
            const xs=crossings[y-ymin].sort((a,b)=>a-b)
            for(let j=0;j+1<xs.length;j+=2) {
                const a=Math.max(xmin,Math.min(xmax,Math.floor(xs[j]-inset-0.5)+1))
                const b=Math.max(xmin,Math.min(xmax,Math.ceil(xs[j+1]+inset-0.5)))
                if(b>a) rows[y-ymin].push([a,b])
            }
        }
    }
    const out=[], open={}
    for(let y=ymin;y<ymax;y++) {
        const holes=rows[y-ymin].sort((a,b)=>a[0]-b[0])
        const spans=[]
        let cursor=xmin
        for(const hole of holes) {
            if(hole[0]>cursor) spans.push([cursor,hole[0]])
            cursor=Math.max(cursor,hole[1])
        }
        if(cursor<xmax) spans.push([cursor,xmax])
        const next={}
        for(const s of spans) {
            const k=s[0]+":"+s[1]
            const r=open[k] ?? {x:s[0],y:y,width:s[1]-s[0],height:0}
            if(!open[k]) out.push(r)
            r.height++
            next[k]=r
        }
        for(const k in open) delete open[k]
        for(const k in next) open[k]=next[k]
    }
    return out
}
