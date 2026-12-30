(() => {
  const $ = id => document.getElementById(id);
  const storage = {saved:'kitsune.saved.v1',recent:'kitsune.recent.v1'};
  const read = key => { try { return JSON.parse(localStorage.getItem(key) || '[]'); } catch { return []; } };
  let saved = read(storage.saved), recent = read(storage.recent), selected = null, marker = null, accuracyCircle = null, previewTimer = null;
  const map = L.map('map',{zoomControl:true}).setView([51.1657,10.4515],5);
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{maxZoom:19,attribution:'&copy; OpenStreetMap contributors'}).addTo(map);
  function valid(lat,lon){return Number.isFinite(lat)&&Number.isFinite(lon)&&lat>=-90&&lat<=90&&lon>=-180&&lon<=180;}
  function format(c){return `${c.lat.toFixed(6)}, ${c.lon.toFixed(6)}`;}
  function setStatus(s,ok=false){$('statusText').textContent=s;$('statusDot').classList.toggle('good',ok);}
  function renderLists(){
    const render=(arr,target,empty,del)=>{const el=$(target);el.innerHTML='';if(!arr.length){el.innerHTML=`<p class="muted">${empty}</p>`;return;}
      arr.forEach((p,i)=>{const row=document.createElement('div');row.className='place-item';const name=document.createElement('button');name.textContent=p.name;name.title=format(p);name.onclick=()=>select(p.lat,p.lon,p.name,true);const remove=document.createElement('button');remove.textContent=del?'×':'↗';remove.title=del?'Remove':'Open';remove.onclick=()=>{if(del){arr.splice(i,1);localStorage.setItem(storage.saved,JSON.stringify(saved));renderLists();}else select(p.lat,p.lon,p.name,true);};row.append(name,remove);el.append(row);});};
    render(saved,'savedList','No saved places yet.',true);render(recent,'recentList','No recent places.',false);
  }
  function record(c,name){recent=[{lat:c.lat,lon:c.lon,name:name||'Selected location'},...recent.filter(p=>Math.abs(p.lat-c.lat)>1e-6||Math.abs(p.lon-c.lon)>1e-6)].slice(0,8);localStorage.setItem(storage.recent,JSON.stringify(recent));renderLists();}
  function select(lat,lon,name='Selected location',fly=true){
    if(!valid(lat,lon)){setStatus('Invalid coordinates');return;}
    stopPreview();selected={lat,lon,name};$('latInput').value=lat;$('lonInput').value=lon;$('coords').textContent=format(selected);$('heroCoords').textContent=format(selected);$('coordError').textContent='';
    if(marker)marker.remove();marker=L.marker([lat,lon]).addTo(map).bindPopup(`<b>${escapeHTML(name)}</b><br>${format(selected)}`).openPopup();
    if(fly)map.flyTo([lat,lon],Math.max(map.getZoom(),13),{duration:.7});
    record(selected,name);setStatus('Point selected',true);
  }
  function escapeHTML(s){return String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));}
  map.on('click',e=>select(e.latlng.lat,e.latlng.lng,'Map selection',false));
  $('setCoord').onclick=()=>{const lat=Number($('latInput').value.trim()),lon=Number($('lonInput').value.trim());if($('latInput').value.trim()===''||$('lonInput').value.trim()===''||!valid(lat,lon)){$('coordError').textContent='Enter a latitude from −90 to 90 and longitude from −180 to 180.';return;}select(lat,lon,'Manual coordinates');};
  async function search(){
    const q=$('searchInput').value.trim();if(!q){$('searchMessage').textContent='Enter a place or address to search.';return;}
    $('searchMessage').textContent='Searching…';$('searchBtn').disabled=true;
    try{const u=new URL('https://nominatim.openstreetmap.org/search');u.searchParams.set('q',q);u.searchParams.set('format','jsonv2');u.searchParams.set('limit','1');const res=await fetch(u,{headers:{Accept:'application/json'}});if(!res.ok)throw Error('Search service returned '+res.status);const data=await res.json();if(!data.length)throw Error('No matching place found.');const p=data[0];select(Number(p.lat),Number(p.lon),p.display_name.split(',').slice(0,2).join(','));$('searchMessage').textContent='Result selected. Map data © OpenStreetMap.';}
    catch(e){$('searchMessage').textContent=e.message+' Try coordinates or another query.';}finally{$('searchBtn').disabled=false;}
  }
  $('searchBtn').onclick=search;$('searchInput').addEventListener('keydown',e=>{if(e.key==='Enter')search();});
  $('locateBtn').onclick=()=>{
    if(!navigator.geolocation){setStatus('Geolocation not supported');return;}
    setStatus('Requesting location…');navigator.geolocation.getCurrentPosition(pos=>{const c={lat:pos.coords.latitude,lon:pos.coords.longitude};select(c.lat,c.lon,'Current device location');setStatus(`Location found · ±${Math.round(pos.coords.accuracy)} m`,true);if(accuracyCircle)accuracyCircle.remove();accuracyCircle=L.circle([c.lat,c.lon],{radius:pos.coords.accuracy,color:'#8b7bff',fillOpacity:.08,weight:1}).addTo(map);},err=>{const messages={1:'Permission denied. Allow location access in browser settings.',2:'Position unavailable. Check location services.',3:'Location request timed out.'};setStatus(messages[err.code]||err.message);},{enableHighAccuracy:true,timeout:12000,maximumAge:10000});
  };
  function stopPreview(){if(previewTimer){clearInterval(previewTimer);previewTimer=null;}$('simulateBtn').textContent='▷ Start in-app preview';}
  $('simulateBtn').onclick=()=>{if(previewTimer){stopPreview();setStatus('In-app preview stopped');return;}if(!selected){$('coordError').textContent='Select a point before starting the preview.';return;}let n=0;previewTimer=setInterval(()=>{n++;if(marker)marker.setOpacity(n%2?.65:1);},650);$('simulateBtn').textContent='Ⅱ Stop in-app preview';setStatus('Preview active · app only',true);};
  $('clearBtn').onclick=()=>{stopPreview();if(marker){marker.remove();marker=null;}if(accuracyCircle){accuracyCircle.remove();accuracyCircle=null;}selected=null;$('coords').textContent='—';$('heroCoords').textContent='— —.————, — —.————';$('latInput').value='';$('lonInput').value='';$('coordError').textContent='';setStatus('Selection cleared');};
  $('copyCoords').onclick=async()=>{if(!selected){$('coordError').textContent='Nothing to copy yet.';return;}try{await navigator.clipboard.writeText(format(selected));$('copyCoords').textContent='Copied ✓';setTimeout(()=>$('copyCoords').textContent='Copy coordinates ↗',1400);}catch{$('coordError').textContent='Clipboard access unavailable. Select and copy the coordinates manually.';}};
  $('saveBtn').onclick=()=>{if(!selected){$('coordError').textContent='Select a location before saving.';return;}const name=prompt('Name this place:',selected.name);if(name===null)return;if(!name.trim()){$('coordError').textContent='A saved place needs a name.';return;}saved=[{...selected,name:name.trim()},...saved.filter(p=>p.name!==name.trim())].slice(0,30);localStorage.setItem(storage.saved,JSON.stringify(saved));renderLists();};
  $('clearRecent').onclick=()=>{recent=[];localStorage.setItem(storage.recent,'[]');renderLists();};
  $('menu').onclick=()=>$('nav').classList.toggle('open');$('nav').querySelectorAll('a').forEach(a=>a.onclick=()=>$('nav').classList.remove('open'));
  renderLists();setStatus('Waiting for permission');
  if('serviceWorker' in navigator && location.protocol.startsWith('http')) navigator.serviceWorker.register('sw.js').catch(()=>{});
})();
