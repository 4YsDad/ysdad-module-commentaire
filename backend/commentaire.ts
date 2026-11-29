// Module Ysdad « Commentaire » — fonction Firebase qui envoie chaque
// commentaire par courriel à 4ysdad@gmail.com.
//
// Déclencheur : création d'un document dans `commentaires_programmeur`
// (écrit par l'appli avec `CommentaireYsdad.versMap`). Le destinataire est
// fixé ici, côté serveur : l'appli ne peut pas le changer.
//
// Secrets à créer une fois par projet Firebase (jamais dans le code) :
//   firebase functions:secrets:set COMMENTAIRE_SMTP_USER   (ex. 4ysdad@gmail.com)
//   firebase functions:secrets:set COMMENTAIRE_SMTP_PASS   (mot de passe d'application Gmail)
// Dépendance : npm install nodemailer && npm install -D @types/nodemailer
import { getApps, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { defineSecret } from 'firebase-functions/params';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import * as nodemailer from 'nodemailer';

export const COMMENTAIRE_COLLECTION = 'commentaires_programmeur';
export const COMMENTAIRE_DESTINATAIRE = '4ysdad@gmail.com';
const PAR_HEURE_MAX = 10;

const smtpUser = defineSecret('COMMENTAIRE_SMTP_USER');
const smtpPass = defineSecret('COMMENTAIRE_SMTP_PASS');

const COULEURS: Record<string, string> = {
  autre: '#607D8B',
  urgence: '#D32F2F',
  faute_de_frappe: '#1E6FD9',
  bogue: '#7B1FA2',
  erreur: '#C2185B',
  amelioration: '#2E9E4F',
};

export function echapper(texte: unknown): string {
  return String(texte ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

interface ImageDoc {
  nom?: string;
  mime?: string;
  octets?: { toUint8Array?: () => Uint8Array } | Uint8Array | Buffer;
}

function octetsDe(v: ImageDoc['octets']): Buffer | null {
  if (!v) return null;
  if (Buffer.isBuffer(v)) return v;
  if (v instanceof Uint8Array) return Buffer.from(v);
  if (typeof v.toUint8Array === 'function') return Buffer.from(v.toUint8Array());
  return null;
}

export function sujetDe(d: Record<string, unknown>): string {
  const appli = String(d.appli ?? 'Appli');
  const type = `${d.emoji ?? ''} ${d.typeLibelle ?? d.type ?? ''}`.trim();
  return `[${appli}] ${type} — ${d.version ?? '?'}`.replace(/[\r\n]+/g, ' ').slice(0, 180);
}

export function htmlDe(d: Record<string, unknown>, nbImages: number): string {
  const couleur = COULEURS[String(d.type)] ?? '#1E6FD9';
  const pos = d.position as { latitude?: number; longitude?: number; precision?: number } | null;
  const gps =
    pos && typeof pos.latitude === 'number' && typeof pos.longitude === 'number'
      ? `<a href="https://www.google.com/maps?q=${pos.latitude},${pos.longitude}">📍 ${pos.latitude.toFixed(6)}, ${pos.longitude.toFixed(6)}</a>` +
        (typeof pos.precision === 'number' ? ` (± ${Math.round(pos.precision)} m)` : '')
      : 'Non disponible';
  const extra = (d.extra ?? {}) as Record<string, unknown>;
  const lignes: Array<[string, string]> = [
    ['Appli', echapper(d.appli)],
    ['Version', echapper(d.version) + (d.dateBuild ? ` (publiée ${echapper(d.dateBuild)})` : '')],
    ['Plateforme', echapper(d.plateforme)],
    ['Page', echapper(d.page ?? '—')],
    ['Langue', echapper(d.langue ?? '—')],
    ['Position GPS', gps],
    ['Date (appareil)', echapper(d.dateHeureAppareil)],
    ...Object.entries(extra).map(([k, v]) => [echapper(k), echapper(v)] as [string, string]),
  ];
  const images = Array.from({ length: nbImages }, (_, i) =>
    `<div style="margin:8px 0"><img src="cid:image${i}" style="max-width:100%;max-height:420px;border-radius:8px;border:1px solid #ddd"></div>`,
  ).join('');
  return `<!DOCTYPE html><html><body style="font-family:Arial,sans-serif;color:#222;line-height:1.5">
<div style="max-width:680px;margin:0 auto">
  <div style="background:linear-gradient(135deg,${couleur},#14213D);color:#fff;padding:18px 22px;border-radius:10px">
    <h2 style="margin:0">${echapper(d.emoji)} ${echapper(d.typeLibelle ?? d.type)} — ${echapper(d.appli)}</h2>
  </div>
  <div style="background:#f5f7fb;border-left:5px solid ${couleur};padding:16px 18px;margin:16px 0;border-radius:6px;white-space:pre-wrap">${echapper(d.texte)}</div>
  <table style="border-collapse:collapse;font-size:14px">
    ${lignes.map(([k, v]) => `<tr><td style="padding:3px 12px 3px 0;color:#14213D;font-weight:bold;vertical-align:top">${k}</td><td style="padding:3px 0">${v}</td></tr>`).join('')}
  </table>
  ${nbImages > 0 ? `<h3 style="color:#14213D">🖼️ Images jointes (${nbImages})</h3>${images}` : ''}
  <p style="color:#888;font-size:12px;margin-top:24px">Envoyé par le module Ysdad « Commentaire » 💙</p>
</div></body></html>`;
}

function heure(now: Date): string {
  return now.toISOString().slice(0, 13).replace(/[-T]/g, '');
}

export const envoyerCommentaireProgrammeur = onDocumentCreated(
  {
    document: `${COMMENTAIRE_COLLECTION}/{id}`,
    region: 'us-central1',
    secrets: [smtpUser, smtpPass],
    memory: '256MiB',
    timeoutSeconds: 60,
    maxInstances: 5,
  },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    if (getApps().length === 0) initializeApp();
    const db = getFirestore();
    const d = snap.data() as Record<string, unknown>;

    // Limite : 10 commentaires par heure et par usager.
    const uid = String(d.uid ?? 'inconnu');
    const compteur = db.collection('commentaires_limites').doc(`${uid}_${heure(new Date())}`);
    const permis = await db.runTransaction(async (tx) => {
      const c = await tx.get(compteur);
      const n = (c.exists ? (c.get('n') as number) : 0) + 1;
      tx.set(compteur, { n, uid, maj: FieldValue.serverTimestamp() }, { merge: true });
      return n <= PAR_HEURE_MAX;
    });
    if (!permis) {
      await snap.ref.update({ courriel: { statut: 'limite', le: FieldValue.serverTimestamp() } });
      logger.warn('commentaire : limite horaire atteinte', { uid });
      return;
    }

    const images = (Array.isArray(d.images) ? (d.images as ImageDoc[]) : []).slice(0, 5);
    const pieces = images
      .map((img, i) => {
        const contenu = octetsDe(img.octets);
        return contenu
          ? { filename: img.nom || `image${i}.jpg`, content: contenu, contentType: img.mime || 'image/jpeg', cid: `image${i}` }
          : null;
      })
      .filter((p): p is NonNullable<typeof p> => p !== null);

    try {
      const transport = nodemailer.createTransport({
        service: 'gmail',
        auth: { user: smtpUser.value(), pass: smtpPass.value() },
      });
      await transport.sendMail({
        from: { name: `${String(d.appli ?? 'Appli Ysdad')} — Commentaires`, address: smtpUser.value() },
        to: COMMENTAIRE_DESTINATAIRE,
        subject: sujetDe(d),
        html: htmlDe(d, pieces.length),
        text: String(d.texte ?? ''),
        attachments: pieces,
      });
      await snap.ref.update({ courriel: { statut: 'envoye', le: FieldValue.serverTimestamp() } });
    } catch (error) {
      logger.error('commentaire : courriel non envoyé', { error: String(error) });
      await snap.ref.update({ courriel: { statut: 'echec', erreur: String(error).slice(0, 300), le: FieldValue.serverTimestamp() } });
    }
  },
);
