// Authentication helper - updates header based on login status
async function updateAuthLinks() {
  try {
    const response = await fetch('/api/me');
    const data = await response.json();
    const authLinks = document.getElementById('auth-links');
    if (!authLinks) return;

    if (data.logged_in) {
      authLinks.innerHTML = `
        <a href="profile.html">My profile</a>
        <a href="logout.html">Log out</a>
      `;
    } else {
      authLinks.innerHTML = `
        <a href="login.html">Log in</a>
        <a href="signup.html">Join</a>
      `;
    }
  } catch (err) {
    console.error('Failed to check auth status:', err);
  }
}

document.addEventListener('DOMContentLoaded', updateAuthLinks);
