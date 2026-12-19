<script lang="ts">
  type Row = {label:string,value?:string,adjust?:boolean}
  type Board = {title:string,rows:{serverId:number,name:string,text:string,level?:number}[],page:number,pages:number,total:number}
  type Bar = {role?:"time"|"round"|"team",title:string,value:string,color?:string}
  type Notice = {title:string,sub?:string,kind:string,duration:number,detail?:string,color?:string}
  let menu = $state.raw<{title:string,rows:Row[],selected:number,offset?:number,total?:number}|null>(null)
  let board = $state.raw<{data:Board,me:number,countdown?:string}|null>(null)
  let rank = $state.raw<{level?:number,percent:number,xp?:number,nextXp?:number,money?:number}|null>(null)
  let bars = $state.raw<Bar[]>([])
  let keys = $state.raw<Row[]>([])
  let notice = $state.raw<Notice|null>(null)
  let progress = $state.raw<{title:string,duration:number}|null>(null)
  type Entry = {id:number,text?:string,killer?:string,victim?:string}
  let feed = $state.raw<Entry[]>([])
  let serial = 0
  let clock = $derived(bars.find(bar=>bar.role==='time'))
  let round = $derived(bars.find(bar=>bar.role==='round'))
  let teams = $derived(bars.filter(bar=>bar.role==='team'))
  let sides = $derived(teams.length===2 ? teams : [])
  let extra = $derived(bars.filter(bar=>bar!==clock && bar!==round && !sides.includes(bar)))
  const feedTimers = new Map<number, number>()
  function append(entry:Omit<Entry,'id'>){
    const id=++serial
    if(feed.length === 4){
      const oldest = feed[0].id
      clearTimeout(feedTimers.get(oldest))
      feedTimers.delete(oldest)
    }
    feed=[...feed.slice(-3),{id,...entry}]
    feedTimers.set(id,window.setTimeout(()=>{
      feedTimers.delete(id)
      feed=feed.filter(item=>item.id!==id)
    },3500))
  }
  let first = $derived(menu ? Math.max(0, Math.min(menu.selected-7,menu.rows.length-12)):0)
  const timers = new Map<string,number>()
  function expire(id:string,ms:number,fn:()=>void){
    clearTimeout(timers.get(id))
    if(ms>0) timers.set(id,window.setTimeout(fn,ms))
  }
  function clean(s:string=''){return String(s).replace(/~n~/g,' ').replace(/~INPUT_([A-Z_]+)~/g,'[$1]').replace(/~[a-zA-Z0-9_]+~/g,'')}
  export function receive({action,data:d}:{action:string,data:any}){
    switch(action){
      case 'menu': menu=d||null; break
      case 'board': board=d||null; break
      case 'rank': rank=d||null; expire(action,d?.duration,()=>rank=null); break
      case 'bars': bars=Array.isArray(d)?d:[]; break
      case 'keys': keys=Array.isArray(d)?d:[]; break
      case 'notice': notice=d||null; expire(action,d?.duration,()=>notice=null); break
      case 'progress': progress=d||null; expire(action,d?.duration,()=>progress=null); break
      case 'feed': append({text:clean(d)}); break
      case 'kill': append({killer:d.killer,victim:d.victim}); break
    }
  }
</script>

{#if menu}
  <section class="panel menu">
    <header><i></i><strong>{clean(menu.title)}</strong><small>{menu.selected} / {menu.total ?? menu.rows.length}</small></header>
    {#each menu.rows.slice(first,first+12) as row,j}
      <div class:active={j+(menu.offset ?? first)+1===menu.selected} class="row">
        <span>{clean(row.label)}</span>
        {#if row.adjust}<b>‹</b>{/if}
        {#if row.value}<em>{clean(row.value)}</em>{:else if !row.adjust}<b>›</b>{/if}
        {#if row.adjust}<b>›</b>{/if}
      </div>
    {/each}
    <footer><kbd>↑</kbd><kbd>↓</kbd> Navigate <kbd>↵</kbd> Select <kbd>⌫</kbd> Back</footer>
  </section>
{:else if board}
  {@const table=board.data}
  <section class="board">
    <header><i></i><strong>{clean(table.title)}</strong><small>{table.total} players</small></header>
    <div class="standings">
      <div class="labels"><div>ID</div><div>Player</div><div>Level</div><div>Stats</div></div>
      {#each table.rows as row}
        <div class="row" class:active={board.me===row.serverId}>
          <small>{row.serverId}</small><span>{row.name}</span><small>{row.level??'–'}</small><em>{clean(row.text)}</em>
        </div>
      {/each}
    </div>
    {#if table.pages>1 || board.countdown}
      <footer><span>{board.countdown ? 'Starts in '+board.countdown : ''}</span>{#if table.pages>1}↑ ↓ &nbsp; {table.page} / {table.pages}{/if}</footer>
    {/if}
  </section>
{/if}
{#if rank}
  {#if rank.level!=null}
    <div class="level">
      <div>{rank.level}</div>
      <div class="segments">
        {#each Array(10) as _,i}
          <div><i style:width={Math.max(0,Math.min(100,rank.percent*10-i*100))+'%'}></i></div>
        {/each}
        {#if rank.xp!=null && rank.nextXp!=null}<strong>{rank.xp.toLocaleString('en-US')} <span>/ {rank.nextXp.toLocaleString('en-US')}</span> <small>XP</small></strong>{/if}
      </div>
      <div>{rank.level+1}</div>
    </div>
  {/if}
  {#if rank.money!=null}<aside>${rank.money.toLocaleString('en-US')}</aside>{/if}
{/if}
{#if notice}
  {#key notice}
    <div class={'hero '+notice.kind} class:go={notice.kind==='count' && notice.title==='GO'} style:--tone={notice.color||'var(--accent)'}>
      {#if notice.detail}<small>{clean(notice.detail)}</small>{/if}
      <h1>{clean(notice.title)}</h1>
      {#if notice.sub}<p>{clean(notice.sub)}</p>{/if}
    </div>
  {/key}
{/if}
<div class="feed">
  {#each feed as item (item.id)}
    {#if item.victim}
      <div class="kill">
        <span>{item.killer}</span>
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-label="Eliminated">
          <circle cx="12" cy="12" r="8"/><path d="M12 0v7m0 10v7M0 12h7m10 0h7"/><circle cx="12" cy="12" r="1" fill="currentColor"/>
        </svg>
        <span>{item.victim}</span>
      </div>
    {:else}<div>{item.text}</div>{/if}
  {/each}
</div>
{#snippet side(team:Bar)}
  <div class="side" class:right={team===sides[1]} style:--team={team.color||'var(--accent)'}><span>{clean(team.title)}</span><strong>{team.value}</strong></div>
{/snippet}
{#if !board && (clock || round || sides.length)}
  <section class="match" class:lower={rank?.level!=null}>
    {#if sides.length}{@render side(sides[0])}{/if}
    {#if clock || round}
      <div class="clock">
        {#if clock}<strong>{clock.value}</strong>{/if}
        {#if round}<small>{clean(round.title)} {round.value}</small>{/if}
      </div>
    {/if}
    {#if sides.length}{@render side(sides[1])}{/if}
  </section>
{/if}
<div class="corner">
  {#each extra as bar}
    <div class="bar" style:border-color={bar.color||'var(--accent)'}><small>{clean(bar.title)}</small><strong>{clean(bar.value)}</strong></div>
  {/each}
  {#if keys.length}<div class="keys">{#each keys as key}<kbd>{key.value}</kbd>{clean(key.label)}{/each}</div>{/if}
</div>
{#if progress}
  {#key progress}<div class="progress">{clean(progress.title)}<div class="rail"><i style:animation-duration={progress.duration+'ms'}></i></div></div>{/key}
{/if}
