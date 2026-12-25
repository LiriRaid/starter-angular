/** Un remitente automático, al que no tiene sentido contestar. */
export const isNoReply = (email: string): boolean => /(^|[-_.+])(no|do[-_.]?not)[-_.]?(reply|responder)|mailer-daemon/i.test(email.split('@')[0] ?? '');
