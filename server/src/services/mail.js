import nodemailer from 'nodemailer';

let transporter = null;

export function mailEnabled() {
  return Boolean(process.env.SMTP_HOST);
}

export async function sendMail({ to, subject, text }) {
  if (!mailEnabled()) {
    console.warn(`[mail] SMTP not configured – would send to ${to}: ${subject}`);
    return false;
  }
  transporter ??= nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: Number(process.env.SMTP_PORT || 587),
    secure: Number(process.env.SMTP_PORT) === 465,
    auth: process.env.SMTP_USER ? { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS } : undefined,
  });
  await transporter.sendMail({ from: process.env.MAIL_FROM || process.env.SMTP_USER, to, subject, text });
  return true;
}
