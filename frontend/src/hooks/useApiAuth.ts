import { useCallback, useEffect, useState } from 'react';

import {
  API_URL,
  AUTH_INVALID_EVENT,
  AUTH_TOKEN_KEY,
  apiFetch,
} from '../api';

type AuthStatus = 'checking' | 'authenticated' | 'unauthenticated';

type LoginResponse = {
  access_token: string;
  token_type: 'bearer';
  expires_in: number;
};

async function getError(response: Response) {
  try {
    const body = await response.json();
    if (typeof body.detail === 'string') return body.detail;
  } catch {
    // Use the status-based message below when the response is not JSON.
  }
  return `Sign-in failed (${response.status}).`;
}

export function useApiAuth() {
  const [status, setStatus] = useState<AuthStatus>(() =>
    window.sessionStorage.getItem(AUTH_TOKEN_KEY)
      ? 'checking'
      : 'unauthenticated',
  );

  const logout = useCallback(() => {
    window.sessionStorage.removeItem(AUTH_TOKEN_KEY);
    setStatus('unauthenticated');
  }, []);

  useEffect(() => {
    const handleUnauthorized = () => logout();
    window.addEventListener(AUTH_INVALID_EVENT, handleUnauthorized);
    return () =>
      window.removeEventListener(AUTH_INVALID_EVENT, handleUnauthorized);
  }, [logout]);

  useEffect(() => {
    if (status !== 'checking') return;

    let active = true;
    const verifyToken = async () => {
      try {
        const response = await apiFetch(`${API_URL}/api/auth/me`);
        if (!response.ok) {
          window.sessionStorage.removeItem(AUTH_TOKEN_KEY);
          if (active) setStatus('unauthenticated');
          return;
        }
        if (active) setStatus('authenticated');
      } catch {
        if (active) setStatus('unauthenticated');
      }
    };

    void verifyToken();
    return () => {
      active = false;
    };
  }, [status]);

  const login = useCallback(async (username: string, password: string) => {
    const response = await fetch(`${API_URL}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password }),
    });
    if (!response.ok) {
      throw new Error(await getError(response));
    }

    const result = (await response.json()) as LoginResponse;
    window.sessionStorage.setItem(AUTH_TOKEN_KEY, result.access_token);
    setStatus('authenticated');
  }, []);

  return { status, login, logout };
}
