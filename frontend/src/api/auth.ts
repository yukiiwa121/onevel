import type {
    LoginCredentials,
    LoginResponse,
    ApiErrorResponse,
} from '../types/auth'

import { getCsrfToken } from './csrf'

// 共通ログイン処理
export const login = async (
    credentials: LoginCredentials
): Promise<LoginResponse> => {
    const csrfToken = await getCsrfToken()

    const response = await fetch('/api/v1/login', {
        method: 'POST',
        credentials: 'include',
        headers: {
            'Content-Type': 'application/json',
            Accept: 'application/json',
            'X-CSRF-Token': csrfToken,
        },
        body: JSON.stringify(credentials),
    })

    if (!response.ok) {
        const data: ApiErrorResponse | null =
         await response.json().catch(() => null)

        throw new Error(
            data?.error || 'ログインに失敗しました'
        )
    }

    const data: LoginResponse = await response.json()

    return data
}
