#!/usr/bin/env node
'use strict';

/**
 * Génère le hachage scrypt du mot de passe administrateur OmniSMS.
 *
 * Le mot de passe n'est jamais enregistré : seule l'empreinte
 * (`scrypt$sel$empreinte`) est stockée dans la variable Vercel
 * `ADMIN_PASSWORD_HASH`. Rien n'est écrit dans le dépôt, ni dans les journaux.
 *
 * Usage :
 *   node tool/admin_password.js                             # saisie masquée
 *   node tool/admin_password.js 'mot de passe'              # argument direct
 *   node tool/admin_password.js --check 'mdp' '<hachage>'   # vérifie un hachage
 *   openssl rand -base64 24                                 # mot de passe aléatoire
 */

const crypto = require('node:crypto');
const readline = require('node:readline');

const PARAMS = { N: 16384, r: 8, p: 1 };
const LONGUEUR_CLE = 64;

function hacher(motDePasse) {
  const sel = crypto.randomBytes(16);
  const empreinte = crypto.scryptSync(motDePasse.normalize('NFKC'), sel, LONGUEUR_CLE, PARAMS);
  return `scrypt$${sel.toString('base64')}$${empreinte.toString('base64')}`;
}

function verifier(motDePasse, hache) {
  const [algo, selB64, empreinteB64] = String(hache).split('$');
  if (algo !== 'scrypt' || !selB64 || !empreinteB64) return false;
  const attendu = Buffer.from(empreinteB64, 'base64');
  const calcule = crypto.scryptSync(motDePasse.normalize('NFKC'), Buffer.from(selB64, 'base64'), attendu.length, PARAMS);
  return calcule.length === attendu.length && crypto.timingSafeEqual(calcule, attendu);
}

/** Saisie masquée : la frappe n'est pas réaffichée par le terminal. */
function demander(question) {
  return new Promise((resolve) => {
    const ecrireReel = process.stdout.write.bind(process.stdout);
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
      terminal: true,
    });
    rl._writeToOutput = (texte) => {
      if (texte.includes(question)) ecrireReel(texte);
    };
    rl.question(question, (reponse) => {
      ecrireReel('\n');
      rl.close();
      resolve(reponse);
    });
  });
}

async function principal() {
  const args = process.argv.slice(2);

  if (args[0] === '--check') {
    const ok = verifier(args[1] || '', args[2] || '');
    console.log(ok ? 'OK : le hachage correspond.' : 'ÉCHEC : le hachage ne correspond pas.');
    process.exit(ok ? 0 : 1);
  }

  let motDePasse = args[0];
  if (!motDePasse) {
    motDePasse = await demander('Mot de passe administrateur : ');
    const confirmation = await demander('Confirmation : ');
    if (motDePasse !== confirmation) {
      console.error('Les deux saisies diffèrent.');
      process.exit(1);
    }
  }

  if (motDePasse.length < 12) {
    console.error('Mot de passe trop court : 12 caractères minimum.');
    process.exit(1);
  }

  const hache = hacher(motDePasse);
  console.log('');
  console.log('Hachage à coller dans la variable Vercel ADMIN_PASSWORD_HASH :');
  console.log(hache);
  console.log('');
  console.log(`Vérification interne : ${verifier(motDePasse, hache) ? 'OK' : 'ÉCHEC'}`);
}

principal().catch((e) => {
  console.error(e);
  process.exit(1);
});
