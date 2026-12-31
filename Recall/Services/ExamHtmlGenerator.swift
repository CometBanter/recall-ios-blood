import Foundation

/// Generates a 100% offline, standalone, portrait/landscape responsive HTML5 exam file.
/// Intentionally contains zero networking or live-hosting code.
enum ExamHtmlGenerator {
    static func generate(payload: ExtractedFormJson) -> String {
        let dict: [String: Any] = [
            "title": payload.title,
            "description": payload.description ?? "",
            "totalQuestions": payload.questions.count,
            "questions": payload.questions.map { q in
                [
                    "index": q.index,
                    "question": q.question,
                    "description": q.description ?? "",
                    "type": q.type,
                    "choices": q.choices,
                    "answers": q.answers,
                    "answerStatus": q.answerStatus,
                    "feedback": q.feedback ?? ""
                ] as [String: Any]
            }
        ]
        let rawJson = (try? JSONSerialization.data(withJSONObject: dict))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let safeJson = rawJson.replacingOccurrences(of: "</", with: "<\\/")

        let examIsRtl = BidiHelper.isRtlText(payload.title) ||
            (payload.questions.first.map { BidiHelper.isRtlText($0.question) } ?? false)
        let dir = examIsRtl ? "rtl" : "ltr"
        let lang = examIsRtl ? "ar" : "en"
        let safeTitle = escapeHtml(payload.title)

        return """
        <!DOCTYPE html>
        <html lang="\(lang)" dir="\(dir)" data-theme="light">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
        <title>\(safeTitle) — Recall</title>
        <style>
          :root {
            --bg:#F8F6F1; --surface:#FFFFFF; --subtle:#EFEDE6;
            --ink:#151412; --muted:#6B6860; --outline:#E4E0D6;
            --primary:#5B3DF5; --primary-soft:#EBE6FF;
            --lime:#C9F269; --lime-soft:#EBF8C7; --lime-ink:#2E4705;
            --coral-soft:#FCEAE5; --coral-ink:#9E2F1B;
          }
          html[data-theme="dark"] {
            --bg:#111115; --surface:#1B1B22; --subtle:#25252F;
            --ink:#F4F3EE; --muted:#9E9B92; --outline:#2D2D38;
            --primary:#7B63FF; --primary-soft:#271F52;
            --lime-soft:#263310; --lime-ink:#D6F785;
            --coral-soft:#3A1E19; --coral-ink:#FFB4A4;
          }
          html[data-theme="oled"] {
            --bg:#000000; --surface:#0D0D10; --subtle:#17171D;
            --ink:#FFFFFF; --muted:#A1A1AA; --outline:#23232C;
            --primary:#7B63FF; --primary-soft:#1E1740;
            --lime-soft:#192408; --lime-ink:#D9FA8B;
            --coral-soft:#2A120E; --coral-ink:#FFB9AA;
          }
          * { box-sizing:border-box; }
          body { margin:0; font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,'Noto Sans Arabic',sans-serif; background:var(--bg); color:var(--ink); min-height:100dvh; }
          .shell { max-width:960px; margin:0 auto; padding:16px 16px 40px; }
          .topbar { display:flex; align-items:center; justify-content:space-between; gap:10px; margin-bottom:14px; }
          .brand { font-weight:800; font-size:16px; color:var(--primary); }
          .pill { background:var(--surface); border:1px solid var(--outline); padding:6px 12px; border-radius:999px; font-size:12px; font-weight:600; color:var(--ink); cursor:pointer; }
          .layout { display:grid; gap:16px; grid-template-columns:1fr; }
          @media (min-width:780px) and (orientation:landscape) {
            .layout.quiz-active { grid-template-columns:minmax(0,1fr) 260px; align-items:start; }
          }
          .card { background:var(--surface); border:1px solid var(--outline); border-radius:22px; padding:20px; }
          .hero { background:linear-gradient(135deg,#5B3DF5,#7B5CFA); color:#fff; border-radius:26px; padding:24px; }
          .hero h1 { margin:8px 0 6px; font-size:clamp(22px,4vw,30px); }
          .progress-track { height:8px; border-radius:999px; background:var(--subtle); overflow:hidden; margin:10px 0 18px; }
          .progress-fill { height:100%; background:var(--primary); border-radius:999px; transition:width .25s ease; }
          .q-meta { display:flex; justify-content:space-between; color:var(--muted); font-size:12px; font-weight:700; margin-bottom:10px; }
          .q-text { font-size:clamp(18px,3vw,22px); font-weight:700; line-height:1.45; margin-bottom:18px; }
          .choice { display:flex; align-items:center; gap:12px; width:100%; text-align:start; background:var(--surface); color:var(--ink); border:1.5px solid var(--outline); border-radius:16px; padding:14px; margin-bottom:10px; cursor:pointer; font-size:15px; }
          .choice.selected { border-color:var(--primary); background:var(--primary-soft); }
          .choice.correct { border-color:#6EA100; background:var(--lime-soft); color:var(--lime-ink); }
          .choice.wrong { border-color:#C95B44; background:var(--coral-soft); color:var(--coral-ink); }
          .badge { width:30px; height:30px; border-radius:999px; flex:0 0 30px; display:grid; place-items:center; font-weight:800; font-size:13px; background:var(--subtle); }
          input[type="text"] { width:100%; padding:12px 14px; border-radius:14px; border:1.5px solid var(--outline); background:var(--bg); color:var(--ink); font-size:15px; }
          .actions { display:flex; gap:10px; margin-top:16px; flex-wrap:wrap; }
          .btn { border:none; border-radius:999px; padding:12px 20px; font-weight:700; font-size:14px; cursor:pointer; }
          .btn-primary { background:var(--primary); color:#fff; flex:1; min-width:140px; }
          .btn-secondary { background:var(--subtle); color:var(--ink); }
          .feedback { margin-top:14px; padding:12px 14px; border-radius:14px; font-size:14px; }
          .feedback.ok { background:var(--lime-soft); color:var(--lime-ink); }
          .feedback.bad { background:var(--coral-soft); color:var(--coral-ink); }
          .q-grid { display:grid; grid-template-columns:repeat(auto-fill,minmax(38px,1fr)); gap:6px; }
          .q-dot { height:36px; border-radius:10px; border:1px solid var(--outline); background:var(--bg); color:var(--ink); font-weight:700; font-size:12px; cursor:pointer; }
          .q-dot.cur { border-color:var(--primary); background:var(--primary-soft); color:var(--primary); }
          .q-dot.ok { background:var(--lime-soft); color:var(--lime-ink); border-color:transparent; }
          .q-dot.bad { background:var(--coral-soft); color:var(--coral-ink); border-color:transparent; }
          .hidden { display:none !important; }
          .toggle-row { display:flex; align-items:center; justify-content:space-between; padding:10px 0; border-bottom:1px solid var(--outline); }
        </style>
        </head>
        <body>
        <div class="shell">
          <div class="topbar">
            <div class="brand">Recall</div>
            <button id="themeBtn" class="pill" type="button">Theme</button>
          </div>
          <div id="setupView">
            <div class="hero">
              <div id="setupCount" style="font-size:12px;font-weight:700;opacity:.85;"></div>
              <h1 id="examTitle" dir="auto"></h1>
              <p id="examDesc" dir="auto" style="margin:0;opacity:.88;"></p>
            </div>
            <div class="card" style="margin-top:14px;">
              <div class="toggle-row"><span>Shuffle questions</span><input id="optShuffleQ" type="checkbox"></div>
              <div class="toggle-row"><span>Shuffle choices</span><input id="optShuffleC" type="checkbox"></div>
              <div class="actions"><button id="startBtn" class="btn btn-primary" type="button">Start quiz</button></div>
            </div>
          </div>
          <div id="quizView" class="layout quiz-active hidden">
            <div class="card">
              <div class="q-meta"><span id="qCounter"></span><span id="liveScoreText"></span></div>
              <div class="progress-track"><div id="progressFill" class="progress-fill" style="width:0%"></div></div>
              <div id="qText" class="q-text" dir="auto"></div>
              <div id="choicesWrap"></div>
              <div id="shortWrap" class="hidden"><input id="shortInput" type="text" dir="auto" placeholder="Type your answer"></div>
              <div id="feedbackBox" class="feedback hidden" dir="auto"></div>
              <div class="actions">
                <button id="prevBtn" class="btn btn-secondary" type="button">Back</button>
                <button id="checkBtn" class="btn btn-primary" type="button">Check</button>
                <button id="nextBtn" class="btn btn-primary hidden" type="button">Next</button>
              </div>
            </div>
            <div class="card">
              <div style="font-size:12px;font-weight:700;color:var(--muted);margin-bottom:10px;">QUESTIONS</div>
              <div id="qGrid" class="q-grid"></div>
              <div class="actions"><button id="finishEarlyBtn" class="btn btn-secondary" style="width:100%;" type="button">Finish quiz</button></div>
            </div>
          </div>
          <div id="summaryView" class="card hidden">
            <div class="hero" style="margin-bottom:16px;">
              <div style="font-size:12px;font-weight:700;opacity:.85;">RESULTS</div>
              <h1 id="finalScore"></h1>
              <p id="finalSubtitle" style="margin:0;opacity:.9;"></p>
            </div>
            <div id="reviewWrap"></div>
            <div class="actions">
              <button id="retryMissedBtn" class="btn btn-secondary hidden" type="button">Retry missed</button>
              <button id="restartBtn" class="btn btn-primary" type="button">Practice again</button>
            </div>
          </div>
        </div>
        <script>
        const EXAM = \(safeJson);
        const AR_LETTERS = ['أ','ب','ج','د','هـ','و','ز','ح','ط','ي'];
        const EN_LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        const THEMES = ['light','dark','oled'];
        let themeIdx = 0;
        function isRtl(str) { return /[\\u0600-\\u06FF\\u0750-\\u077F\\u08A0-\\u08FF\\u0590-\\u05FF]/.test(str || ''); }
        function norm(s) { return (s || '').trim().toLowerCase().replace(/\\s+/g, ' '); }
        function shuffle(a) { const c = a.slice(); for (let i = c.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [c[i], c[j]] = [c[j], c[i]]; } return c; }
        let state = { items: [], idx: 0 };
        const el = id => document.getElementById(id);
        el('examTitle').textContent = EXAM.title;
        el('examDesc').textContent = EXAM.description || (EXAM.totalQuestions + ' questions');
        el('setupCount').textContent = EXAM.totalQuestions + ' QUESTIONS';
        el('themeBtn').onclick = () => { themeIdx = (themeIdx + 1) % THEMES.length; document.documentElement.setAttribute('data-theme', THEMES[themeIdx]); el('themeBtn').textContent = THEMES[themeIdx].toUpperCase(); };
        function startQuiz(source = EXAM.questions) {
          let qs = source.slice();
          if (el('optShuffleQ').checked) qs = shuffle(qs);
          state.items = qs.map(q => ({ q, choices: (el('optShuffleC').checked && q.choices.length > 1) ? shuffle(q.choices) : q.choices.slice(), selected: [], text: '', checked: false, isCorrect: null, gradable: (q.answers || []).length > 0 }));
          state.idx = 0;
          el('setupView').classList.add('hidden'); el('summaryView').classList.add('hidden'); el('quizView').classList.remove('hidden');
          render();
        }
        function render() {
          const item = state.items[state.idx]; if (!item) return;
          const total = state.items.length;
          el('qCounter').textContent = 'Question ' + (state.idx + 1) + ' of ' + total;
          el('progressFill').style.width = (((state.idx + 1) / Math.max(1, total)) * 100) + '%';
          const qt = el('qText'); qt.textContent = item.q.question; qt.dir = isRtl(item.q.question) ? 'rtl' : 'ltr';
          const cw = el('choicesWrap'); cw.innerHTML = '';
          const hasC = item.choices.length > 0;
          el('shortWrap').classList.toggle('hidden', hasC);
          if (!hasC) {
            const inp = el('shortInput'); inp.value = item.text; inp.disabled = item.checked; inp.oninput = () => { item.text = inp.value; };
          } else {
            const rtl = isRtl(item.q.question) || item.choices.some(isRtl);
            item.choices.forEach((choice, i) => {
              const b = document.createElement('button'); b.type = 'button'; b.className = 'choice'; b.dir = isRtl(choice) ? 'rtl' : (rtl ? 'rtl' : 'ltr'); b.disabled = item.checked;
              const sel = item.selected.includes(choice);
              const ok = item.q.answers.some(a => norm(a) === norm(choice));
              if (item.checked) { if (ok) b.classList.add('correct'); else if (sel) b.classList.add('wrong'); } else if (sel) b.classList.add('selected');
              const letter = rtl ? (AR_LETTERS[i] || String(i + 1)) : (EN_LETTERS[i] || String(i + 1));
              b.innerHTML = '<span class="badge">' + letter + '</span><span style="flex:1"></span>'; b.lastChild.textContent = choice;
              b.onclick = () => { if (item.checked) return; if (item.q.type === 'checkboxes') { item.selected = sel ? item.selected.filter(x => x !== choice) : item.selected.concat([choice]); } else { item.selected = [choice]; } render(); };
              cw.appendChild(b);
            });
          }
          const fb = el('feedbackBox');
          if (item.checked) {
            fb.classList.remove('hidden', 'ok', 'bad');
            if (!item.gradable) { fb.classList.add('ok'); fb.textContent = 'Recorded (ungraded).'; }
            else if (item.isCorrect) { fb.classList.add('ok'); fb.textContent = 'Correct!' + (item.q.feedback ? ' — ' + item.q.feedback : ''); }
            else { fb.classList.add('bad'); fb.textContent = 'Answer: ' + item.q.answers.join(', ') + (item.q.feedback ? ' — ' + item.q.feedback : ''); }
          } else fb.classList.add('hidden');
          el('prevBtn').disabled = state.idx === 0;
          el('checkBtn').classList.toggle('hidden', item.checked);
          el('nextBtn').classList.toggle('hidden', !item.checked);
          el('nextBtn').textContent = state.idx + 1 >= total ? 'See results' : 'Next question';
          const g = el('qGrid'); g.innerHTML = '';
          state.items.forEach((it, i) => {
            const d = document.createElement('button'); d.type = 'button'; d.className = 'q-dot'; d.textContent = String(i + 1);
            if (i === state.idx) d.classList.add('cur'); else if (it.checked && it.isCorrect === true) d.classList.add('ok'); else if (it.checked && it.gradable && it.isCorrect === false) d.classList.add('bad');
            d.onclick = () => { state.idx = i; render(); }; g.appendChild(d);
          });
        }
        function check() {
          const item = state.items[state.idx]; if (!item || item.checked) return; item.checked = true;
          if (item.gradable) {
            const exp = item.q.answers.map(norm).sort();
            const usr = (item.choices.length > 0 ? item.selected : [item.text]).map(norm).filter(Boolean).sort();
            item.isCorrect = exp.length === usr.length && exp.every((v, i) => v === usr[i]);
          }
          render();
        }
        function finish() {
          el('quizView').classList.add('hidden'); el('summaryView').classList.remove('hidden');
          const grad = state.items.filter(x => x.gradable);
          const ok = grad.filter(x => x.isCorrect === true).length;
          const wrong = grad.filter(x => x.isCorrect !== true);
          el('finalScore').textContent = (grad.length > 0 ? Math.round((ok * 100) / grad.length) : 0) + '%';
          el('finalSubtitle').textContent = ok + ' of ' + grad.length + ' gradable questions right';
          const rw = el('reviewWrap'); rw.innerHTML = '';
          wrong.forEach(it => { const div = document.createElement('div'); div.className = 'feedback bad'; div.style.marginBottom = '10px'; div.dir = isRtl(it.q.question) ? 'rtl' : 'ltr'; div.textContent = 'Q: ' + it.q.question + ' → ' + it.q.answers.join(', '); rw.appendChild(div); });
          const rb = el('retryMissedBtn'); rb.classList.toggle('hidden', wrong.length === 0); rb.onclick = () => startQuiz(wrong.map(x => x.q));
        }
        el('startBtn').onclick = () => startQuiz(EXAM.questions);
        el('prevBtn').onclick = () => { if (state.idx > 0) { state.idx--; render(); } };
        el('checkBtn').onclick = check;
        el('nextBtn').onclick = () => { if (state.idx + 1 >= state.items.length) finish(); else { state.idx++; render(); } };
        el('finishEarlyBtn').onclick = finish;
        el('restartBtn').onclick = () => startQuiz(EXAM.questions);
        </script>
        </body>
        </html>
        """
    }

    private static func escapeHtml(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }
}
