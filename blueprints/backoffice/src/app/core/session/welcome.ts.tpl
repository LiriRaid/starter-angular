/** La marca de «se acaba de entrar»: la deja el login y la gasta la primera pantalla del panel, que saluda. */
const KEY = '__PROJECT_NAME__:welcome';

export function expectWelcome(): void {
  try {
    sessionStorage.setItem(KEY, '1');
  } catch {
    // Sin almacenamiento no hay saludo; lo demás funciona igual.
  }
}

/** Si había marca, y la quita. */
export function takeWelcome(): boolean {
  try {
    const marked = sessionStorage.getItem(KEY) === '1';
    sessionStorage.removeItem(KEY);
    return marked;
  } catch {
    return false;
  }
}
