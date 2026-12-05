<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Log in - Padhai Sathi</title>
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
      <a href="login.html" aria-current="page">Log in</a>
      <a href="signup.html">Join</a>
    </p>
  </header>
  <script src="../static/auth.js"></script>

  <main>
    <section id="login">
      <h2>Welcome back</h2>
      <p>You need to be logged in to ask questions, answer others and join study circles.</p>

      <form action="login-submit.html" method="POST">

        <p>
          <label for="email">Email address</label><br>
          <input type="email" id="email" name="email" required autocomplete="email" placeholder="you@example.com">
        </p>

        <p>
          <label for="password">Password</label><br>
          <input type="password" id="password" name="password" required autocomplete="current-password">
        </p>

        <p>
          <input type="checkbox" id="remember" name="remember">
          <label for="remember">Keep me logged in on this device</label>
        </p>

        <p><button type="submit">Log in</button></p>

        <p><a href="forgot-password.html">Forgot your password?</a></p>
      </form>

      <p>New to Padhai Sathi? <a href="signup.html">Create an account</a></p>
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

</body>
</html>
