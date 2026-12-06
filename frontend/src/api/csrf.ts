import type { CsrfResponse } from '../types/auth'

//CSRFトークンを取得
export const getCsrfToken = async (): Promise<string> => {
    const response = await fetch('/api/v1/csrf', {
        method: 'GET',
        credentials: 'include',
        headers: {
            Accept: 'application/json',
        },
        cache: 'no-store',
    })

    if (!response.ok) {
        throw new Error('CSRFトークンの取得に失敗しました')
    }

    const data: CsrfResponse = await response.json()

    if (typeof data.csrf_token !== 'string' || !data.csrf_token) {
        throw new Error('CSRFトークンが無効です')
    }

    return data.csrf_token
 }
 