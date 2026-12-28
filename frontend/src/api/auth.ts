import type {
    LoginCredentials,
    LoginResponse,
    ApiErrorResponse,
    AuthUser,
    MeResponse,
    LogoutResponse,
    RegisterCredentials,
    RegisterResponse,
    RegisterFieldError,
    RegisterErrorResponse,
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

export const getCurrentUser = async (): Promise<AuthUser | null> => {
    const response = await fetch('/api/v1/me', {
        method: 'GET',
        credentials: 'include',
        headers: {
            Accept: 'application/json',
        },
        cache: 'no-store',
    })

    //未ログインの場合
    if (response.status === 401) {
        return null
    }

    //その他エラー
    if (!response.ok) {
        const data: ApiErrorResponse | null =
           await response.json().catch(() => null)

        throw new Error(
            data?.error || 'ログイン状態の確認に失敗しました'
        )
    }

    const data: MeResponse = await response.json()

    return data.user
}

export const logout = async (): Promise<LogoutResponse> => {
    const csrfToken = await getCsrfToken()

    const response = await fetch('/api/v1/logout', {
        method: 'DELETE',
        credentials: 'include',
        headers: {
            Accept: 'application/json',
            'X-CSRF-Token': csrfToken,
        },
    })

    if (!response.ok) {
        const data: ApiErrorResponse | null =
          await response.json().catch(() => null)

        throw new Error(
            data?.error || 'ログアウトに失敗しました'
        )
    }

    const data: LogoutResponse = await response.json()

    return data
}

export class RegisterApiError extends Error {
    readonly status: number
    readonly errors: RegisterFieldError[]

    constructor(
        message: string,
        status: number,
        errors: RegisterFieldError[] = []
    ) {
        super(message)
        this.name = 'RegisterApiError'
        this.status = status
        this.errors = errors
    }
}

// 新規会員登録
export async function register(
    credentials: RegisterCredentials
): Promise<RegisterResponse> {
    const csrfToken = await getCsrfToken()

    const response = await fetch('/api/v1/register', {
        method: 'POST',
        credentials: 'include',
        headers: {
            'Content-Type': 'application/json',
            Accept: 'application/json',
            'X-CSRF-Token': csrfToken,
        },
        body: JSON.stringify({
            user: credentials,
        }),
    })

    if (!response.ok) {
        const data: RegisterErrorResponse | null =
            await response.json().catch(() => null)

        throw new RegisterApiError(
            data?.error || '会員登録に失敗しました',
            response.status,
            Array.isArray(data?.errors) ? data.errors : []
        )
    }

    const data: RegisterResponse = await response.json()

    return data
}