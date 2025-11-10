<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>woof.com — Multi-board Imageboard</title>
  <script src="https://www.gstatic.com/firebasejs/9.23.0/firebase-app-compat.js"></script>
  <script src="https://www.gstatic.com/firebasejs/9.23.0/firebase-database-compat.js"></script>
  <style>
    :root{
      --bg:#ffffff;
      --post-bg:#f8faff;
      --accent:#001f3f;
      --muted:#555;
      --border:#d0d4e0;
      --max-width:980px;
      font-family: monospace;
    }
    body{background:var(--bg);color:#111;margin:0;padding:0;display:flex;justify-content:center}
    .board{width:100%;max-width:var(--max-width);padding:0 24px 24px 24px}
    header{background:var(--post-bg);border-bottom:2px solid var(--accent);padding:12px;position:sticky;top:0;z-index:10;display:flex;flex-direction:column;align-items:center}
    .site-header{display:flex;align-items:center;gap:12px;margin-bottom:10px}
    .ascii-logo{font-size:12px;line-height:1.2;white-space:pre;color:var(--accent)}
    .site-title{font-size:22px;color:var(--accent);margin:0;font-weight:bold}
    .board-nav{display:flex;gap:12px;align-items:center}
    .board-nav button{background:var(--accent);color:white;padding:6px 12px;border:none;border-radius:6px;cursor:pointer;transition:background 0.3s}
    .board-nav button.active{background:#003366}
    .board-nav button:hover{background:#003366}
    .card{background:var(--post-bg);border:1px solid var(--border);border-radius:8px;padding:12px;margin-bottom:12px;box-shadow:0 1px 3px rgba(0,0,50,0.05)}
    input[type=text], textarea{width:100%;padding:8px;border:1px solid var(--border);border-radius:6px}
    textarea{min-height:120px;resize:vertical}
    .btn{background:var(--accent);color:white;padding:8px 12px;border:none;border-radius:6px;cursor:pointer;transition:background 0.3s}
    .btn:hover{background:#003366}
    .btn.secondary{background:#555}
    .btn.secondary:hover{background:#333}
    .thread-list{display:grid;gap:10px}
    .thread{display:flex;gap:10px;flex-direction:column}
    .thread-body{flex:1}
    .meta{font-size:12px;color:var(--muted);margin-bottom:6px}
    .small{font-size:13px}
    .muted{color:var(--muted)}
    .replies{margin-left:20px;margin-top:8px;padding-left:10px;border-left:2px solid var(--border)}
    .reply{margin-bottom:8px;padding:6px;border:1px solid var(--border);border-radius:6px;background:#eef2f8}
    footer{margin-top:18px;font-size:13px;color:var(--muted)}
    #postForm{display:none;}
    .thread-image{max-width:200px;max-height:150px;border-radius:6px;margin-bottom:8px;border:1px solid var(--border);cursor:pointer;transition:transform 0.2s}
    .thread-image:hover{transform:scale(1.03)}
    .image-modal{display:none;position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,20,0.8);justify-content:center;align-items:center;z-index:9999}
    .image-modal img{max-width:90%;max-height:90%;border-radius:10px}
  </style>
</head>
<body>
  <div class="board">
    <header>
      <div class="site-header">
        <pre class="ascii-logo">  /‾‾‾‾‾‾‾\
 (   •ᴥ•   )
  \__‾‾‾__/
   /     \
        </pre>
        <h1 class="site-title">woof.com</h1>
      </div>
      <div class="board-nav">
        <button class="board-btn active" data-board="q">/?/</button>
        <button class="board-btn" data-board="fus">/fus/</button>
      </div>
      <h2 id="boardTitle">/?/ — Random Board</h2>
    </header>

    <button id="togglePostForm" class="btn" style="margin-bottom:12px;">Make a Post</button>

    <section id="postForm" class="card new-thread">
      <input id="subject" type="text" placeholder="Subject (optional)" />
      <textarea id="comment" placeholder="Comment"></textarea>
      <div style="display:flex;gap:8px;margin-top:8px;align-items:center">
        <input id="imageInput" type="file" accept="image/*" />
        <input id="posterName" type="text" placeholder="Name (default: Anonymous)" style="width:160px" />
        <button id="postThread" class="btn">Post</button>
      </div>
    </section>

    <section>
      <div class="card"><strong>Threads</strong> — <span id="threadCount">0</span></div>
      <div id="threads" class="thread-list"></div>
    </section>

    <footer class="card">This is a multi-board demo. Posts are stored in Firebase and visible to everyone.</footer>
  </div>

  <div class="image-modal" id="imageModal"><img id="modalImg" src="" alt="expanded"></div>

  <template id="thread-template">
    <div class="card thread">
      <div class="thread-main">
        <div class="thread-body">
          <img class="thread-image" />
          <div class="meta small muted"><span class="subject"></span> — <span class="poster"></span> — <span class="time"></span></div>
          <div class="content small"></div>
          <button class="btn secondary reply-toggle">Reply</button>
          <div class="reply-form" style="display:none;margin-top:8px;">
            <textarea class="reply-text" placeholder="Write a reply..."></textarea>
            <div style="display:flex;gap:8px;margin-top:8px;align-items:center">
              <input class="reply-name" type="text" placeholder="Name (default: Anonymous)" style="width:160px" />
              <button class="btn post-reply">Post Reply</button>
            </div>
          </div>
        </div>
      </div>
      <div class="replies"></div>
    </div>
  </template>

  <script>
    // Firebase config
    const firebaseConfig = {
      apiKey: "YOUR_API_KEY",
      authDomain: "YOUR_PROJECT_ID.firebaseapp.com",
      databaseURL: "https://YOUR_PROJECT_ID.firebaseio.com",
      projectId: "YOUR_PROJECT_ID",
      storageBucket: "YOUR_PROJECT_ID.appspot.com",
      messagingSenderId: "YOUR_SENDER_ID",
      appId: "YOUR_APP_ID"
    };
    firebase.initializeApp(firebaseConfig);
    const db = firebase.database();

    const $ = s => document.querySelector(s);
    let currentBoard = 'q';

    function timeNow(ts){ return new Date(ts).toLocaleString(); }

    function render(){
      const threadsRef = db.ref(currentBoard);
      threadsRef.off();
      threadsRef.on('value', snapshot => {
        const threads = snapshot.val() || {};
        $('#threads').innerHTML='';
        const sorted = Object.values(threads).sort((a,b)=>b.created-a.created);
        $('#threadCount').textContent = sorted.length;
        sorted.forEach(t=>{
          const n = document.getElementById('thread-template').content.firstElementChild.cloneNode(true);
          const img = n.querySelector('.thread-image');
          if(t.image){
            img.src = t.image;
            img.style.display='block';
            img.addEventListener('click',()=>{
              $('#modalImg').src = t.image;
              $('#imageModal').style.display='flex';
            });
          } else { img.style.display='none'; }
          n.querySelector('.subject').textContent = t.subject || '(no subject)';
          n.querySelector('.poster').textContent = t.name || 'Anonymous';
          n.querySelector('.time').textContent = timeNow(t.created);
          n.querySelector('.content').innerHTML = (t.comment||'').replace(/</g,'&lt;').replace(/\n/g,'<br>');

          const repliesDiv = n.querySelector('.replies');
          (t.replies||[]).forEach(r=>{
            const div = document.createElement('div');
            div.className='reply';
            div.innerHTML = `<strong>${r.name||'Anonymous'}</strong> <span class='muted small'>${timeNow(r.created)}</span><br>${(r.text||'').replace(/</g,'&lt;').replace(/\n/g,'<br>')}`;
            repliesDiv.appendChild(div);
          });

          n.querySelector('.reply-toggle').addEventListener('click',()=>{
            const form = n.querySelector('.reply-form');
            form.style.display=form.style.display==='none'?'block':'none';
          });

          n.querySelector('.post-reply').addEventListener('click',()=>{
            const text = n.querySelector('.reply-text').value.trim();
            const name = n.querySelector('.reply-name').value.trim()||'Anonymous';
            if(!text)return;
            const newReplyRef = db.ref(`${currentBoard}/${t.id}/replies`).push();
            newReplyRef.set({text,name,created:Date.now()});
          });

          $('#threads').appendChild(n);
        });
        $('#boardTitle').textContent = currentBoard==='fus'?"/fus/ — F'd Up Stuff Board":"/?/ — Random Board";
        document.querySelectorAll('.board-btn').forEach(b=>b.classList.toggle('active',b.dataset.board===currentBoard));
      });
    }

    document.querySelectorAll('.board-btn').forEach(btn=>{
      btn.addEventListener('click',()=>{ currentBoard = btn.dataset.board; render(); });
    });

    $('#togglePostForm').addEventListener('click',()=>{
      const form=$('#postForm');
      form.style.display=form.style.display==='none'?'block':'none';
    });

    $('#postThread').addEventListener('click',()=>{
      const subject=$('#subject').value.trim();
      const comment=$('#comment').value.trim();
      const name=$('#posterName').value.trim()||'Anonymous';
      const file=$('#imageInput').files[0];
      if(!comment&&!file)return alert('Add text or image');
      const reader=new FileReader();
      reader.onload=e=>{
        const id = Date.now().toString(36)+Math.random().toString(36).slice(2,8);
        db.ref(`${currentBoard}/${id}`).set({id,subject,comment,name,image:e.target.result||'',created:Date.now(),replies:{}});
      };
      if(file) reader.readAsDataURL(file); else {
        const id = Date.now().toString(36)+Math.random().toString(36).slice(2,8);
        db.ref(`${currentBoard}/${id}`).set({id,subject,comment,name,image:'',created:Date.now(),replies:{}});
      }
      $('#subject').value='';$('#comment').value='';$('#posterName').value='';$('#imageInput').value='';
      $('#postForm').style.display='none';
    });

    $('#imageModal').addEventListener('click',()=>{
      $('#imageModal').style.display='none';
      $('#modalImg').src='';
    });

    render();
  </script>
</body>
</html>
