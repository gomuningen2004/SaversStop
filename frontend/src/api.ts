const configuredApiUrl =
  import.meta.env.VITE_API_URL || 'http://127.0.0.1:8000';

export const API_URL = configuredApiUrl.replace(/\/+$/, '');
export const AUTH_TOKEN_KEY = 'saversstop-access-token';
export const AUTH_INVALID_EVENT = 'saversstop:auth-invalid';

export async function apiFetch(
  input: RequestInfo | URL,
  init: RequestInit = {},
): Promise<Response> {
  const headers = new Headers(init.headers);
  const token = window.sessionStorage.getItem(AUTH_TOKEN_KEY);
  if (token) {
    headers.set('Authorization', `Bearer ${token}`);
  }

  const response = await fetch(input, { ...init, headers });
  if (response.status === 401) {
    window.dispatchEvent(new Event(AUTH_INVALID_EVENT));
  }
  return response;
}
