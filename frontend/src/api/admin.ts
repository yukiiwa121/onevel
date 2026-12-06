import type { AdminDashboardResponse } from "../types/admin"
import type { ApiErrorResponse } from '../types/auth'

//管理者用APIのHTTPエラー
export class AdminApiError extends Error {
    readonly status: number

    constructor(message: string, status: number) {
        super(message)
        this.name = 'AdminApiError'
        this.status = status
    }
}

//管理者ダッシュボードAPIからデータを取得
export const getAdminDashboard = async (
    signal?: AbortSignal
): Promise<AdminDashboardResponse> => {
    let response: Response

    //API通信
    try {
        response = await fetch('/api/v1/admin/dashboard',{
            method: 'GET',
            credentials: 'include',
            headers: {
                Accept: 'application/json',
            },
            cache: 'no-store',
            signal,
        })
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }
        throw new Error(
            'サーバーとの通信に失敗しました。通信環境をご確認ください',
            { cause: error }
        )
    }

    //HTTPエラーの処理
    if(!response.ok) {
        const data: Partial<ApiErrorResponse> | null =
            await response.json().catch(() => null)

        const message =
            typeof data?.error === 'string' && data.error
            ? data.error
            : '管理者ダッシュボードの取得に失敗しました'
    throw new AdminApiError(message, response.status)
    }

    //JSONレスポンスの取得
    const data: unknown = await response.json().catch(() => null)

    //レスポンスの構造を検証
    if (
        typeof data !== 'object' ||
        data === null ||
        !('message' in data) ||
        typeof data.message !== 'string'
    ){
        throw new Error(
            '管理者ダッシュボードのレスポンスが無効です'
        )
    }

    return {
        message: data.message,
    }
}