import { isNoReply } from './no-reply';

describe('isNoReply', () => {
  it('reconoce los remitentes automáticos', () => {
    for (const email of ['noreply@google.com', 'no-reply@google.com', 'googlecommunityteam-noreply@google.com', 'do-not-reply@x.com', 'donotreply@x.com', 'no.reply@x.com', 'no-responder@x.com', 'MAILER-DAEMON@x.com'])
      expect(isNoReply(email), email).toBe(true);
  });

  it('no toma a una persona por uno de ellos', () => {
    for (const email of ['bruno.reply@example.com', 'ana@example.com', 'nora.replica@x.com', 'ana@noreply.com']) expect(isNoReply(email), email).toBe(false);
  });
});
