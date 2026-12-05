<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>My Profile - Padhai Sathi</title>
  <link rel="stylesheet" href="../static/style.css">
</head>
<body>

  <header>
    <h1 style="text-align: center;"><a href="index.html">Padhai Sathi</a></h1>
    <nav aria-label="Main navigation">
      <ul>
        <li style="text-align: center;"><a href="index.html#how-it-works">How it works</a></li>
        <li style="text-align: center;"><a href="index.html#topics">Topics</a></li>
        <li style="text-align: center;"><a href="questions.html">Questions</a></li>
        <li style="text-align: center;"><a href="ask.html">Ask</a></li>
        <li style="text-align: center;"><a href="index.html#community">Community</a></li>
        <li style="text-align: center;"><a href="index.html#guidelines">Guidelines</a></li>
      </ul>
    </nav>
    <p id="auth-links">
      <a href="profile.html" aria-current="page">My profile</a>
      <a href="logout.html">Log out</a>
    </p>
  </header>
  <script src="../static/auth.js"></script>

  <main>
    <section id="profile">
      <h2>My Profile</h2>
      <div id="profile-content">Loading...</div>
    </section>
    
    <section id="my-questions">
      <h2>My Questions</h2>
      <div id="my-questions-list">Loading...</div>
    </section>
    
    <section id="my-answers">
      <h2>My Answers</h2>
      <div id="my-answers-list">Loading...</div>
    </section>
  </main>

  <footer>
    <nav aria-label="Footer navigation">
      <ul>
        <li><a href="about.html">About</a></li>
        <li><a href="guidelines.html">Guidelines</a></li>
        <li><a href="privacy.html">Privacy</a></li>
        <li><a href="terms.html">Terms</a></li>
        <li><a href="contact.html">Contact</a></li>
      </ul>
    </nav>
    <p>&copy; 2026 Padhai Sathi. Learn together -- Rivierahack</p>
  </footer>

  <script>
    async function loadProfile() {
      try {
        const response = await fetch('/api/profile');
        if (!response.ok) throw new Error('Not logged in');
        const data = await response.json();
        const user = data.user;
        
        const joinDate = new Date(user.created_at).toLocaleDateString('en-US', {
          year: 'numeric', month: 'long', day: 'numeric'
        });
        
        document.getElementById('profile-content').innerHTML = `
          <div class="profile-header">
            <h3>${user.name}</h3>
            <p class="profile-email">${user.email}</p>
            <p class="profile-joined">Joined: ${joinDate}</p>
          </div>
          <div class="profile-stats">
            <div class="stat">
              <span class="stat-value">${data.questions_asked}</span>
              <span class="stat-label">Questions Asked</span>
            </div>
            <div class="stat">
              <span class="stat-value">${data.answers_given}</span>
              <span class="stat-label">Answers Given</span>
            </div>
          </div>
        `;
      } catch (err) {
        document.getElementById('profile-content').innerHTML = '<p>Please log in to view your profile.</p>';
      }
    }

    async function loadMyQuestions() {
      try {
        const response = await fetch('/api/my-questions');
        if (!response.ok) throw new Error('Not logged in');
        const questions = await response.json();
        const container = document.getElementById('my-questions-list');
        
        if (questions.length === 0) {
          container.innerHTML = '<p>You haven\'t asked any questions yet.</p>';
          return;
        }

        container.innerHTML = questions.map(q => `
          <article class="question-card">
            <h3><a href="question.html?id=${q.id}">${q.title}</a></h3>
            <p class="question-meta">
              <span class="topic">${q.topic}</span>
              <span class="date">${new Date(q.created_at).toLocaleDateString()}</span>
              <span class="answers">${q.answer_count} answer${q.answer_count !== 1 ? 's' : ''}</span>
            </p>
          </article>
        `).join('');
      } catch (err) {
        document.getElementById('my-questions-list').innerHTML = '<p>Error loading questions.</p>';
      }
    }

    async function loadMyAnswers() {
      try {
        const response = await fetch('/api/my-answers');
        if (!response.ok) throw new Error('Not logged in');
        const answers = await response.json();
        const container = document.getElementById('my-answers-list');
        
        if (answers.length === 0) {
          container.innerHTML = '<p>You haven\'t answered any questions yet.</p>';
          return;
        }

        container.innerHTML = answers.map(a => `
          <article class="answer">
            <p class="answer-meta">
              Answered on ${new Date(a.created_at).toLocaleDateString()}
              to <a href="question.html?id=${a.question_id}">${a.question_title}</a>
            </p>
            <div class="answer-body">${a.body}</div>
          </article>
        `).join('');
      } catch (err) {
        document.getElementById('my-answers-list').innerHTML = '<p>Error loading answers.</p>';
      }
    }

    loadProfile();
    loadMyQuestions();
    loadMyAnswers();
  </script>
</body>
</html>
