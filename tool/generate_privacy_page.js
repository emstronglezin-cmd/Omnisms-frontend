/**
 * Génère `public/privacy-policy.html`, la page publique autonome de la
 * politique de confidentialité, à partir du contenu de `public/privacy.js`.
 *
 *   node tool/generate_privacy_page.js
 *
 * La page produite ne dépend ni de la PWA, ni d'une session, ni de JavaScript.
 */
'use strict';

const fs = require('node:fs');
const path = require('node:path');

const racine = path.join(__dirname, '..');
const BACKEND_WEB = 'https://omnisms-backend.onrender.com/api/account/web';

function genererPage() {
  global.window = global.window || global;
  require(path.join(racine, 'public', 'privacy.js'));
  const el = { innerHTML: '' };
  global.window.OmniSmsPrivacy.render(el, 'fr');
  const corps = el.innerHTML.replace(
    BACKEND_WEB,
    `<a href="${BACKEND_WEB}">${BACKEND_WEB}</a>`
  );

  return `<!DOCTYPE html>
<!-- Fichier généré par tool/generate_privacy_page.js : ne pas modifier à la main. -->
<html lang="fr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="theme-color" content="#08090f">
<meta name="description" content="Politique de confidentialité de l'application OmniSMS.">
<title>Politique de confidentialité · OmniSMS</title>
<link rel="icon" type="image/png" href="/icons/Icon-192.png">
<style>
  :root{color-scheme:dark;--fond:#08090f;--carte:#10131d;--texte:#e8edf5;--doux:#a5b0c6;--accent:#00c8ff;--bord:rgba(0,200,255,.22)}
  *{box-sizing:border-box}
  body{margin:0;background:radial-gradient(900px 420px at 50% -120px,rgba(0,87,255,.28),transparent),var(--fond);color:var(--texte);font:16px/1.65 Inter,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;min-height:100vh}
  header,main,footer{max-width:780px;margin:0 auto;padding-left:20px;padding-right:20px}
  header{display:flex;align-items:center;gap:12px;padding-top:24px;padding-bottom:8px}
  header img{width:40px;height:40px;border-radius:10px}
  header span{font-weight:800;font-size:1.2rem;background:linear-gradient(135deg,#00d4ff,#0066ff);-webkit-background-clip:text;background-clip:text;color:transparent}
  .privacy-card{background:var(--carte);border:1px solid var(--bord);border-radius:18px;padding:clamp(20px,5vw,40px);margin-top:16px;overflow-wrap:anywhere}
  h1{font-size:clamp(1.5rem,6vw,2.1rem);line-height:1.2;margin:0 0 6px}
  h2{font-size:1.15rem;color:var(--accent);margin:32px 0 10px}
  .privacy-updated,.privacy-footer{color:var(--doux);font-size:.88rem}
  .privacy-ul-title{font-weight:700;margin:16px 0 4px}
  ul{margin:0;padding-left:22px} li{margin:4px 0;color:var(--doux)}
  .privacy-p{color:var(--doux);margin:10px 0}
  .privacy-note,.privacy-todo{border-radius:10px;padding:12px 14px;margin:12px 0;font-size:.93rem}
  .privacy-note{background:rgba(0,87,255,.14);border:1px solid var(--bord)}
  .privacy-todo{background:rgba(255,179,0,.1);border:1px solid rgba(255,179,0,.45);color:#ffd479}
  a{color:var(--accent)}
  footer{padding-top:20px;padding-bottom:40px;color:var(--doux);font-size:.85rem}
</style>
</head>
<body>
<header><img src="/icons/Icon-192.png" alt=""><span>OmniSMS</span></header>
<main>${corps}</main>
<footer><a href="/">Retour à OmniSMS</a></footer>
</body>
</html>
`;
}

module.exports = { genererPage };

if (require.main === module) {
  const sortie = path.join(racine, 'public', 'privacy-policy.html');
  fs.writeFileSync(sortie, genererPage());
  console.log('Écrit :', sortie);
}
